# 09 — Cluster admin kullanıcısı: `kuber` (k3s)

`kubectl` operasyonları **root yerine `kuber`** kullanıcıyla yürütülür
(k8s-lab-vanilla docs/09 ile aynı desen; script iki repoda da ortaktır).

## Kural
- Kullanıcı: `kuber`, parola = kullanıcı adı (varsayılan; `KUBER_PW` ile değiştirilir), `wheel` üyesi.
- `sudoers.d/kuber`: `NOPASSWD: /usr/bin/kubeadm, /usr/bin/kubectl`.
- k3s server'da `~kuber/.kube/config` = `/etc/rancher/k3s/k3s.yaml` kopyası (kaynak otomatik seçilir).
- k3s node'larında ayrı `kubectl` paketi olmayabilir — script doğrulamayı `k3s kubectl` ile yapar;
  `shell` adımı da `k` alias'ını `k3s kubectl` tabanına bağlar (docs/07).
- Agent'larda kullanıcı açılır, kubeconfig adımı atlanır.

## Kullanım
```bash
cd scripts
./k3s-lab-install.sh kuber <server_ip> <agent_ip...>   # server sonrası
# sır: server/agent -> test -> kuber -> shell -> summary (docs/10)
```
