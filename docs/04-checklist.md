# 04 — Kurulum Sonrası Checklist (k3s)

Server VM'de çalıştırın (kubectl = `k3s kubectl`).

## A. Altyapı
```bash
[ ] swapon --show | wc -l                          # 0
[ ] stat -fc %T /sys/fs/cgroup                     # cgroup2fs
[ ] k3s version | head -1                          # k3s server version v1.37.x
[ ] bash -lc 'type k >/dev/null && complete -p k'  # k function + tab tamamlama kurulu (docs/07)
```

## B. Cluster
```bash
[ ] k3s kubectl get nodes                          # 1 server + N agent, hepsi Ready
[ ] k3s kubectl get pods -A                        # kube-system + traefik OK
[ ] k3s kubectl -n metallb-system get deploy       # controller AVAILABLE=1 (test sonrasi)
[ ] k3s kubectl get ipaddresspool -n metallb-system  # lab-pool
```

## C. Trafiği KANITLA (test sub-komutu bunlari otomatik kosar)
```bash
IP=$(k3s kubectl -n nginx-lab get svc nginx-lb -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
[ ] echo $IP                                       # LB IP atandi
[ ] for i in $(seq 1 12); do curl -sI http://$IP/ | grep -i x-pod-name; done | sort | uniq -c
                                                   # >=2 pod'a dagildi (ideali 3)
[ ] k3s kubectl -n nginx-lab scale deploy nginx --replicas=1 && sleep 20 \
    && for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{http_code} " http://$IP/; done; echo
                                                   # 200 200 200 200 200
[ ] k3s kubectl -n nginx-lab scale deploy nginx --replicas=3 && sleep 30 \
    && for i in $(seq 1 10); do curl -sI http://$IP/ | grep -i x-pod-name | awk '{print $2}'; done | sort | uniq -c
                                                   # >1 pod'a dagildi
```

## D. Arıza case'leri
| Test | Beklenti |
|---|---|
| `k3s kubectl -n nginx-lab delete pod <pod>` | 10 sn içinde yeniden; LB 200 devam |
| Agent'ta `systemctl stop k3s` | Node NotReady; trafik kalan agent'lara akar |

## E. Test kalıntısı kontrolü (turnkey teslim)
TEST_PASS sonrası script `nginx-lab` namespace'ini **otomatik siler** (kanıt logda kalır):
```bash
[ ] grep TEMIZLIK_OK /root/.rsh-remote-k3s-test.sh.log  # temizlik tamam
[ ] k3s kubectl get ns nginx-lab                        # 'not found' BEKLENİR
```
`KEEP_TEST=1` ile koştuysanız nginx-lab korunur (teşhis modu); arıza halinde de yerinde kalır.

Başarılı kurulum = A+B+C yeşil + E temiz.
