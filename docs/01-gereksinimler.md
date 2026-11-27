# 01 — Gereksinimler (k3s)

k3s, vanilla k8s laboratuvurdan farkli olarak **tek binary + build-in
containerd/CNI/ingress** sundugu icin gereksinimler daha azdir.

## Donanim
| Kaleme | Minimum | Lab'ta |
|---|---|---|
| VM | 2 (1 server + 1 agent) | 4 (1 server + 3 agent) |
| CPU | 2 vCPU | 4 vCPU |
| RAM | 2 GB (server 4 GB) | 8 GB |
| Disk | 20 GB | 40 GB |
| Ag | Ayni L2 (join + MetalLB) | 192.168.10.0/24 |
| LB havuzu | 5 IP | 192.168.10.80-84 |

## OS
- Oracle Linux 8.10, x86_64 (vanilla ile ayni)
- **Swap KALICI kapali** (kubelet/cgroup kurali ayni; dokumani
  `k8s-lab-vanilla/docs/01-gereksinimler.md` — ayni fstab sed + swapoff)
- **cgroup v2** ayni kontrol (`stat -fc %T /sys/fs/cgroup` = cgroup2fs)

## K8s paketleri GEREKMEZ
k3s kendi containerd'i, CNI'si (Flannel varsayilan), ingress-nginx'i (traefik
varsayilan) ve servis proxy'sini binary icerisinden calistirir. Boylece:
- OL8'da containerd paketi arama / CRI v1 derdi YOK
- CNI ayri apply YOK (server build-in Flannel kullanir)

## Kurulum varligi
| Varlik | Online | Offline (OFD) |
|---|---|---|
| k3s binary (~85 MB) | `curl https://get.k3s.io \| sh` | `OFD/k3s/k3s` dosyasi |
| build-in imajlar | ilk calistirmada cekilir | `OFD/k3s/images/*.tar` → `k3s images import` |
| MetalLB | URL'den apply | `k3s kubectl apply` (manifest yerel) |
| nginx (test) | docker.io'dan | imaj tar'lari icerinde |

## Surum (test edilmis)
- k3s **v1.37.2+k3s1** (binary, `k3s version`)
- MetalLB v0.16.2
- nginx 1.25
