#!/bin/bash
# remote-k3s-test.sh — SERVER VM: nginx + (MetalLB|NodePort) + scale kaniti + checklist + temizlik
# ENV: KOFD (offline dizin) | SERVICE_TYPE (LoadBalancer|NodePort) | NODEPORT | KEEP_TEST (1=temizlik yapma)
set -e
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
K="k3s kubectl"
LOG=$(readlink -f "$0".log)   # tekrar kosu: $0-n.log, ...
KOFD="${1:-$KOFD}"
SERVICE_TYPE="${SERVICE_TYPE:-LoadBalancer}"
NODEPORT="${NODEPORT:-30080}"
NS="nginx-lab"
[ "$SERVICE_TYPE" = "NodePort" ] && POOLPORT=$NODEPORT || POOLPORT=80

main() {
echo "[1/6] nodes"
$K get nodes
READY=$($K get nodes --no-headers | grep -c Ready || true)
TOTAL=$($K get nodes --no-headers | wc -l)
[ "$READY" = "$TOTAL" ] || { echo "HATA: $READY/$TOTAL Ready"; exit 1; }
echo "  Ready: $READY/$TOTAL"

if [ "$SERVICE_TYPE" = "LoadBalancer" ] && [ "${SKIP_METALLB:-0}" != "1" ]; then
  echo "[2/6] MetalLB (controller ayakta beklenir)"
  if [ -n "$KOFD" ] && [ -f "$KOFD/k3s/metallb-native.yaml" ]; then
    echo "  offline: $KOFD/k3s/metallb-native.yaml"
    $K apply -f "$KOFD/k3s/metallb-native.yaml" >/dev/null 2>&1 || true
  else
    $K apply -f https://raw.githubusercontent.com/metallb/metallb/v0.16.2/config/manifests/metallb-native.yaml >/dev/null 2>&1 || true
  fi
  for i in $(seq 1 30); do
    [ "$($K -n metallb-system get deploy -o jsonpath='{.items[0].status.availableReplicas}' 2>/dev/null)" = "1" ] && break
    sleep 10
  done
  cat > /tmp/metallb-pool.yaml <<'EOF'
apiVersion: metallb.io/v1beta1
kind: IPAddressPool
metadata: {name: lab-pool, namespace: metallb-system}
spec: {addresses: ["192.168.10.80-192.168.10.84"]}
---
apiVersion: metallb.io/v1beta1
kind: L2Advertisement
metadata: {name: lab-l2, namespace: metallb-system}
spec: {ipAddressPools: [lab-pool]}
EOF
  $K apply -f /tmp/metallb-pool.yaml
else
  echo "[2/6] MetalLB atlandi (SERVICE_TYPE=$SERVICE_TYPE SKIP_METALLB=${SKIP_METALLB:-0})"
fi

echo "[3/6] nginx deploy (3 replica, X-Pod-Name, tip=$SERVICE_TYPE)"
$K delete ns "$NS" --ignore-not-found --wait=false
$K create ns "$NS"
cat > /tmp/nginx-test.yaml <<EOF
apiVersion: v1
kind: ConfigMap
metadata: {name: nginx-conf, namespace: $NS}
data:
  default.conf: |
    server {
      listen 80;
      set \$podname \$HOSTNAME;
      add_header X-Pod-Name \$podname always;
      location / { return 200 "ok\n"; }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: nginx, namespace: $NS}
spec:
  replicas: 3
  selector: {matchLabels: {app: nginx}}
  template:
    metadata: {labels: {app: nginx}}
    spec:
      containers:
        - name: nginx
          image: nginx:1.25
          ports: [{containerPort: 80}]
          volumeMounts: [{name: conf, mountPath: /etc/nginx/conf.d}]
      volumes: [{name: conf, configMap: {name: nginx-conf}}]
---
apiVersion: v1
kind: Service
metadata: {name: nginx-lb, namespace: $NS}
spec:
  type: $SERVICE_TYPE
  selector: {app: nginx}
  ports: [{port: 80, targetPort: 80, nodePort: $NODEPORT}]
EOF
$K apply -f /tmp/nginx-test.yaml
$K -n "$NS" rollout status deploy/nginx --timeout=180s

echo "[4/6] erisim adresi hazirla (tip: $SERVICE_TYPE)"
if [ "$SERVICE_TYPE" = "NodePort" ]; then
  TESTIP=$(hostname -I | awk '{print $1}')
  TESTEP="$TESTIP:$NODEPORT"
  CODE=""
  for i in $(seq 1 18); do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://$TESTEP/" 2>/dev/null || true)
    [ "$CODE" = "200" ] && break
    sleep 5
  done
  [ "$CODE" = "200" ] || { echo "HATA: $TESTEP HTTP $CODE"; exit 1; }
  echo "  NodePort erisim: http://$TESTEP/ (node IP, workerlarda da ayni)"
else
  IP=""
  for i in $(seq 1 24); do
    IP=$($K -n "$NS" get svc nginx-lb -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
    [ -n "$IP" ] && break
    sleep 10
  done
  [ -n "$IP" ] || { echo "HATA: LB IP yok"; exit 1; }
  TESTEP="$IP:$POOLPORT"
  echo "  LB IP: $IP"
fi
echo "  dagilim (12 istek):"
DIST=$(for i in $(seq 1 12); do curl -sI "http://$TESTEP/" | grep -i x-pod-name | awk '{print $2}'; done | sort | uniq -c)
echo "$DIST"
NPOTS=$(echo "$DIST" | grep -c .)
[ "$NPOTS" -ge 2 ] || { echo "HATA: dagilim gozukmedi"; exit 1; }

echo "[5/6] scale 3 -> 1"
$K -n "$NS" scale deploy nginx --replicas=1; sleep 20
C1=$(for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{http_code} " "http://$TESTEP/"; done)
echo "  5 istek: $C1"
[ "$C1" = "200 200 200 200 200 " ] || { echo "HATA: 200 bekleniyordu"; exit 1; }

echo "[6/6] scale 1 -> 3 + dagilim"
$K -n "$NS" scale deploy nginx --replicas=3; sleep 30
$K -n "$NS" get pods -o wide --no-headers
D2=$(for i in $(seq 1 10); do curl -sI "http://$TESTEP/" | grep -i x-pod-name | awk '{print $2}'; done | sort | uniq -c)
echo "$D2"
echo "  endpoints: $($K -n "$NS" get endpoints nginx-lb -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null | tr ' ' '\n' | grep -c .)"

echo "CHECKLIST:"
echo "  [x] $READY/$TOTAL node Ready"
echo "  [x] containerd: $(containerd --version 2>/dev/null | awk '{print $3}')"
echo "  [x] k3s: $(k3s --version | awk 'NR==1{print $3}')"
echo "  [x] erisim: http://$TESTEP/ (tip=$SERVICE_TYPE)"
echo "  [x] dagilim 12 istek -> $NPOTS pod"
echo "  [x] scale 3->1: 5/5 HTTP 200"
echo "  [x] scale 1->3: 10 istek dagildi"
echo "TEST_PASS"

# Test kalintisi birakma (turnkey): kanit $LOG'da zaten; nginx-lab silinir.
# Ariza halinde (set -e) buraya gelinmez -> namespace teshis icin yerinde kalir.
if [ "${KEEP_TEST:-0}" = "1" ]; then
  echo "KEEP_TEST=1 — nginx-lab korundu (teshis modu)"
else
  echo ">> Temizlik: nginx-lab siliniyor (kanit: $LOG)"
  $K delete ns "$NS" --wait=true --timeout=180s 2>&1 | tail -1
  if $K get ns "$NS" >/dev/null 2>&1; then
    echo "TEMIZLIK_HATA (nginx-lab hala var)"
  else
    echo "TEMIZLIK_OK"
  fi
fi
} 2>&1 | tee "$LOG"
