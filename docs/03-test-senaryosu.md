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

> **Ders (bu turda yasandi):** MetalLB'de once controller manifestini
> (`metallb-native.yaml`) uygula, `metallb-controller` deploy'unun
> `availableReplicas=1` oldugunu BEKLE, ancak o zaman `IPAddressPool`/`L2Advertisement`
> uygula. Aciklandiginda webhook "no endpoints available" hatasi verir ve pool sessizce duser.
