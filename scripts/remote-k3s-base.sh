#!/bin/bash
# remote-k3s-base.sh — HER VM'de: k3s altyapisi hazirligi
set -e
echo "[0/3] SELinux + firewalld kapali (OL8 kurumsal makinelerde sarti; reboot zaten cgroup icin gerekli)"
getenforce 2>/dev/null | grep -qi "^disabled$" || { setenforce 0 2>/dev/null || true; sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config; }
systemctl is-active --quiet firewalld && { systemctl disable --now firewalld; echo "  firewalld kapatildi"; } || echo "  firewalld zaten kapali"
echo "[0b/3] saat senkronu — STANDART: chronyd (ntpd varsa kapatilir, yerine chronyd kurulur)"
for svc in ntpd ntp; do
  systemctl is-active --quiet "$svc" 2>/dev/null && { systemctl disable --now "$svc" 2>/dev/null; echo "  $svc kapatildi (yerine chronyd)"; }
  systemctl is-enabled --quiet "$svc" 2>/dev/null && systemctl disable "$svc" 2>/dev/null
done
systemctl is-active --quiet chronyd || systemctl is-enabled --quiet chronyd || { rpm -q chrony >/dev/null 2>&1 || dnf -y -q install chrony; systemctl enable --now chronyd >/dev/null 2>&1; }
chronyc -a makestep >/dev/null 2>&1; sleep 3; chronyc -a burst 4/10 >/dev/null 2>&1; sleep 4
timedatectl | grep -q "synchronized: yes" || { echo "  HATA: chrony senkron edilemedi"; exit 1; }
echo "  saat: $(date '+%F %T %z') (chronyd senkron)"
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
