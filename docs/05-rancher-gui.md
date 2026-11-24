# 05 — Rancher GUI

Rancher, k3s'i **birinci sınıf** destekler (resmî olarak önerilen dağıtım
arasındadır). Lab'da Rancher, lab cluster'larının **üçü için de aynı
metaküme** (k8sdig, 192.168.10.77) üzerinde çalışır:

- Kurulum adımları, çözülmiş tuzaklar ve mevcut login sorununun dürüst
  kaydı: **`k8s-lab-vanilla/docs/05-rancher-gui.md`** (tek kaynak)
- k3s cluster'ını Rancher'a alma: UI → `Cluster Management → Create →
  Existing` → k3s server'daki kubeconfig
  (`sudo cat /etc/rancher/k3s/k3s.yaml` → cluster IP'lerini kendi
  IP'nize düzeltip yapıştırın)
- k3s'i Rancher **içinde** yönetmenin özelliği: k3s node'ları, workload'lar,
  log ve terminal aynen görülür; `k3s kubectl` = Rancher UI'nün arkasındaki
  aynı API.

Kaldırma: metaküme tarafında Rancher uninstall (vanilla dok.05'te) +
bu cluster'ın UI'dan silinmesi yeterlidir; k3s cluster'ına dokunulmaz.
