# 02 — MetalLB (LoadBalancer)

k3s'te `LoadBalancer` tipi servisler MetalLB ile çözülür (EKS'teki ELB'nin
yerel karşılığı).

```bash
kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.16.2/config/manifests/metallb-native.yaml
kubectl apply -f scripts/metallb.yaml      # pool: 192.168.10.80-84 (L2)
kubectl -n metallb-system get pods
```

- Pool aralığı DHCP (.100-.199) ve statik lease'lerin (.25, .70-.76) dışıdır.
- L2 mod: /24 iç ağ için yeterli.
- Not: k3s'in gömülü traefik ingress'i MetalLB ile bağımsızdır; LoadBalancer
  servisleri doğrudan MetalLB tarafından yanıtlanır.

Doğrulama:

```bash
kubectl get svc -A | grep LoadBalancer
kubectl get svc nginx-lb -n nginx-lb -o wide
```
