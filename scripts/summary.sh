#!/bin/bash
# summary.sh — k3s SERVER'da kosar: kurulum sonu raporu, MARKDOWN (format: docs/10)
# ENV: CLUSTER_NAME (zorunlu) | NOTE (opsiyonel) | RANCHER_HOST (default rancher.lab)
# Driver kaydedip ekrana basar: ./k3s-lab-install.sh summary <server_ip>  -> .md dosyasi
set -uo pipefail
CLUSTER_NAME="${CLUSTER_NAME:-k3s-lab}"
RANCHER_HOST="${RANCHER_HOST:-rancher.lab}"
CP=$(hostname -I | awk '{print $1}')
K="k3s kubectl"
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

VER=$($K get --raw /version 2>/dev/null | grep -oP '"gitVersion":\s*"\K[^"]+' | head -1)
K3SV=$(k3s --version 2>/dev/null | awk 'NR==1{print $3}' | head -1)
[ -z "$K3SV" ] && K3SV=$(grep -oP 'k3s/v\K[^ ]+' /etc/rancher/k3s/config.yaml 2>/dev/null | head -1)
CNI="flannel + kube-proxy (k3s gömülü)"
if $K get ns metallb-system >/dev/null 2>&1; then
  POOL=$($K -n metallb-system get ipaddresspool -o jsonpath='{.items[0].spec.addresses[0]}' 2>/dev/null)
  LB="MetalLB pool: ${POOL:-?}"
else
  LB="NodePort (MetalLB kurulmadi)"
fi
PODCIDR=$($K get nodes -o jsonpath='{.items[0].spec.podCIDR}' 2>/dev/null)
SVCCIDR=$(grep -oP 'service-cidr=\K\S+' /etc/rancher/k3s/config.yaml 2>/dev/null | head -1)
[ -z "$SVCCIDR" ] && SVCCIDR="10.43.0.0/16"
[ -z "$PODCIDR" ] && PODCIDR="10.42.0.0/16"

if grep -q TEST_PASS /root/.rsh-remote-k3s-test.sh.log 2>/dev/null; then
  T="**TEST_PASS** — nginx 3→1→3 ölçek + dağılım kanıtı (log: \`/root/.rsh-remote-k3s-test.sh.log\`)"
elif [ -s /root/.rsh-remote-k3s-test.sh.log ]; then T="⚠ Dikkat: test logunda TEST_PASS yok — \`/root/.rsh-remote-k3s-test.sh.log\`"
else T="test koşulmadı"; fi

if id kuber >/dev/null 2>&1; then
  KH=$(getent passwd kuber | cut -d: -f6)
  KU="kuber / kuber — wheel + sudo NOPASSWD; kubeconfig \`~kuber/.kube/config\` (k3s.yaml kopyası) **$([ -s "$KH/.kube/config" ] && echo OK || echo YOK)**"
else KU="kuber yok — \`./k3s-lab-install.sh kuber <ip...>\` koşun"; fi

RURL="—"; RINFO="—"
if $K -n cattle-system get svc rancher >/dev/null 2>&1; then
  RNP=$($K -n cattle-system get svc rancher -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)
  RPW=$(grep -oP 'BOOTSTRAP_PW=\K\S+' /root/rancher-pw.txt 2>/dev/null || echo "?")
  RHC=$(curl -sk -o /dev/null -w '%{http_code}' "https://$CP:${RNP:-30443}/healthz" --max-time 8 2>/dev/null || echo 000)
  RURL="https://$CP:${RNP:-30443}/"
  RINFO="admin / \`$RPW\` (healthz=$RHC, self-signed; hosts: \`$CP $RANCHER_HOST\`)"
fi

AURL="—"; ANOTE="—"
if $K -n argocd get svc argocd-server >/dev/null 2>&1; then
  ANP=$($K -n argocd get svc argocd-server -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)
  ASCHEME=http
  curl -sk --max-time 4 "https://$CP:${ANP:-32080}/healthz" -o /dev/null 2>/dev/null && ASCHEME=https
  AHC=$(curl -k -o /dev/null -w '%{http_code}' "$ASCHEME://$CP:${ANP:-32080}/healthz" --max-time 8 2>/dev/null || echo 000)
  AURL="$ASCHEME://$CP:${ANP:-32080}/"
  ANOTE="admin / admin1 (healthz=$AHC; exec acik; values: \`~kuber/helm/argocd/values.yaml\`)"
fi

NTOT=$($K get nodes --no-headers 2>/dev/null | wc -l)
NRDY=$($K get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)

echo "# Kurulum Özeti — $CLUSTER_NAME"
echo
echo "- **Tarih**: $(date '+%Y-%m-%d %H:%M:%S %z')"
echo "- **Dağıtım**: k3s ${K3SV:-?} (k8s ${VER:-?}) · CNI: $CNI · LB: $LB"
echo "- **Ağ**: pod=\`${PODCIDR}\` · service=\`${SVCCIDR}\`"
echo "- **Test**: $T"
echo "- **Not**: ${NOTE:-—}"
echo
echo "## Nodelar ($NRDY/$NTOT Ready)"
echo
echo "| Node | IP | Rol | Durum | Sürüm |"
echo "|---|---|---|---|---|"
$K get nodes -o wide --no-headers 2>/dev/null | awk '{r="(agent)"; if (index($3,"control-plane")||index($3,"master")) r="server(cp)"; printf "| %s | %s | %s | %s | %s |\n", $1, $6, r, $2, $5}'
echo
echo "## Servisler"
echo
echo "| Servis | Erişim | Tür | Not |"
echo "|---|---|---|---|"
echo "| kube-api | \`https://$CP:6443\` | — | kubectl (\`k3s kubectl\`) buraya bağlanır |"
$K get svc -A --no-headers 2>/dev/null | awk -v ip="$CP" '$1!="cattle-system" && $1!="argocd" && ($3=="NodePort" || $3=="LoadBalancer") {
  p=$6; np=""; if (index(p,":")) { split(p,a,":"); np=a[2]; sub(/\/.*/,"",np) }
  ext=($5=="<none>"?ip:$5);
  printf "| %s | `http://%s:%s` | %s | %s/%s |\n", $2, ext, (np!=""?np:"80"), $3, $1, $2 }'
echo "| **Rancher UI** | \`$RURL\` | NodePort | $RINFO |"
[ "$AURL" != "—" ] && echo "| **ArgoCD UI** | \`$AURL\` | NodePort | $ANOTE |"
echo
echo "## Kullanıcılar"
echo
echo "- $KU"
echo
echo "<!-- OZET_BITI $CLUSTER_NAME -->"
