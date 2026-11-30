# 02 — Adım Adım Kurulum (k3s)

Script (driver makine, VM'lere ssh):
```bash
cd scripts/

# 1 CP+1W:          # 1 CP+NW:
MODE=online ./k3s-lab-install.sh base 192.168.10.73 192.168.10.74
MODE=online ./k3s-lab-install.sh server 192.168.10.73
MODE=online ./k3s-lab-install.sh agent  192.168.10.73 192.168.10.74   # N agent: N ip
MODE=online ./k3s-lab-install.sh test   192.168.10.73
MODE=online ./k3s-lab-install.sh shell  192.168.10.73 192.168.10.74   # SON ADIM: k alias + tab tamalama

# OFFLINE (OFD her VM'de /root/offline; k3s/ + imajlar):
MODE=offline OFD=/root/offline ./k3s-lab-install.sh server 192.168.10.73
```

## ADIM 1 — base (her VM)
```
[1/3] swap kalici kapali
[2/3] cgroup v2
[3/3] eski k3s/k8s kalintilari
BASE_DONE <hostname>
```
Vanilla'dan farki: containerd/K8s RPM adimlari YOK (k3s getiriyor).

## ADIM 2 — server
```
[1/4] k3s binary            (online: get.k3s.io | sh ; offline: OFD/k3s/k3s)
[2/4] imajlar (offline)     OFD/k3s/images/*.tar → k3s images import
[3/4] server baslat         systemctl restart k3s → node Ready bekle
NAME     STATUS   ROLES                                        AGE   VERSION
k8sdig.. Ready    control-plane,etcd                           ...   v1.37.2+k3s1
[4/4] worker token          /var/lib/rancher/k3s/server/token
SERVER_DONE
```
Elle (server):
```bash
# online
curl -sfL https://get.k3s.io | sh -
# offline
install -m755 /root/offline/k3s/k3s /usr/local/bin/k3s
systemctl restart k3s
k3s kubectl get nodes
```
> k3s server build-in **etcd**'yi de calistirir (1 server lab icin yetersiz
> kalir; calisma ortaminda 3 server + HA veya agent'lari datastore olarak
> kullanan mimari tercih edin).

## ADIM 3 — agent
```
AGENT: 192.168.10.74 (server=192.168.10.73)
--- 192.168.10.74
[1/3] k3s binary
[2/3] imajlar (offline)
[3/3] agent baslat
  /etc/rancher/k3s/config.yaml:
    server: https://192.168.10.73:6443
    token: <server token>
AGENT_DONE
  nodes: (server uzerinden) tumu Ready
AGENT_HEPSI_TAMAM
```
Elle (agent):
```bash
# online:
curl -sfL https://get.k3s.io | K3S_URL=https://192.168.10.73:6443 \
  K3S_TOKEN=*** sh -
# offline: binary yukle + /etc/rancher/k3s/config.yaml yaz + systemctl restart k3s
```

## ADIM 4 — test
Bkz. `03-test-senaryosu.md` (MetalLB + nginx + scale + checklist).
`test` sub-komutu MetalLB'i de kurar (k3s'te ayri adim gerekmez).

## ADIM 5 — shell (son adım: k alias + tab tamamlama)
```
SHELL (k alias + tab tamalama): 192.168.10.73
kubectl tabani: k3s kubectl          <- kubectl paketi yoktur, k3s'ün gömülüsü kullanilir
hedef kullanicilar: root
  root: kubeconfig tamamlandi (kaynak: /etc/rancher/k3s/k3s.yaml)
yazildi: /etc/profile.d/k8s-shell.sh
--- dogrulama (root):
  k fonksiyonu      : OK
  k tab tamalamasi  : OK
  kaz fonksiyonu    : OK
  ornek adaylar     : OK (...)
SHELL_SETUP_DONE
SHELL_HEPSI_TAMAM
```
Etkinleşme yeni oturumla; ayrıntı + geri alma: `07-kabuk-konforu.md`.

## Geri alma
`k3s-lab-install.sh teardown <ip...>` → `k3s-uninstall.sh` (build-in
containerd/CNI dahil her seyi kaldirir). Detay: `06-geri-alma.md`.

## Sık sorunlar
| Belirti | Neden | Cozum |
|---|---|---|
| agent "failed to connect to https://..." | server token/K3S_URL yanlis | `/etc/rancher/k3s/config.yaml`'i kontrol et |
| agent "hash does not match" (server log) | server henüz bootstrap'te, token hash cluster'a yazilmamisi | server'in `Ready` olmasini ve API'sinin (6443) yanit vermesini bekle; agent kendini yeniden dener |
| agent "invalid token format" | config'e bozuk/kesilmis token yazilmis | token server'daki `cat /var/lib/rancher/k3s/server/token` ile birebir ayni olsun (79 karekter, son satir dahil) |
| k3s servis "203/EXEC" | `/usr/local/bin/k3s` yok/bozuk | `install -m755 $OFD/k3s/k3s /usr/local/bin/k3s` |
| offline import "connection refused" | containerd socket henuz ayakta degil | import'u k3s baslamadan SONRA yap (script bunu otomatik yapiyor) |
| LB IP yok | MetalLB speaker yok / pool yok | `k3s kubectl -n metallb-system get pods` + pool |
| offline: ImagePullBackOff | imaj import edilmemis | `OFD/k3s/images/*.tar` tam mi? `k3s images import` |
| k3s crash: "swap" | swap aktif | dok. 01: fstab + swapoff |
