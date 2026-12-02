#!/bin/bash
# k3s-lab-install.sh — k3s laboratuvar kurulumu (1 server + 1..N agent)
# OL8.10, k3s v1.37.x, MetalLB
#
# KULLANIM (driver makine):
#   MODE=online  ./k3s-lab-install.sh base    192.168.10.73 192.168.10.74 ...
#   MODE=online  ./k3s-lab-install.sh server  192.168.10.73
#   MODE=online  ./k3s-lab-install.sh agent   192.168.10.73 192.168.10.74 ...   (1. arg = server ip)
#   MODE=online  ./k3s-lab-install.sh test    192.168.10.73
#   MODE=online  ./k3s-lab-install.sh shell   192.168.10.73 ...   # SON ADIM: k alias + tab tamalama
#   ./k3s-lab-install.sh kuber   <ip...>      # cluster admin 'kuber' kullanicisi (docs/09)
#   ./k3s-lab-install.sh argocd  <server_ip>  # ArgoCD helm (NodePort 32080, admin/admin1, exec acik — docs/08)
#   CLUSTER_NAME=... ./k3s-lab-install.sh summary <server_ip>     # mini kurulum ozeti (docs/10)
#   MODE=online  ./k3s-lab-install.sh teardown 192.168.10.73 ...
#
# ENV: KUBER_PW/USER (kuber-setup.sh, default kuber/kuber) — K3S'te k3s kubectl fallback kullanilir
#
# OFFLINE (OFD dizini her VM'de; internet YOK):
#   MODE=offline OFD=/root/offline ./k3s-lab-install.sh server <ip>
#   OFD icinde: k3s/{k3s, images/*.tar}
#
# 1 server + 1 agent → base+server+agent(1 ip)+test ; N agent → agent'e N ip
set -uo pipefail
MODE="${MODE:-online}"
OFD="${OFD:-/root/offline}"
DIR="$(cd "$(dirname "$0")" && pwd)"
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10"
SCPN="scp -o BatchMode=yes"

# remote scripti VM'e kopyala + env ile calistir (setsid: ssh kopsa bile script devam)
rsh() {
  local ip=$1 script=$2; shift 2
  $SCPN "$DIR/$script" "root@$ip:/root/$script" 2>/dev/null
  local envstr=""; for e in "$@"; do envstr+="$(printf '%q' "$e") "; done
  local log="/root/.rsh-$script.log"
  $SSH "root@$ip" "env $envstr setsid bash /root/$script </dev/null > $log 2>&1; rc=\$?; cat $log; exit \$rc"
}

do_base() {
  local fail=0
  for ip in "$@"; do
    echo "=================================================="
    echo "BASE: $ip"
    if rsh "$ip" remote-k3s-base.sh > /tmp/k3sbase-$ip.log 2>&1; then rc=0; else rc=$?; fi
    cat /tmp/k3sbase-$ip.log
    if [ $rc -eq 10 ]; then echo "  >> $ip: REBOOT GEREKIYOR (cgroup v2)";
    elif [ $rc -ne 0 ]; then echo "  >> $ip: BASE BASARISIZ (rc=$rc)"; fail=1; fi
  done
  [ $fail -eq 0 ] || exit 1
  echo "BASE_HEPSI_TAMAM"
}

do_server() {
  local ip=$1
  echo "=================================================="
  echo "SERVER: $ip"
  rsh "$ip" remote-k3s-server.sh "KMODE=$MODE" "KOFD=$OFD"
  [ $? -eq 0 ] || exit 1
}

do_agent() {
  local srv=$1; shift
  echo "=================================================="
  echo "AGENT: $* (server=$srv)"
  local tok
  tok=$($SSH "root@$srv" 'cat /var/lib/rancher/k3s/server/token')
  [ -n "$tok" ] || { echo "HATA: server token okunamadi"; exit 1; }
  for ip in "$@"; do
    echo "--- $ip"
    rsh "$ip" remote-k3s-agent.sh "KMODE=$MODE" "KOFD=$OFD" "SERVER_IP=$srv" "K3S_TOKEN=$tok"
    [ $? -eq 0 ] || { echo "  >> $ip: AGENT BASARISIZ"; exit 1; }
  done
  echo "  nodes:"
  $SSH "root@$srv" 'k3s kubectl get nodes'
  echo "AGENT_HEPSI_TAMAM"
}

do_test() {
  local srv=$1
  echo "=================================================="
  echo "TEST (nginx + MetalLB + scale): $srv"
  rsh "$srv" remote-k3s-test.sh "KMODE=$MODE" "KOFD=$OFD"
  [ $? -eq 0 ] || { echo ">> TEST BASARISIZ"; exit 1; }
}

do_shell() {
  local fail=0
  for ip in "$@"; do
    echo "=================================================="
    echo "SHELL (k alias + tab tamalama): $ip"
    rsh "$ip" shell-setup.sh
    [ $? -eq 0 ] || { echo "  >> $ip: SHELL BASARISIZ"; fail=1; }
  done
  [ $fail -eq 0 ] || exit 1
  echo "SHELL_HEPSI_TAMAM"
}

# ============================= kuber (admin kullanici) =============================
do_kuber() {
  local fail=0
  for ip in "$@"; do
    echo "=================================================="
    echo "KUBER (cluster admin kullanici): $ip"
    if [ -n "${KUBER_PW:-}" ]; then
      rsh "$ip" kuber-setup.sh "KUBER_PW=${KUBER_PW}"
    else
      rsh "$ip" kuber-setup.sh
    fi
    [ $? -eq 0 ] || { echo "  >> $ip: KUBER BASARISIZ"; fail=1; }
  done
  [ $fail -eq 0 ] || exit 1
  echo "KUBER_HEPSI_TAMAM"
}

# ============================= argocd (Helm, GitOps) =============================
# K3s gomulu helm kullanilir (k3s helm). Sabit varsayilanlar (docs/08): NodePort 32080,
# exec.enabled + rbac exec politikasi, admin/admin1 (bcrypt). values -> /home/kuber/helm/argocd/.
do_argocd() {
  local srv=$1
  echo "=================================================="
  echo "ARGOCD (k3s helm argo/argo-cd, NodePort ${ARGOCD_NODEPORT:-32080}): $srv"
  rsh "$srv" argocd-standalone.sh "ARGO_NODEPORT=${ARGOCD_NODEPORT:-32080}" \
    "ARGO_HELM=k3s helm" "KUBE_BIN=k3s kubectl" "KUBECONFIG=/etc/rancher/k3s/k3s.yaml"
  [ $? -eq 0 ] || { echo ">> ARGOCD BASARISIZ"; exit 1; }
}

# ============================= summary (SON ADIM) =============================
# Kurulum bitince standart mini ozet (format: docs/10). Sifre icerir — repoya
# commit'lenmez, driver'da OZET_DIR altina kaydedilir (default ~/k8s-labs/ozetleri).
do_summary() {
  local srv=$1
  local name="${CLUSTER_NAME:-k3s-lab}"
  local out="${OZET_DIR:-$HOME/k8s-labs/ozetleri}"
  mkdir -p "$out"
  local f="$out/${name}-$(date +%Y%m%d-%H%M%S).md"
  echo "=================================================="
  echo "SUMMARY: $srv"
  rsh "$srv" summary.sh "CLUSTER_NAME=$name" "NOTE=${NOTE:-}" "RANCHER_HOST=${RANCHER_HOST:-rancher.lab}" | tee "$f"
  grep -q "OZET_BITI" "$f" || { echo ">> OZET EKSIK"; exit 1; }
  echo "OZET_KAYDEDILDI: $f"
}

do_teardown() {
  for ip in "$@"; do
    echo "TEARDOWN: $ip"
    $SSH "root@$ip" '
k3s kubectl delete ns nginx-lab metallb-system --wait=false 2>/dev/null || true
k3s-uninstall.sh 2>/dev/null || true
rm -rf /var/lib/rancher/k3s /etc/rancher
rm -f /etc/profile.d/k8s-shell.sh
echo TEARDOWN_DONE' || echo "  >> $ip: sorunlu (devam)"
  done
  echo "TEARDOWN_HEPSI_TAMAM"
}

case "${1:-help}" in
  base)     shift; [ $# -ge 1 ] || { echo "base: en az 1 ip"; exit 2; }; do_base "$@" ;;
  server)   shift; [ $# -ge 1 ] || { echo "server: 1 ip"; exit 2; }; do_server "$@" ;;
  agent)    shift; [ $# -ge 2 ] || { echo "agent: <server_ip> <agent_ip...>"; exit 2; }; do_agent "$@" ;;
  test)     shift; [ $# -ge 1 ] || { echo "test: server ip"; exit 2; }; do_test "$@" ;;
  shell)    shift; [ $# -ge 1 ] || { echo "shell: en az 1 ip"; exit 2; }; do_shell "$@" ;;
  kuber)    shift; [ $# -ge 1 ] || { echo "kuber: en az 1 ip"; exit 2; }; do_kuber "$@" ;;
  argocd)   shift; [ $# -ge 1 ] || { echo "argocd: server ip gerekli"; exit 2; }; do_argocd "$@" ;;
  summary)  shift; [ $# -ge 1 ] || { echo "summary: server ip gerekli (CLUSTER_NAME=... env)"; exit 2; }; do_summary "$@" ;;
  teardown) shift; do_teardown "$@" ;;
  *) sed -n '2,21p' "$0"; exit 2 ;;
esac
