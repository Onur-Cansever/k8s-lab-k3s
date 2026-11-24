#!/bin/bash
# teardown-k3s.sh — orion'dan: k3s + eklentiler tam sıfır (docs/05)
set -uo pipefail
CP=root@192.168.10.73
WORKERS="root@192.168.10.74 root@192.168.10.75 root@192.168.10.76"

echo "[1/3] eklentiler (rancher/test/metallb)..."
ssh -o BatchMode=yes "$CP" '
  k3s kubectl delete ns cattle-system --ignore-not-found --timeout=300s 2>/dev/null
  k3s kubectl delete ns nginx-lab --ignore-not-found --timeout=120s 2>/dev/null
  k3s kubectl delete ns metallb-system --ignore-not-found --timeout=120s 2>/dev/null
'

echo "[2/3] agent uninstall..."
for h in $WORKERS; do
  ssh -o BatchMode=yes "$h" 'curl -sfL https://get.k3s.io | sh -s- uninstall-k3s-agent --purge' &
done
wait

echo "[3/3] server uninstall..."
ssh -o BatchMode=yes "$CP" 'curl -sfL https://get.k3s.io | sh -s- uninstall-k3s --purge'

echo "--- doğrulama:"
for h in $CP $WORKERS; do
  st=$(ssh -o BatchMode=yes "$h" 'systemctl is-active k3s 2>/dev/null; systemctl is-active k3s-agent 2>/dev/null; [ -d /var/lib/rancher/k3s ] && echo KALINTI || echo K3S_TEMIZ')
  echo "$h => $(echo $st | tr '\n' ' ')"
done
echo TEARDOWN_DONE
