# 05 — Geri Alma (k3s Uninstall)

k3s'in resmi kaldırma script'i her şeyi temizler (servis, binary,
containerd, /var/lib/rancher):

```bash
# orion'dan:
for ip in 74 75 76; do
  ssh root@192.168.10.$ip 'curl -sfL https://get.k3s.io | sh -s- uninstall-k3s-agent' &
done; wait
ssh root@192.168.10.73 'curl -sfL https://get.k3s.io | sh -s- uninstall-k3s'
```

İsterseniz `--purge` ekleyin (kubelet/cri config'leri dahil tüm kalıntılar).

Kabuk konforu (docs/07) ayrı bir kalıntıdır: teardown script'i
`/etc/profile.d/k8s-shell.sh` dosyasını da siler; elle kaldırıyorsanız
`rm -f /etc/profile.d/k8s-shell.sh` yeterlidir (kubeconfig'lere dokunmaz).

## Doğrulama

```bash
for ip in 73 74 75 76; do
  ssh root@192.168.10.$ip 'systemctl is-active k3s k3s-agent 2>/dev/null; ls /var/lib/rancher 2>/dev/null || echo K3S_TEMIZ'
done
# Beklenen: inactive/unknown + K3S_TEMIZ
```

## VM'lerin durumu

Disk/hostname/SSH/lease korunur → `README.md → Hızlı Başlangıç` ile
k3s yeniden kurulabilir. VM'leri tamamen silmek için bkz.
k8s-lab-vanilla/docs/07-geri-alma.md.
