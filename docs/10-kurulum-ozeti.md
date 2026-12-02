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
Çıktı hem ekrana basılır hem `OZET_DIR/<CLUSTER_NAME>-<zaman>.md` dosyasına kaydedilir.
Rapor **Markdown formatındadır** — chat/ticket/wiki'ye olduğu gibi yapıştırılabilir.

## Sabit format (script'in çıktısı budur — alanlar eksilmez)
```markdown
# Kurulum Özeti — <cluster-adi>

- **Tarih**: YYYY-MM-DD HH:MM:SS +03
- **Dağıtım**: k3s v1.37.2+k3s1 (k8s v1.37.x) · CNI: flannel + kube-proxy (k3s gömülü) · LB: MetalLB pool: x.x.x.x-y
- **Ağ**: pod=`10.42.0.0/16` · service=`10.43.0.0/16`
- **Test**: **TEST_PASS** — nginx 3→1→3 ölçek + dağılım kanıtı (log: `/root/.rsh-remote-k3s-test.sh.log`)
- **Not**: —

## Nodelar (N/N Ready)

| Node | IP | Rol | Durum | Sürüm |
|---|---|---|---|---|
| <node> | <ip> | server(cp)/(agent) | Ready | v1.37.x+k3s1 |

## Servisler

| Servis | Erişim | Tür | Not |
|---|---|---|---|
| kube-api | `https://<server>:6443` | — | kubectl (`k3s kubectl`) buraya bağlanır |
| <svc> | `http://<server>:<nodeport>` | NodePort | <ns>/<svc> |
| **Rancher UI** | `https://<server>:30443/` | NodePort | admin / `<bootstrap-pw>` (healthz=200, self-signed; hosts: <ip> <rancher-host>) |
| **ArgoCD UI** | `http://<server>:32080/` | NodePort | admin / admin1 (healthz=200; exec acik; values: `~kuber/helm/argocd/values.yaml`) |

## Kullanıcılar

- kuber / kuber — wheel + sudo NOPASSWD; kubeconfig `~kuber/.kube/config` (k3s.yaml kopyası) **OK**

<!-- OZET_BITI <cluster-adi> -->
```
Not: `kubectl` kökü k3s'te `k3s kubectl`'dur; `kuber` kurulumu kubeconfig'i
`/etc/rancher/k3s/k3s.yaml`'dan tamamlar ve `k3s kubectl` fallback'i ile doğrular.
Servis tablosu **gerçeği yansıtır**: nginx testi `TEST_PASS → TEMIZLIK_OK` ile bittiyse
`nginx-lab` artık yoktur (test kalıntısı turnkey teslimde silinir) — dağılım kanıtı test
logundadır. Son satırdaki `OZET_BITI` işareti HTML yorumudur: render'da görünmez, driver
bütünlük kontrolü için kullanır.

## Kurallar
1. **Sıra:** `... test → kuber → shell → rancher (varsa) → argocd (varsa) → summary`. Özet en son koşar ki Rancher/ArgoCD/parola alanları dolsun; Rancher/ArgoCD sonra kurulursa **özet yeniden üretilir**.
2. **Gizlilik:** Özet gerçek IP + parola içerir → **repoya commit'lenmez** (docs/README'ye de yapıştırılmaz); driver'daki `OZET_DIR` dışarıdan paylaşılır. Repoda yalnız bu **format şablonu** durur.
3. `summary.sh` kontrol node'da kendi okuduğu gerçek değerleri basar; elle yazılmaz, elle düzeltilmez.
4. Test logunda `TEST_PASS` yoksa özet `Dikkat:` satırıyla uyarır — özetin kendisi sessiz yalan söylemez.
