#!/bin/bash
# k3s-agent.sh — worker VM'de k3s agent (token'ı server'dan alır)
set -uo pipefail
SERVER=192.168.10.73
if systemctl is-active k3s-agent >/dev/null; then
  echo "agent zaten ayakta"; exit 0
fi
RAW=$(ssh -o BatchMode=yes root@$SERVER 'cat /var/lib/rancher/k3s/server/token')
# token dosyası formatı: "agent:<token>" (eski sürümlerde sadece token)
TOKEN="${RAW#agent:}"
[ -n "$TOKEN" ] || { echo "HATA: token alınamadı"; exit 1; }
export K3S_URL="https://$SERVER:6443"
export K3S_TOKEN="$TOKEN"
curl -sfL https://get.k3s.io | sh -
echo K3S_AGENT_DONE
