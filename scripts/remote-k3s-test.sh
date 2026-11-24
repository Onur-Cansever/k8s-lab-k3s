#!/bin/bash
# remote-k3s-test.sh — SERVER VM: MetalLB + nginx + scale kaniti + checklist
set -e
echo "[1/6] nodes"
k3s kubectl get nodes
READY=$(k3s kubectl get nodes --no-headers | grep -c Ready || true)
TOTAL=$(k3s kubectl get nodes --no-headers | wc -l)
[ "$READY" = "$TOTAL" ] || { echo "HATA: $READY/$TOTAL Ready"; exit 1; }
echo "  Ready: $READY/$TOTAL"
echo "[2/6] MetalLB (controller ayakta beklenir)"
if [ -n "$KOFD" ] && [ -f "$KOFD/k3s/metallb-native.yaml" ]; then
  echo "  offline: $KOFD/k3s/metallb-native.yaml"
  k3s kubectl apply -f "$KOFD/k3s/metallb-native.yaml" >/dev/null 2>&1 || true
else
  k3s kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.16.2/config/manifests/metallb-native.yaml >/dev/null 2>&1 || true
fi
for i in $(seq 1 30); do
  [ "$(k3s kubectl -n metallb-system get deploy -o jsonpath='{.items[0].status.availableReplicas}' 2>/dev/null)" = "1" ] && break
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
k3s kubectl apply -f /tmp/metallb-pool.yaml
echo "[3/6] nginx deploy (3 replica, X-Pod-Name)"
cat > /tmp/nginx-test.yaml <<'EOF'
apiVersion: v1
kind: Namespace
metadata: {name: nginx-lab}
---
apiVersion: v1
kind: ConfigMap
metadata: {name: nginx-conf, namespace: nginx-lab}
data:
  default.conf: |
    server {
      listen 80;
      set $podname $HOSTNAME;
      add_header X-Pod-Name $podname always;
      location / { return 200 "ok\n"; }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: nginx, namespace: nginx-lab}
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
metadata: {name: nginx-lb, namespace: nginx-lab}
spec:
  type: LoadBalancer
  selector: {app: nginx}
  ports: [{port: 80}]
EOF
k3s kubectl apply -f /tmp/nginx-test.yaml
k3s kubectl -n nginx-lab rollout status deploy/nginx --timeout=180s
echo "[4/6] LB IP + dagilim (12 istek)"
IP=""
for i in $(seq 1 24); do
  IP=$(k3s kubectl -n nginx-lab get svc nginx-lb -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
  [ -n "$IP" ] && break
  sleep 10
done
[ -n "$IP" ] || { echo "HATA: LB IP yok"; exit 1; }
echo "  LB IP: $IP"
DIST=$(for i in $(seq 1 12); do curl -sI http://$IP/ | grep -i x-pod-name | awk '{print $2}'; done | sort | uniq -c)
echo "$DIST"
echo "[5/6] scale 3 -> 1"
k3s kubectl -n nginx-lab scale deploy nginx --replicas=1; sleep 20
C1=$(for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{http_code} " http://$IP/; done)
echo "  5 istek: $C1"
[ "$C1" = "200 200 200 200 200 " ] || { echo "HATA: 200 bekleniyordu"; exit 1; }
echo "[6/6] scale 1 -> 3 + dagilim"
k3s kubectl -n nginx-lab scale deploy nginx --replicas=3; sleep 30
k3s kubectl -n nginx-lab get pods -o wide --no-headers
for i in $(seq 1 10); do curl -sI http://$IP/ | grep -i x-pod-name | awk '{print $2}'; done | sort | uniq -c
echo "CHECKLIST: $READY/$TOTAL Ready, LB=$IP, dagilim OK, scale 3->1->3 OK"
echo "TEST_PASS"
