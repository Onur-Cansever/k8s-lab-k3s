# 01 — Kurulum (Server + 3 Agent)

## 1.1 Server (controller VM, 192.168.10.73)

```bash
ssh root@192.168.10.73 'cat > /root/k3s-server.sh' < scripts/k3s-server.sh
ssh root@192.168.10.73 'bash /root/k3s-server.sh'
```

Script:

```bash
#!/bin/bash
set -euo pipefail
systemctl is-active k3s >/dev/null && { echo "k3s zaten ayakta"; exit 0; }
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode=644" sh -
mkdir -p /root/.kube && cp /etc/rancher/k3s/k3s.yaml /root/.kube/config
k3s kubectl get nodes
```

- `--write-kubeconfig-mode=644` → /root/.kube/config'te okunabilir kubeconfig.
- k3s, containerd'ü kurar ve etcd'i gömülü çalıştırır; ayrıca paket gerekmez.
- Server aynı zamanda "kendi worker'ı" değildir; pod'lar 3 agent'a dağılır
  (control-plane taint'i varsayılan olarak durur).

## 1.2 Agent'lar (.74 / .75 / .76)

```bash
for ip in 74 75 76; do
  ssh root@192.168.10.$ip 'cat > /root/k3s-agent.sh' < scripts/k3s-agent.sh &
done; wait
for ip in 74 75 76; do
  ssh root@192.168.10.$ip 'bash /root/k3s-agent.sh' &
done; wait
```

Script (token'ı server'dan kendisi alır):

```bash
#!/bin/bash
set -euo pipefail
SERVER=192.168.10.73
systemctl is-active k3s-agent >/dev/null && { echo "agent zaten ayakta"; exit 0; }
TOKEN=$(ssh -o BatchMode=yes root@$SERVER 'sudo k3s kubeconfig 2>/dev/null; \
  cat /var/lib/rancher/k3s/server/token | awk "{print \$2}"' 2>/dev/null)
[ -z "$TOKEN" ] && TOKEN=$(ssh -o BatchMode=yes root@$SERVER 'cat /var/lib/rancher/k3s/server/token')
export K3S_URL=https://$SERVER:6443
export K3S_TOKEN=$TOKEN
curl -sfL https://get.k3s.io | sh -
```

> Token dosyası: `/var/lib/rancher/k3s/server/token` (format: `agent:TOKEN`);
> script ikinci sütunu ayıklar, yoksa satırı olduğu gibi kullanır.

## 1.3 Doğrulama

```bash
ssh root@192.168.10.73 'k3s kubectl get nodes -o wide'
# Beklenen: 1 controller (role: control-plane) + 3 worker, tümü Ready
```

## MetalLB Kurulumundaki Tur (dikkat)

1. `k3s kubectl apply -f metallb-native.yaml` (controller + speaker + CRD'ler)
2. Bekle: `k3s kubectl -n metallb-system get deploy metallb-controller -o jsonpath='{.status.availableReplicas}'` == `1`
   (ilk kurulumda image pull'u 1-3 dk surer; webhook ayakta olmadan pool uygulanmaz)
3. `k3s kubectl apply -f metallb.yaml` (pool + L2)
