#!/bin/bash
# remote-k3s-server.sh — SERVER VM: k3s server (build-in etcd)
# KMODE | KOFD
set -e
echo "[1/4] k3s binary"
ensure_unit() {
  [ -f /etc/systemd/system/k3s.service ] && return 0
  cat > /etc/systemd/system/k3s.service <<'UNIT'
[Unit]
Description=Lightweight Kubernetes
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
Environment=K3S_TOKEN=***
ExecStart=/usr/local/bin/k3s server
KillMode=process
Delegate=true
LimitNOFILE=1048576
TasksMax=infinity
TimeoutStartSec=0
Restart=always
RestartSec=5s

[Install]
WantedBy=multi-user.target
UNIT
  systemctl daemon-reload
}
if [ "$KMODE" = "offline" ]; then
  echo "  offline: $KOFD/k3s/k3s"
  install -m755 "$KOFD/k3s/k3s" /usr/local/bin/k3s
else
  # surum tutarliligi: OFD'de test edilmis binary varsa onu kullan
  if [ -n "$KOFD" ] && [ -x "$KOFD"/k3s/k3s ]; then
    install -m755 "$KOFD"/k3s/k3s /usr/local/bin/k3s
  elif [ ! -x /usr/local/bin/k3s ]; then curl -sfL https://get.k3s.io | sh -; fi
fi
ensure_unit
k3s --version | head -1
echo "[2/4] (imaj import [4/4]'te yapilir: containerd socket serverle ayaqlir)"
echo "[3/4] server baslat"
systemctl reset-failed k3s 2>/dev/null || true
systemctl enable k3s 2>/dev/null || true
systemctl restart k3s
for i in $(seq 1 30); do k3s kubectl get nodes 2>/dev/null | grep -q Ready && break; sleep 10; done
k3s kubectl get nodes
echo "[4/4] imaj import (socket ayakta) + token"
if [ "$KMODE" = "offline" ]; then
  for t in "$KOFD"/k3s/images/*.tar; do
    [ -e "$t" ] || continue
    echo "  import: $(basename "$t")"
    k3s ctr images import "$t" >/dev/null 2>&1 || true
  done
  k3s ctr images ls -q | grep -q "a484819eb602" && k3s ctr images tag $(k3s ctr images ls -q | grep a484819eb602 | head -1) docker.io/library/nginx:1.25 2>/dev/null || true
  k3s ctr images ls -q | grep -q "34a6f107f29c" && k3s ctr images tag $(k3s ctr images ls -q | grep 34a6f107f29c | head -1) quay.io/metallb/controller:v0.16.2 2>/dev/null || true
  echo "  store: $(k3s ctr images ls -q 2>/dev/null | grep -cv '^sha256') isimli imaj"
fi
echo "  token: $(cut -c1-12 /var/lib/rancher/k3s/server/token)..."
echo "SERVER_DONE $(hostname)"
