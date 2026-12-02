# 07 — Kabuk Konforu (konfor adımı)

`k` = tab tamalamalı kubectl. k3s'te ayrı bir kubectl paketi olmadığından
script otomatik **`k3s kubectl`** tabanını kullanır — vanilla repodaki
`k` kas hafızası aynen geçerli olur. Kurulum node'lara **sistem geneldir**
(`/etc/profile.d/k8s-shell.sh`).

## Ne kurulur

| Girdi | Amaç |
|---|---|
| `k` | kubectl (= `k3s kubectl`; her yerde TAB çalışır; argümansız help basar) |
| `ka` | `k` ile aynı (alias sevenler için) |
| `kaz` | `kubectl -n <ns>` — ilk TAB **namespace** tamamlar, sonrası kubectl tamalaması |
| `kubeadm`, `helm` | tab tamalaması (binary varsa; k3s node'larında genelde yok) |

## Kurulum

```bash
# driver'dan (test geçtikten SONRA, son adım olarak — server'a ve agent'lara):
MODE=online ./k3s-lab-install.sh shell 192.168.10.73 192.168.10.74 ...
```

Elle (node'da): `./shell-setup.sh`
- Hedef kullanıcılar: `root` + (varsa) `kuber`; değiştirme:
  `USERS="root admin" ./shell-setup.sh`
- `~/.kube/config` yoksa `/etc/rancher/k3s/k3s.yaml`'den tamamlanır
  (kaynak belirtmek için: `KUBECFG=/yol/kubeconfig.yaml ./shell-setup.sh`).
- Idempotentir — istenildiği kadar tekrar koşulabilir.
- Agent node'larında API erişimi server sertifikasıyla gelir; kubeconfig
  orada agent'ta kurulu `/etc/rancher/k3s/k3s.yaml`'den alınır.

## Etkinleşme

Yeni oturumla gelir: `exit` + yeniden ssh (veya mevcut oturumda `exec bash`).

## Doğrulama

```bash
k get nodes                # calisir (k3s kubectl get nodes)
complete -p k              # k icin tablama bagli (complete -p k bos degil)
complete -p kaz            # complete -F __k8s_kaz kaz
# canli test: "k get po" yazip TAB -> pods... adaylari gelir
#             "kaz kube" yazip TAB -> kube-system vb. namespace'ler gelir
```

`shell-setup.sh` bu kontrolleri kendi de basar ve `SHELL_SETUP_DONE` ile
biter (kontrol düşerse non-zero exit).

## Geri alma

```bash
rm -f /etc/profile.d/k8s-shell.sh   # kubeconfig'e dokunmaz
```

> **NOT:** k3s'in kendi akışında `kubectl` komutu yoktur (`k3s kubectl`
> gerekir). `k` bunun yerine geçer; ayrıca `alias kubectl='k3s kubectl'`
> yazmanıza gerek kalmaz.
