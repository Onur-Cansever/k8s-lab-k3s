# 00 — Neden k3s ve Ürün Farkları

## Amaç

Aynı 4 VM üzerinde, vanilla kubeadm ortamının ([k8s-lab-vanilla](https://github.com/Onur-Cansever/k8s-lab-vanilla))
karşılaştırması için k3s'ü kurmak: kurulum hızı, işletim yükü ve
davranış farklarını görmek.

## k3s'in konumu

- Tek komutla kurulum, gömülü etcd/traefik/metrics-server.
- CNCF **conformance** sertifikası vardır (üretim için güvenli dağıtım).
- Varsayılan ayak izi küçüktür (server ~500MB RAM).
- "Vanilla" değildir: bazı upstream API/bileşen kapalı ya da değiştirilmiştir.

## Ürün Farkları (vanilla k8s'e göre)

| Konu | Vanilla (kubeadm) | k3s |
|---|---|---|
| CNI | Cilium (kube-proxy replacement; biz kurduk) | Flannel (gömülü) |
| Ingress | ayrı (Rancher/MetalLB tarafı) | traefik (gömülü) |
| Servis proxy | Cilium kube-proxy replacement (kube-proxy YOK) | k3s proxy |
| Metrics | ayrı metrics-server | gömülü |
| Kapalı API'ler | — | ör. `CustomResourceDefinition` subresources, bazı scheduler API'leri |
| Kurulum süresi | ~10-15 dk | ~2-3 dk |
| Kubernetes baz | v1.37.2 (aynı) | v1.37.2+k3s1 (aynı baz) |

**Test senaryomuz** (nginx deployment + LoadBalancer + scale) her ikisinde de
birebir çalışır; farklar daha çok "EKS'teki config'im burada aynen mi
çalışır?" sorusuna yanıt arayan durumlarda ortaya çıkar.

## Varsayımlar

- 4 VM hazır (IP/SSH: README'deki tablo), SELinux disabled, firewalld off.
- k3s, containerd'ü kendisi kurar → ayrıca paket kurulması **gerekmez**.
- MetalLB pool: 192.168.10.80-84 (DHCP aralığı dışı).
- Rancher, k3s'i birinci sınıf destekler (aynı `cattle-system` kurulumu).
