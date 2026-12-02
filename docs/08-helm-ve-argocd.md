# 08 — Helm + ArgoCD (kurulum sonrası)

> Tam kaynak: **`k8s-lab-vanilla/docs/08-helm-ve-argocd.md`** (tek kaynak).
> Buraya yalnız k3s'e özel farkı yazıyoruz.

## k3s farkı: Helm CLI kurulumu GEREKMEZ

k3s, helm'i **gömülü** taşır (embedded helm driver). Sunucu node'unda:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml    # sudo gerekir
helm version --short                            # calisir; ayrica helm-install-job'lar
                                                # /etc/config-addons.d YAML'lari chart olarak kurar
```

`helm version` gömülü sürümü gösterir ama `helm install`/`repo` işlemleri için
normal helm binary'si yine de rahatlıksa vanilla 08'in 1. adımı orada da
aynen geçerlidir.

## Gerisi aynı

ArgoCD CLI (istemci binary) + ArgoCD sunucusunun **resmi Helm chart'ı**
(`argo/argo-cd`, binary değil!) kurulumu, NodePort açma, admin şifresi ve geri
alma için: `k8s-lab-vanilla/docs/08-helm-ve-argocd.md` — 2, 3 ve 4. adımlar.
