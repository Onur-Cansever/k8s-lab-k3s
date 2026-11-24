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

## Dokümantasyon

| # | Belge |
|---|---|
| 0 | [docs/00-planimiz.md](docs/00-planimiz.md) — Neden k3s, varsayımlar |
| 1 | [docs/01-kurulum.md](docs/01-kurulum.md) — server + 3 agent |
| 2 | [docs/02-metallb.md](docs/02-metallb.md) — LoadBalancer |
| 3 | [docs/03-test-senaryosu.md](docs/03-test-senaryosu.md) — nginx scale 3→1 |
| 4 | [docs/04-rancher-gui.md](docs/04-rancher-gui.md) |
| 5 | [docs/05-geri-alma.md](docs/05-geri-alma.md) — **uninstall ile tam sıfır** |

## Hızlı Başlangıç

```bash
ssh root@192.168.10.73 'cat > /root/k3s-server.sh' < scripts/k3s-server.sh
ssh root@192.168.10.73 'bash /root/k3s-server.sh'
for ip in 74 75 76; do
  ssh root@192.168.10.$ip 'cat > /root/k3s-agent.sh' < scripts/k3s-agent.sh &
done; wait
for ip in 74 75 76; do ssh root@192.168.10.$ip 'bash /root/k3s-agent.sh' & done; wait
kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.16.2/config/manifests/metallb-native.yaml
kubectl apply -f scripts/metallb.yaml
kubectl apply -f scripts/nginx-deploy.yaml
bash scripts/test-nginx.sh
```

## Önemli Not (ürün farkı)

k3s, CNCF conformance geçmiş hafif dağıtımdır; bazı API'ler varsayılan
olarak kapalıdır (ör. `kube-proxy` yerine servis proxy k3s proxy,
`metrics-server`/traefik gömülü gelir). Vanilla k8s'ten farklı davranış
görseniz [docs/00-planimiz.md](docs/00-planimiz.md) §Ürün Farkları
bölümüne bakın.
