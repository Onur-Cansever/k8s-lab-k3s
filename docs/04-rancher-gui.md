# 04 — Rancher GUI

Rancher, k3s'i **birinci sınıf** destekler (önerilen dağıtım olarak listelenir).
Kurulum, vanilla repodakiyle aynıdır:

```bash
ssh root@192.168.10.73 'cat > /root/rancher-install.sh' < scripts/rancher-install.sh
ssh root@192.168.10.73 'bash /root/rancher-install.sh'
```

Script (k3s uyarlama: `k3s kubectl` + `k3s helm` kullanır):

1. `cattle-system` namespace.
2. `rancher` LoadBalancer servisi (MetalLB pool'dan IP alır).
3. `helm upgrade --install rancher rancher-stable/rancher -n cattle-system --set replicas=1`.
4. Bootstrap parolası + URL çıktısı.

Erişim: `http://<Rancher-LB-IP>/` → bootstrap parola → kendi parolanız.

Kaldırma:

```bash
k3s kubectl -n cattle-system delete svc rancher
k3s helm uninstall rancher -n cattle-system
```
