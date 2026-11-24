#!/bin/bash
# remote-k3s-base.sh — HER VM'de: k3s altyapisi hazirligi
set -e
echo "[1/3] swap kalici kapali"
sed -i -E "s|^([[:alnum:]_/.-]+[[:space:]]+[[:alnum:]_-]+[[:space:]]+)swap\b|\1#K8S-OFF swap|" /etc/fstab
swapoff -a 2>/dev/null || true
[ -z "$(swapon --show=NAME)" ] || { echo "  HATA: swap aktif"; exit 1; }
echo "[2/3] cgroup v2"
if [ "$(stat -fc %T /sys/fs/cgroup)" != "cgroup2fs" ]; then
  grubby --update-kernel=ALL --args=systemd.unified_cgroup_hierarchy=1
  echo "REBOOT_GEREKLI"; exit 10
fi
echo "[3/3] eski k3s/k8s kalintilari"
if command -v k3s-uninstall.sh >/dev/null; then k3s-uninstall.sh >/dev/null 2>&1 || true; fi
kubeadm reset -f >/dev/null 2>&1 || true
dnf -y remove kubelet kubeadm kubectl >/dev/null 2>&1 || true
rm -rf /var/lib/rancher/k3s /etc/rancher /etc/kubernetes /var/lib/etcd /var/lib/kubelet
echo "BASE_DONE $(hostname) swap=$(swapon --show|wc -l) cg=$(stat -fc %T /sys/fs/cgroup)"
