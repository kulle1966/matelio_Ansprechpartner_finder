# Azure AKS + vLLM (8B-Modell) mit Serverless GPUs

## 🚀 Überblick
Vollständiges Setup für vLLM (OpenAI-kompatibel) auf Azure Kubernetes Service (AKS) mit GPU-Unterstützung.

### Komponenten
- **Azure AKS**: Managed Kubernetes Cluster
- **GPU Nodepool**: NVIDIA H100/A100 oder NVads A10 v5
- **vLLM**: High-Performance LLM Inference Server
- **8B-Modell**: z.B. Llama 3.1 8B, Mistral 8B, oder Phi-3

### Architektur
```
Azure AKS Cluster
├── GPU Nodepool (Standard_NC40ads_H100_v5)
│   ├── NVIDIA Device Plugin (automatisch)
│   └── vLLM Pod mit GPU-Zugriff
├── Load Balancer (öffentlich)
└── OpenAI-kompatible API (/v1/completions, /v1/chat/completions)
```

---

## 📋 Voraussetzungen

### Lokale Tools
```powershell
# Azure CLI
winget install Microsoft.AzureCLI

# kubectl
az aks install-cli

# Optional: Helm
choco install kubernetes-helm
```

### Azure Subscription
- Aktive Azure Subscription mit GPU-Quota
- Contributor-Rechte für Resource Group

### GPU-Quota prüfen
```bash
az vm list-usage --location westeurope --query "[?name.value=='standardNCADSA100v4Family']"
```

---

## 🛠️ Deployment-Schritte

### 1️⃣ **Setup-Scripts ausführen**
```powershell
# AKS-Cluster erstellen
.\scripts\01-create-aks-cluster.ps1

# GPU-Nodepool hinzufügen
.\scripts\02-add-gpu-nodepool.ps1

# vLLM deployen
.\scripts\03-deploy-vllm.ps1
```

### 2️⃣ **Manuelle Kubernetes Manifests**
```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/vllm-deployment.yaml
kubectl apply -f k8s/vllm-service.yaml
```

### 3️⃣ **Mit Helm (empfohlen)**
```bash
helm install vllm ./helm-chart/vllm \
  --namespace vllm \
  --create-namespace \
  --set model.name="meta-llama/Llama-3.1-8B-Instruct"
```

---

## 🧪 Testing

### OpenAI-kompatible API testen
```powershell
# Service IP abrufen
$VLLM_IP = kubectl get svc vllm-service -n vllm -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

# Chat Completion Request
$body = @{
    model = "meta-llama/Llama-3.1-8B-Instruct"
    messages = @(
        @{role="user"; content="Hallo, wie geht es dir?"}
    )
    max_tokens = 100
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://${VLLM_IP}:8000/v1/chat/completions" `
                  -Method POST `
                  -ContentType "application/json" `
                  -Body $body
```

---

## 💰 Kostenoptimierung

### GPU VM Größen (West Europe)
| VM Size | GPU | vCPUs | RAM | ~Kosten/Monat |
|---------|-----|-------|-----|---------------|
| Standard_NC6s_v3 | 1x V100 | 6 | 112 GB | ~€1,000 |
| Standard_NC24ads_A100_v4 | 1x A100 | 24 | 220 GB | ~€2,500 |
| Standard_NC40ads_H100_v5 | 1x H100 | 40 | 320 GB | ~€4,000 |
| Standard_NV6ads_A10_v5 | 1/6 A10 | 6 | 55 GB | ~€300 |

**Empfehlung für 8B-Modelle**: Standard_NV6ads_A10_v5 oder Standard_NC6s_v3

### Serverless/Spot-Instanzen
```bash
# Node Pool mit Spot-Instanzen
az aks nodepool add \
  --priority Spot \
  --eviction-policy Delete \
  --spot-max-price -1
```

---

## 📚 Weitere Dokumentation
- [scripts/README.md](scripts/README.md) - Detaillierte Script-Dokumentation
- [k8s/README.md](k8s/README.md) - Kubernetes Manifest Erklärungen
- [helm-chart/README.md](helm-chart/README.md) - Helm Chart Konfiguration
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) - Fehlerbehandlung

---

## 🔗 Ressourcen
- [vLLM Documentation](https://docs.vllm.ai/)
- [Azure AKS GPU Support](https://learn.microsoft.com/en-us/azure/aks/gpu-cluster)
- [NVIDIA Device Plugin](https://github.com/NVIDIA/k8s-device-plugin)
