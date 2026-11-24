#!/bin/bash
# test-nginx.sh — k3s uzerinde LB pod dagilimi kaniti + scale 3->1->3
# Kullanim: server VM'de  (k3s kubectl ile)
set -uo pipefail
K="k3s kubectl"
NS=nginx-lab
$K -n $NS get pods >/dev/null 2>&1 || { echo "deployment yok: once nginx-deploy.yaml uygula"; exit 1; }
# X-Pod-Name header'i (add_header, modul gerekmez)
$K -n $NS create configmap nginx-conf \
  --from-literal=default.conf='
server {
    listen 80;
    set $podname $HOSTNAME;
    add_header X-Pod-Name $podname always;
    location / { return 200 "ok\n"; }
}' --dry-run=client -o yaml | $K apply -f - >/dev/null 2>&1
$K -n $NS rollout restart deployment nginx >/dev/null
sleep 35
IP=$($K -n $NS get svc nginx-lb -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
[ -z "$IP" ] && { echo "LB IP yok"; exit 1; }
echo "LB IP: $IP"
podhdr() { curl -sI http://$IP/ | grep -i x-pod-name | awk '{print $2}'; }
echo "=== 12 istek, pod dagilimi:"
for i in $(seq 1 12); do podhdr; done | sort | uniq -c
echo "=== SCALE 3 -> 1"
$K -n $NS scale deployment nginx --replicas=1; sleep 20
$K -n $NS get pods -o wide --no-headers | awk '{print "  "$1, $3, $7}'
echo -n "  5 istek: "; for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{http_code} " http://$IP/; done; echo
echo "=== SCALE 1 -> 3"
$K -n $NS scale deployment nginx --replicas=3; sleep 30
$K -n $NS get pods -o wide --no-headers | awk '{print "  "$1, $3, $7}'
echo "  10 istek dagilimi:"
for i in $(seq 1 10); do podhdr; done | sort | uniq -c
echo "TEST_DONE"
