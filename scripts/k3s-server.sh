#!/bin/bash
# k3s-server.sh — controller VM (.73) üzerinde k3s server
set -euo pipefail
if systemctl is-active k3s >/dev/null; then
  echo "k3s zaten ayakta"; k3s kubectl get nodes; exit 0
fi
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode=644" sh -
mkdir -p /root/.kube
cp /etc/rancher/k3s/k3s.yaml /root/.kube/config
k3s kubectl get nodes
echo K3S_SERVER_DONE
