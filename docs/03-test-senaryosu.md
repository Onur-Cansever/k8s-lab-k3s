# 03 — Test Senaryosu: nginx + Scale

`k8s-lab-vanilla` ile birebir aynı senaryo (aynı `scripts/nginx-deploy.yaml`):

1. nginx Deployment **3 replika** (agent'lara dağılır).
2. LoadBalancer servisi üzerinden 50 istek → **3 farklı pod** (X-Pod header'ı)
   yanıtlamalı.
3. **Scale down 1** → 50 istek, hepsi 200, tek pod.
4. **Scale up 3** → tekrar 3 farklı pod.

```bash
kubectl apply -f scripts/nginx-deploy.yaml
kubectl rollout status deploy/nginx -n nginx-lab
bash scripts/test-nginx.sh     # orion'dan
```

Kabul kriteri: her durumda %100 HTTP 200; scale-up durumlarında 3 farklı pod IP'si.

> k3s'te pod'lar kontrol düğümüne taint nedeniyle girmez; 3 agent'ın hepsinde
> nginx pod'u görmeniz beklenir (spread varsayılanı).

## Olcum Kaniti (24.11.2026, bu laboratuvarda calistirildi)

| Adim | Sonuc |
|---|---|
| Server (.73) + 3 agent (.74-.76) | 4 node `Ready`, `v1.37.2+k3s1` |
| MetalLB pool (192.168.10.80-84) | `lab-pool` + `lab-l2` atandi, LB IP **192.168.10.81** |
| nginx 3 replica | pod'lar worker1/worker2/worker3'te Running |
| 12 istek LB'den | **7 / 2 / 3** pod'lara dagildi (X-Pod-Name header kaniti) |
| scale 3→1 | kalan 1 pod'a 5/5 `HTTP 200` |
| scale 1→3 | 3 pod'a 10 istek: **2 / 4 / 4** dagilim |

**Kanit yontemi:** her pod yanitina `X-Pod-Name` header'i eklenir
(nginx `add_header`, ek modul gerekmez). `curl -sI http://<LB>/ | grep -i x-pod-name`
istegin hangi pod'a dustugunu gosterir.

## Offline Kanit (24.11.2026, ayni VM'lerde)

`MODE=offline OFD=/root/offline` ile teardown→base→server→agent→test;
imaj ve binary'nin HEPSI `/root/offline/k3s/` altindan geldi
(registry'ye baglanti olmadan `ctr images import` + tag):

| Adim | Sonuc |
|---|---|
| k3s server (.73) | binary OFD'den, sistem imajlari binary icinden — 10 sn'de Ready |
| 3 agent (.74-.76) | token ile join (server API ayakta beklenir), 4/4 `Ready` |
| MetalLB | `metallb-native.yaml` OFD'den (`KOFD/k3s/`), controller + speaker imajlari cache'ten, LB IP **192.168.10.81** |
| nginx 3 replica | imaj `k3s ctr images import` + `ctr images tag` (digest→`docker.io/library/nginx:1.25`) ile cache'ten |
| 12 istek LB'den | **5 / 5 / 2** pod'lara dagildi |
| scale 3→1 | 5/5 `HTTP 200` |
| scale 1→3 | **1 / 5 / 4** dagilim |
| Checklist | 4/4 ✓ → **TEST_PASS** |

> **Ders (bu turda yasandi):** `k3s ctr images import` server/agent
> calismaya basladiktan SONRA yapilir — containerd socket (`/run/k3s/containerd/
> containerd.sock`) k3s ile birlikte ayakta, once yapilirsa "connection
> refused" verir. Script'ler sirayi boyle kurar ([4/4]/[3/3] adimlari).

> **Ders (bu turda yasandi):** MetalLB'de once controller manifestini
> (`metallb-native.yaml`) uygula, `metallb-controller` deploy'unun
> `availableReplicas=1` oldugunu BEKLE, ancak o zaman `IPAddressPool`/`L2Advertisement`
> uygula. Aciklandiginda webhook "no endpoints available" hatasi verir ve pool sessizce duser.

## Offline notu
k3s binary + build-in imajlar `OFD/k3s/` altindan gelir (`k3s-lab-install.sh`
`MODE=offline` ile). Imaj setinin uretimi: online kurulum sonrasi
`ctr -n k3s.io images ls -q` → `ctr -n k3s.io images export` (bkz.
`k8s-labs/offline/README.md`). Test senaryosu online/offline aynidir.

## Temizlik — test kalıntısı bırakma (turnkey teslim)
**TEST_PASS** sonrası `remote-k3s-test.sh`, `nginx-lab` namespace'ini otomatik siler ve
`TEMIZLIK_OK` basar (dağılım/scale kanıtı `/root/.rsh-remote-k3s-test.sh.log` içinde kalır;
`test` sub-komutu bu log'un yolunu özet satırda basar).
- **Arızada** (`set -e` TEST_PASS'tan önce kopar) → namespace teshis için yerinde kalır.
- **Teşhis modu**: `KEEP_TEST=1 ./k3s-lab-install.sh test <ip>` → nginx-lab korunur.
- NodePort senaryosu: `SERVICE_TYPE=NodePort` (+`SKIP_METALLB=1`) → LB/MetalLB adımları
  atlanır, erişim `http://<server-ip>:30080` (vanilla repo ile ayni davranis).
