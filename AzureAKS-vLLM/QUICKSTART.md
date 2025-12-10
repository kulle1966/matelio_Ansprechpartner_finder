# 🚀 Schnellstart-Anleitung: vLLM auf Azure AKS

## Voraussetzungen
- Azure CLI installiert
- kubectl installiert
- Aktive Azure Subscription mit GPU-Quota

---

## Option 1: PowerShell Scripts (Empfohlen für Windows)

### Schritt 1: AKS Cluster erstellen
```powershell
cd C:\DEV\Ansprechpartner_finder\AzureAKS-vLLM\scripts
.\01-create-aks-cluster.ps1
```

**Dauer**: ~10 Minuten

### Schritt 2: GPU Nodepool hinzufügen
```powershell
.\02-add-gpu-nodepool.ps1
```

**Optional**: Spot-Instanzen für 90% Ersparnis
```powershell
.\02-add-gpu-nodepool.ps1 -UseSpotInstances
```

**Dauer**: ~5-7 Minuten

### Schritt 3: vLLM deployen
```powershell
.\03-deploy-vllm.ps1
```

**Mit HuggingFace Token** (für Llama-Modelle):
```powershell
# Token bei Prompt eingeben
.\03-deploy-vllm.ps1
```

**Dauer**: ~5-10 Minuten (Model Download)

### Schritt 4: API testen
```powershell
.\04-test-vllm.ps1
```

---

## Option 2: Kubernetes Manifeste

```bash
# Namespace erstellen
kubectl apply -f k8s/namespace.yaml

# HuggingFace Token (optional)
kubectl create secret generic huggingface-token \
  --from-literal=token=hf_XXXXXXXXXX \
  --namespace=vllm

# vLLM deployen
kubectl apply -f k8s/vllm-deployment.yaml
kubectl apply -f k8s/vllm-service.yaml

# Status prüfen
kubectl get pods -n vllm -w
```

---

## Option 3: Helm Chart (Am flexibelsten)

### Installation
```bash
# Standard-Installation
helm install vllm ./helm-chart/vllm \
  --namespace vllm \
  --create-namespace

# Mit Custom Values
helm install vllm ./helm-chart/vllm \
  --namespace vllm \
  --create-namespace \
  --set model.name="mistralai/Mistral-7B-Instruct-v0.3" \
  --set resources.requests.nvidia\.com/gpu=1 \
  --set service.type=LoadBalancer
```

### Upgrade
```bash
helm upgrade vllm ./helm-chart/vllm \
  --namespace vllm \
  --reuse-values \
  --set model.maxModelLen=16384
```

### Deinstallation
```bash
helm uninstall vllm --namespace vllm
```

---

## ⚡ Quick Commands

### Status prüfen
```powershell
# Pods
kubectl get pods -n vllm -l app=vllm

# Service IP
kubectl get svc vllm-service -n vllm

# Logs
kubectl logs -n vllm -l app=vllm -f
```

### API testen
```powershell
# Service IP ermitteln
$IP = kubectl get svc vllm-service -n vllm -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

# Test-Request
$body = @{
    model = "meta-llama/Llama-3.1-8B-Instruct"
    messages = @(@{role="user"; content="Hallo!"})
    max_tokens = 50
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://${IP}:8000/v1/chat/completions" `
                  -Method POST `
                  -ContentType "application/json" `
                  -Body $body
```

### Troubleshooting
```powershell
# Pod Details
kubectl describe pod -n vllm -l app=vllm

# Events
kubectl get events -n vllm --sort-by='.lastTimestamp'

# GPU-Nodes
kubectl get nodes --selector=accelerator=nvidia
```

---

## 💰 Kostenübersicht

| VM Size | GPU | vRAM | ~Kosten/Monat | Empfohlen für |
|---------|-----|------|---------------|---------------|
| Standard_NV6ads_A10_v5 | A10 | 24GB | €300 | 8B-Modelle (günstig) |
| Standard_NC6s_v3 | V100 | 16GB | €1,000 | 8B-Modelle |
| Standard_NC24ads_A100_v4 | A100 | 80GB | €2,500 | 70B-Modelle |
| Standard_NC40ads_H100_v5 | H100 | 80GB | €4,000 | High-Performance |

**Tipp**: Spot-Instanzen für bis zu 90% Ersparnis nutzen!

---

## 🎯 Empfohlene Konfigurationen

### Kleine 8B-Modelle (Llama 3.1 8B, Mistral 7B)
```yaml
resources:
  requests:
    nvidia.com/gpu: 1
    memory: "16Gi"

model:
  maxModelLen: 8192
  gpuMemoryUtilization: 0.9
```

**VM**: Standard_NV6ads_A10_v5

### Große 70B-Modelle (Llama 3.1 70B)
```yaml
resources:
  requests:
    nvidia.com/gpu: 4  # Tensor Parallelism

model:
  tensorParallelSize: 4
  maxModelLen: 4096
```

**VM**: 4x Standard_NC24ads_A100_v4

---

## 📊 Monitoring (Optional)

```powershell
.\scripts\05-setup-monitoring.ps1
```

**Zugriff**:
- Grafana: http://localhost:3000 (admin/admin)
- Prometheus: Port-Forward auf 9090

---

## 🧹 Cleanup

### Einzelne Ressourcen
```bash
# vLLM löschen
kubectl delete namespace vllm

# GPU Nodepool entfernen
az aks nodepool delete --resource-group rg-vllm-aks \
                       --cluster-name aks-vllm-cluster \
                       --name gpupool
```

### Komplettes Cluster löschen
```bash
az group delete --name rg-vllm-aks --yes --no-wait
```

---

## 📚 Weitere Dokumentation

- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) - Problemlösungen
- [API_EXAMPLES.md](API_EXAMPLES.md) - API-Nutzungsbeispiele
- [COST_OPTIMIZATION.md](COST_OPTIMIZATION.md) - Kostenoptimierung

---

## 🔗 Nützliche Links

- [vLLM Docs](https://docs.vllm.ai/)
- [Azure AKS GPU Support](https://learn.microsoft.com/en-us/azure/aks/gpu-cluster)
- [Helm Charts](https://helm.sh/)
- [Kubernetes Docs](https://kubernetes.io/docs/)
