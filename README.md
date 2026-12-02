> **Durum (24.11.2026): KURULDU VE TEST EDİLDİ** — 1 server + 3 agent, nginx LB dagilimi kanitlandi (3→1→3 scale, X-Pod-Name). Ayni 4 VM vanilla k8s'den teardown ile devralindi.
# k8s-lab-k3s — 1 Server + 3 Agent k3s Test Ortamı

Oracle Linux 8.10 VM'leri üzerinde **k3s** ile kurulan; 1 server (control
plane) + 3 agent (worker) düzeninde, MetalLB LoadBalancer + Rancher (GUI)
içeren, tam geri alınabilir bir test ortamı.

> Bu lab, aynı donanım/topoloji üzerinde üç farklı ürünün (vanilla k8s, k3s,
> EKS Anywhere) davranışını karşılaştırmak için `k8s-lab-vanilla` ve
> `k8s-lab-eks-anywhere` repolarıyla birlikte tasarlanmıştır.

## Mimari

| VM | IP | Rol | Donanım |
|---|---|---|---|
| controller | 192.168.10.73 | k3s server (CP + embedded etcd) | 4 vCPU / 8 GiB |
| worker1 | 192.168.10.74 | k3s agent | 4 vCPU / 8 GiB |
| worker2 | 192.168.10.75 | k3s agent | 4 vCPU / 8 GiB |
| worker3 | 192.168.10.76 | k3s agent | 4 vCPU / 8 GiB |

## Sürümler

| Bileşen | Sürüm |
|---|---|
| k3s | v1.37.2+k3s1 (upstream k8s 1.37 ile eş — vanilla repodakiyle aynı baz) |
| MetalLB | v0.16.2 |
| Rancher | en yeni stable |
| OS | Oracle Linux 8.10 (SELinux disabled, firewalld off) |

## Tek giriş noktası

```bash
cd scripts
MODE=online  ./k3s-lab-install.sh base   192.168.10.73 192.168.10.74 ...
MODE=online  ./k3s-lab-install.sh server 192.168.10.73
MODE=online  ./k3s-lab-install.sh agent  192.168.10.73 192.168.10.74 ...   # 1..N agent
MODE=online  ./k3s-lab-install.sh test   192.168.10.73                    # MetalLB+nginx+scale+checklist
MODE=online  ./k3s-lab-install.sh kuber  192.168.10.73 ...                # cluster admin 'kuber' (docs/09)
MODE=online  ./k3s-lab-install.sh shell  192.168.10.73 ...                # k alias + tab tamalama
CLUSTER_NAME=<ad> ./k3s-lab-install.sh summary 192.168.10.73              # SON ADIM: mini kurulum özeti (docs/10)
MODE=online  ./k3s-lab-install.sh teardown <ip...>
# OFFLINE (internet yok): MODE=offline OFD=/root/offline ... (OFD: k3s/ + imajlar)
```
Her adım echo ile yazılır; 1 server + 1 agent için `agent`'a tek ip verilir.

## Dokümantasyon

| # | Belge |
|---|---|
| 00 | [docs/00-planimiz.md](docs/00-planimiz.md) — Neden k3s, varsayımlar |
| 01 | [docs/01-gereksinimler.md](docs/01-gereksinimler.md) — donanım/OS/offline varlıkları |
| 02 | [docs/02-adim-adim-kurulum.md](docs/02-adim-adim-kurulum.md) — script çıktılarının elle karşılığı |
| 03 | [docs/03-test-senaryosu.md](docs/03-test-senaryosu.md) — nginx scale 3→1, ölçülmüş kanıt |
| 04 | [docs/04-checklist.md](docs/04-checklist.md) — paket/node/LB/trafik kontrol case'leri |
| 05 | [docs/05-rancher-gui.md](docs/05-rancher-gui.md) — Rancher GUI |
| 06 | [docs/06-geri-alma.md](docs/06-geri-alma.md) — **uninstall ile tam sıfır** |
| 07 | [docs/07-kabuk-konforu.md](docs/07-kabuk-konforu.md) — k alias + tab tamamlama |
| 08 | [docs/08-helm-ve-argocd.md](docs/08-helm-ve-argocd.md) | Helm (gömülü) + ArgoCD — kurulum sonrası |
| 09 | [docs/09-kuber.md](docs/09-kuber.md) | kuber admin kullanıcısı (k3s kubectl fallback) |
| 10 | [docs/10-kurulum-ozeti.md](docs/10-kurulum-ozeti.md) | **Standart son adım:** mini kurulum özeti formatı (servis linkleri, admin/parola) |

## Önemli Not (ürün farkı)

k3s, CNCF conformance geçmiş hafif dağıtımdır; bazı API'ler varsayılan
olarak kapalıdır (ör. `kube-proxy` yerine servis proxy k3s proxy,
`metrics-server`/traefik gömülü gelir). Vanilla k8s'ten farklı davranış
görseniz [docs/00-planimiz.md](docs/00-planimiz.md) §Ürün Farkları
bölümüne bakın.
