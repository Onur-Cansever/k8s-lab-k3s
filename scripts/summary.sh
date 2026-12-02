#!/bin/bash
# summary.sh — k3s SERVER'da kosar: kurulum sonu mini ozet (format: docs/10)
# ENV: CLUSTER_NAME (zorunlu) | NOTE (opsiyonel) | RANCHER_HOST (default rancher.lab)
# Driver kaydedip ekrana basar: ./k3s-lab-install.sh summary <server_ip>
set -uo pipefail
CLUSTER_NAME="${CLUSTER_NAME:-k3s-lab}"
RANCHER_HOST="${RANCHER_HOST:-rancher.lab}"
CP=$(hostname -I | awk '{print $1}')
K="k3s kubectl"
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

VER=$($K get --raw /version 2>/dev/null | grep -oP '"gitVersion":\s*"\K[^"]+' | head -1)
K3SV=$(grep -oP 'k3s/v\K[^ ]+' /etc/rancher/k3s/config.yaml 2>/dev/null | head -1)
CNI="flannel + kube-proxy (k3s gomulu)"
if $K get ns metallb-system >/dev/null 2>&1; then
  POOL=$($K -n metallb-system get ipaddresspool -o jsonpath='{.items[0].spec.addresses[0]}' 2>/dev/null)
  LB="MetalLB pool: ${POOL:-?}"
else
  LB="NodePort (MetalLB kurulmadi)"
fi
PODCIDR=$($K -n kube-colo get no -o json 2>/dev/null | grep -oP '"flannel.alpha.coreos.com/public-ip"' >/dev/null 2>&1 && $K cluster-info >/dev/null 2>&1 && $K get --raw /api/v1/namespaces/kube-system/configmaps/flannel-config 2>/dev/null | grep -oP '10\.42\.0\.0/\d+' | head -1)
SVCCIDR="10.43.0.0/16"

if grep -q TEST_PASS /root/.rsh-remote-k3s-test.sh.log 2>/dev/null; then T="TEST_PASS (nginx 3->1->3 dagilim kaniti; log: /root/.rsh-remote-k3s-test.sh.log)"
elif [ -s /root/.rsh-remote-k3s-test.sh.log ]; then T="Dikkat: test loginda TEST_PASS yok — /root/.rsh-remote-k3s-test.sh.log"
else T="test kosulmadi"; fi

if id kuber >/dev/null 2>&1; then
  KH=$(getent passwd kuber | cut -d: -f6)
  KU="kuber/kuber  wheel + sudo NOPASSWD (kubeadm,kubectl)  kubeconfig: ~kuber/.kube/config $([ -s "$KH/.kube/config" ] && echo [OK] || echo [YOK])"
else KU="kuber yok — ./k3s-lab-install.sh kuber <ip...> kosun"; fi

RUI=""
if $K -n cattle-system get svc rancher >/dev/null 2>&1; then
  RNP=$($K -n cattle-system get svc rancher -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)
  RPW=$(grep -oP 'BOOTSTRAP_PW=\K\S+' /root/rancher-pw.txt 2>/dev/null || echo "?")
  RHC=$(curl -sk -o /dev/null -w '%{http_code}' "https://$CP:${RNP:-30443}/healthz" --max-time 8 2>/dev/null || echo 000)
  RUI="  Rancher UI  https://$CP:${RNP:-30443}/   login: admin  parola: $RPW   (self-signed; healthz=$RHC; hosts: $CP $RANCHER_HOST)"
fi

echo "========================================"
echo "KURULUM OZETI — $CLUSTER_NAME"
echo "========================================"
echo "Tarih        : $(date '+%Y-%m-%d %H:%M:%S %z')"
echo "Dagitim      : k3s ${VER:-?} (server${K3SV:+ $K3SV}) | CNI: $CNI | LB: $LB"
echo "Node'lar ($($K get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)/$($K get nodes --no-headers 2>/dev/null | wc -l) Ready):"
$K get nodes -o wide --no-headers 2>/dev/null | awk '{r="(agent)"; if (index($3,"control-plane")) r="server(cp)"; print "  " $1 "  " $6 "  " r "  " $2 "  " $5}'
echo "Ag           : pod=${PODCIDR:-10.42.0.0/16} service=${SVCCIDR}"
echo "Servisler    :"
echo "  kube-api    https://$CP:6443"
$K get svc -A --no-headers 2>/dev/null | awk -v ip="$CP" '$4=="NodePort" || $4=="LoadBalancer" {
  p=$6; np=""; if (match(p, /:([0-9]+)\/TCP/, m)) np=m[1];
  ext=($5=="<none>"?ip:$5);
  proto=($1=="cattle-system"?"https":"http");
  printf "  %-12s %s://%s:%s  (%s %s/%s)\n", $2, proto, ext, (np!=""?np:"80"), $4, $1, $2 }'
[ -n "$RUI" ] && echo "$RUI"
echo "Kullanicilar : $KU"
echo "Test         : $T"
echo "Not          : ${NOTE:-—}"
echo "========================================"
echo "OZET_BITI$CLUSTER_NAME"
