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
