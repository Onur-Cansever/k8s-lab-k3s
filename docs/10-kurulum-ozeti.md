# 10 — Kurulum Özeti (standart son adım)

Her kurulumdan **sonra `summary` adımı mutlaka koşar** ve standart mini özeti üretir.
Amaç: dokümanı takip eden biri aynı sırayla kurup aynı formatta kanıt/erişim özeti üretebilsin
(tekrarlanabilirlik + devir teslim). Aynı format `k8s-lab-vanilla` repolarında da geçerlidir
(docs/10) — iki repo şablonu birlikte korunur.

## Kullanım (driver)
```bash
CLUSTER_NAME=vlan116-k3s ./k3s-lab-install.sh summary 192.168.10.73   # server ip
# env: NOTE="..." (opsiyonel serbest not), OZET_DIR (default ~/k8s-labs/ozetleri), RANCHER_HOST
```
Çıktı hem ekrana basılır hem `OZET_DIR/<CLUSTER_NAME>-<zaman>.txt` dosyasına kaydedilir.

## Sabit format (script'in çıktısı budur — alanlar eksilmez)
```
========================================
KURULUM OZETI — <cluster-adi>
========================================
Tarih        : YYYY-MM-DD HH:MM:SS +03
Dagitim      : k3s v1.37.2+k3s1 | CNI: flannel + kube-proxy (k3s gomulu) | LB: MetalLB pool: x.x.x.x-y | NodePort
Node'lar (N/N Ready):
  <node>  <ip>  <server(cp)|(agent)>  Ready  v1.37.x+k3s1
Ag           : pod=10.42.0.0/16 service=10.43.0.0/16
Servisler    :
  kube-api    https://<server>:6443
  <svc>       http://<server>:<nodeport>  (NodePort <ns>/<svc>)
  Rancher UI  https://<server>:30443/   login: admin  parola: <bootstrap-pw>   (self-signed; healthz=200; hosts: <ip> <rancher-host>)
Kullanicilar : kuber/kuber  wheel + sudo NOPASSWD (kubeadm,kubectl)  kubeconfig: ~kuber/.kube/config [OK]
Test         : TEST_PASS (nginx 3->1->3 dagilim kaniti; log: /root/.rsh-remote-k3s-test.sh.log)
Not          : —
========================================
```
Not: `kubectl` kökü k3s'te `k3s kubectl`'dur; `kuber` kurulumu kubeconfig'i
`/etc/rancher/k3s/k3s.yaml`'dan tamamlar ve `k3s kubectl` fallback'i ile doğrular.

## Kurallar
1. **Sıra:** `... test → kuber → shell → rancher (varsa) → summary`. Özet en son koşar ki Rancher/parola alanları dolsun; Rancher sonra kurulursa **özet yeniden üretilir**.
2. **Gizlilik:** Özet gerçek IP + parola içerir → **repoya commit'lenmez** (docs/README'ye de yapıştırılmaz); driver'daki `OZET_DIR` dışarıdan paylaşılır. Repoda yalnız bu **format şablonu** durur.
3. `summary.sh` kontrol node'da kendi okuduğu gerçek değerleri basar; elle yazılmaz, elle düzeltilmez.
4. Test logunda `TEST_PASS` yoksa özet `Dikkat:` satırıyla uyarır — özetin kendisi sessiz yalan söylemez.
