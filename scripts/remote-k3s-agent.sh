#!/bin/bash
# remote-k3s-agent.sh — AGENT VM
# KMODE | KOFD | SERVER_IP | K3S_TOKEN
set -e
echo "[1/3] k3s binary"
if [ "$KMODE" = "offline" ]; then
  echo "  offline: $KOFD/k3s/k3s"
  install -m755 "$KOFD/k3s/k3s" /usr/local/bin/k3s
else
  if [ -n "$KOFD" ] && [ -x "$KOFD"/k3s/k3s ]; then
    install -m755 "$KOFD"/k3s/k3s /usr/local/bin/k3s
  elif [ ! -x /usr/local/bin/k3s ]; then curl -sfL https://get.k3s.io | sh -; fi
fi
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
ExecStart=/usr/local/bin/k3s agent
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
ensure_unit
echo "[2/3] (imaj import [3/3]'te yapilir: socket agent baslayinca ayaqlir)"
echo "[3/3] agent baslat (server=$SERVER_IP)"
# server API ayakta bekle (token hash cluster'a yazilmasi zaman alabilir)
for i in $(seq 1 30); do
  code=$(curl -sk -o /dev/null -w "%{http_code}" --max-time 5 "https://$SERVER_IP:6443/version" 2>/dev/null)
  if [ "$code" = "401" ] || [ "$code" = "200" ]; then echo "  server API ok (deneme=$i)"; break; fi
  sleep 10
done
[ -n "$K3S_TOKEN" ] || { echo "HATA: K3S_TOKEN bos"; exit 1; }
mkdir -p /etc/rancher/k3s
cat > /etc/rancher/k3s/config.yaml <<EOF
server: https://$SERVER_IP:6443
token: $K3S_TOKEN
EOF
systemctl reset-failed k3s 2>/dev/null || true
systemctl daemon-reload
systemctl enable k3s 2>/dev/null || true
systemctl restart k3s
for i in $(seq 1 24); do systemctl is-active k3s | grep -q active && k3s kubectl get nodes 2>/dev/null | grep -q "$(hostname)" && break; sleep 10; done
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
echo "AGENT_DONE $(hostname) k3s=$(systemctl is-active k3s)"
