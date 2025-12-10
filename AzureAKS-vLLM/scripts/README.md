# Azure AKS Scripts - Übersicht

Vollständige PowerShell-Scripts für das Setup von vLLM auf Azure Kubernetes Service mit GPU-Support.

## 📋 Script-Reihenfolge

### 1️⃣ `01-create-aks-cluster.ps1`
**Zweck**: Erstellt den Basis-AKS-Cluster mit System-Nodepool

**Was wird erstellt**:
- Azure Resource Group
- AKS Cluster (Kubernetes 1.28+)
- System Nodepool (2x Standard_DS2_v2)
- Azure CNI Networking
- Cluster Autoscaler
- Monitoring Add-on

**Dauer**: ~10 Minuten

**Parameter**:
```powershell
-ResourceGroup     # Name der Resource Group (default: rg-vllm-aks)
-ClusterName       # Name des AKS Clusters (default: aks-vllm-cluster)
-Location          # Azure Region (default: westeurope)
-KubernetesVersion # K8s Version (default: 1.28.3)
```

**Verwendung**:
```powershell
.\01-create-aks-cluster.ps1 -Location "northeurope"
```

---

### 2️⃣ `02-add-gpu-nodepool.ps1`
**Zweck**: Fügt GPU-Nodepool zum Cluster hinzu

**Was wird erstellt**:
- GPU Nodepool mit gewählter VM-Größe
- NVIDIA Device Plugin (automatisch)
- Cluster Autoscaler für GPU-Nodes
- Node Taints für GPU-Workloads

**Dauer**: ~5-7 Minuten

**Parameter**:
```powershell
-ResourceGroup   # Resource Group Name
-ClusterName     # AKS Cluster Name
-NodepoolName    # GPU Nodepool Name (default: gpupool)
-VmSize          # GPU VM Size (default: Standard_NC6s_v3)
-NodeCount       # Anzahl Nodes (default: 1)
-MinCount        # Min Nodes für Autoscaler (default: 0)
-MaxCount        # Max Nodes für Autoscaler (default: 3)
-UseSpotInstances # Spot-Instanzen aktivieren (bis zu 90% günstiger)
```

**VM Size Optionen**:
- `Standard_NV6ads_A10_v5` - 1/6 A10 (24GB) - €302/Monat
- `Standard_NC6s_v3` - 1x V100 (16GB) - €1,001/Monat
- `Standard_NC24ads_A100_v4` - 1x A100 (80GB) - €2,498/Monat
- `Standard_NC40ads_H100_v5` - 1x H100 (80GB) - €4,003/Monat

**Verwendung**:
```powershell
# Standard (V100)
.\02-add-gpu-nodepool.ps1

# Mit Spot-Instanzen (90% günstiger)
.\02-add-gpu-nodepool.ps1 -UseSpotInstances

# A100 GPU
.\02-add-gpu-nodepool.ps1 -VmSize "Standard_NC24ads_A100_v4"

# Günstiger A10
.\02-add-gpu-nodepool.ps1 -VmSize "Standard_NV6ads_A10_v5"
```

---

### 3️⃣ `03-deploy-vllm.ps1`
**Zweck**: Deployed vLLM Inference Server auf dem Cluster

**Was wird erstellt**:
- Namespace "vllm"
- HuggingFace Token Secret (optional)
- vLLM Deployment mit GPU-Ressourcen
- LoadBalancer Service (externe IP)
- Health Checks & Probes

**Dauer**: ~5-10 Minuten (Model Download)

**Parameter**:
```powershell
-Namespace     # Kubernetes Namespace (default: vllm)
-ModelName     # HuggingFace Model (default: meta-llama/Llama-3.1-8B-Instruct)
-GpuCount      # Anzahl GPUs pro Pod (default: 1)
-ServiceType   # LoadBalancer oder ClusterIP (default: LoadBalancer)
```

**Beliebte Modelle**:
- `meta-llama/Llama-3.1-8B-Instruct` (benötigt HF-Token)
- `mistralai/Mistral-7B-Instruct-v0.3`
- `microsoft/Phi-3-mini-128k-instruct`
- `google/gemma-7b-it`

**Verwendung**:
```powershell
# Mit Llama (HF-Token wird bei Prompt abgefragt)
.\03-deploy-vllm.ps1

# Mit öffentlichem Modell (kein Token nötig)
.\03-deploy-vllm.ps1 -ModelName "microsoft/Phi-3-mini-128k-instruct"

# Multi-GPU (Tensor Parallelism)
.\03-deploy-vllm.ps1 -GpuCount 2 -ModelName "meta-llama/Llama-3.1-70B-Instruct"
```

**Wichtig**: Für Llama-Modelle:
1. HuggingFace Token erstellen: https://huggingface.co/settings/tokens
2. Zugriff beantragen: https://huggingface.co/meta-llama

---

### 4️⃣ `04-test-vllm.ps1`
**Zweck**: Testet die vLLM API mit verschiedenen Anfragen

**Was wird getestet**:
- Health Check
- Models Endpoint
- Text Completion
- Chat Completion
- Performance (5 Testanfragen)

**Dauer**: ~2-3 Minuten

**Parameter**:
```powershell
-ServiceIP   # Externe IP (automatisch ermittelt wenn leer)
-Port        # Service Port (default: 8000)
-Namespace   # vLLM Namespace (default: vllm)
```

**Verwendung**:
```powershell
# Automatische IP-Ermittlung
.\04-test-vllm.ps1

# Manuelle IP
.\04-test-vllm.ps1 -ServiceIP "20.50.100.200"
```

---

### 5️⃣ `05-setup-monitoring.ps1`
**Zweck**: Installiert Prometheus, Grafana und GPU-Monitoring

**Was wird installiert**:
- Prometheus Stack (Helm)
- Grafana Dashboard
- NVIDIA DCGM Exporter (GPU Metriken)
- ServiceMonitor für vLLM
- Azure Monitor Integration

**Dauer**: ~5 Minuten

**Parameter**:
```powershell
-ResourceGroup  # Resource Group Name
-ClusterName    # AKS Cluster Name
-Namespace      # vLLM Namespace (default: vllm)
```

**Verwendung**:
```powershell
.\05-setup-monitoring.ps1
```

**Zugriff auf Grafana**:
- URL: http://localhost:3000
- User: admin
- Pass: admin

---

## 🎯 Komplettes Setup (All-in-One)

```powershell
# 1. Cluster erstellen
.\01-create-aks-cluster.ps1

# 2. GPU Nodepool hinzufügen (mit Spot-Instanzen)
.\02-add-gpu-nodepool.ps1 -VmSize "Standard_NV6ads_A10_v5" -UseSpotInstances

# 3. vLLM deployen
.\03-deploy-vllm.ps1 -ModelName "microsoft/Phi-3-mini-128k-instruct"

# 4. API testen
.\04-test-vllm.ps1

# 5. Monitoring (optional)
.\05-setup-monitoring.ps1
```

**Gesamtdauer**: ~25-30 Minuten

---

## 🧹 Cleanup Scripts

### Einzelne Komponenten löschen
```powershell
# vLLM Deployment löschen
kubectl delete namespace vllm

# GPU Nodepool entfernen
az aks nodepool delete `
  --resource-group rg-vllm-aks `
  --cluster-name aks-vllm-cluster `
  --name gpupool
```

### Komplettes Cluster löschen
```powershell
# Resource Group löschen (alles wird entfernt)
az group delete --name rg-vllm-aks --yes --no-wait
```

---

## 📊 Kostenüberwachung

```powershell
# Aktuelle Kosten anzeigen
az consumption usage list `
  --start-date $(Get-Date).AddDays(-7).ToString("yyyy-MM-dd") `
  --end-date $(Get-Date).ToString("yyyy-MM-dd") `
  --query "[?contains(instanceName, 'gpu')].{Name:instanceName, Cost:pretaxCost}" `
  --output table
```

---

## 🔧 Troubleshooting

### Script schlägt fehl
```powershell
# Azure CLI Version prüfen
az --version  # Minimum: 2.50.0

# kubectl Version prüfen
kubectl version --client

# Azure Login-Status
az account show
```

### GPU Quota Problem
```powershell
# Quota prüfen
az vm list-usage --location westeurope `
  --query "[?contains(name.value,'NC')]" `
  --output table

# Quota-Erhöhung beantragen
# Azure Portal → Support → New Support Request
```

### Pod startet nicht
```powershell
# Pod-Status prüfen
kubectl get pods -n vllm -o wide

# Logs anzeigen
kubectl logs -n vllm -l app=vllm --tail=50

# Events prüfen
kubectl get events -n vllm --sort-by='.lastTimestamp'
```

---

## 📚 Weitere Dokumentation

- [../QUICKSTART.md](../QUICKSTART.md) - Schnellstart-Anleitung
- [../TROUBLESHOOTING.md](../TROUBLESHOOTING.md) - Problemlösungen
- [../COST_OPTIMIZATION.md](../COST_OPTIMIZATION.md) - Kostenoptimierung
- [../API_EXAMPLES.md](../API_EXAMPLES.md) - API-Nutzungsbeispiele

---

## 🔗 Nützliche Befehle

```powershell
# Cluster-Credentials aktualisieren
az aks get-credentials `
  --resource-group rg-vllm-aks `
  --cluster-name aks-vllm-cluster `
  --overwrite-existing

# Alle GPU-Nodes anzeigen
kubectl get nodes --selector=accelerator=nvidia -o wide

# vLLM-Status überwachen
kubectl get pods -n vllm -w

# Service-IP ermitteln
kubectl get svc vllm-service -n vllm -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

# GPU-Auslastung im Pod prüfen
kubectl exec -n vllm -it $(kubectl get pod -n vllm -l app=vllm -o name | head -1) -- nvidia-smi
```
