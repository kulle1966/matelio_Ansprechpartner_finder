# 💰 Kostenoptimierung für vLLM auf Azure AKS

## 📊 GPU VM Kostenübersicht (West Europe)

### V100-Serie (ältere Generation)
| VM Size | GPU | vRAM | vCPUs | RAM | ~€/Stunde | ~€/Monat* |
|---------|-----|------|-------|-----|-----------|-----------|
| Standard_NC6s_v3 | 1x V100 | 16GB | 6 | 112GB | €1.39 | €1,001 |
| Standard_NC12s_v3 | 2x V100 | 32GB | 12 | 224GB | €2.78 | €2,002 |
| Standard_NC24s_v3 | 4x V100 | 64GB | 24 | 448GB | €5.56 | €4,003 |

### A100-Serie (neuere Generation)
| VM Size | GPU | vRAM | vCPUs | RAM | ~€/Stunde | ~€/Monat* |
|---------|-----|------|-------|-----|-----------|-----------|
| Standard_NC24ads_A100_v4 | 1x A100 | 80GB | 24 | 220GB | €3.47 | €2,498 |
| Standard_NC48ads_A100_v4 | 2x A100 | 160GB | 48 | 440GB | €6.93 | €4,989 |
| Standard_NC96ads_A100_v4 | 4x A100 | 320GB | 96 | 880GB | €13.87 | €9,986 |

### H100-Serie (neueste Generation)
| VM Size | GPU | vRAM | vCPUs | RAM | ~€/Stunde | ~€/Monat* |
|---------|-----|------|-------|-----|-----------|-----------|
| Standard_NC40ads_H100_v5 | 1x H100 | 80GB | 40 | 320GB | €5.56 | €4,003 |
| Standard_NC80adis_H100_v5 | 2x H100 | 160GB | 80 | 640GB | €11.11 | €8,000 |

### A10-Serie (günstigste Option)
| VM Size | GPU | vRAM | vCPUs | RAM | ~€/Stunde | ~€/Monat* |
|---------|-----|------|-------|-----|-----------|-----------|
| Standard_NV6ads_A10_v5 | 1/6 A10 | 24GB | 6 | 55GB | €0.42 | €302 |
| Standard_NV12ads_A10_v5 | 1/3 A10 | 24GB | 12 | 110GB | €0.83 | €598 |
| Standard_NV18ads_A10_v5 | 1/2 A10 | 24GB | 18 | 165GB | €1.25 | €900 |

*_730 Stunden/Monat angenommen (24/7 Betrieb)_

---

## 💡 Kostenoptimierungs-Strategien

### 1. Spot-Instanzen (bis zu 90% Ersparnis)

**Vorteile**:
- Bis zu 90% günstiger als reguläre VMs
- Ideal für nicht-kritische Workloads
- Automatisches Failover möglich

**Nachteile**:
- Können jederzeit beendet werden
- Verfügbarkeit nicht garantiert

**Implementierung**:
```powershell
# Spot GPU Nodepool erstellen
az aks nodepool add \
  --resource-group rg-vllm-aks \
  --cluster-name aks-vllm-cluster \
  --name spotgpupool \
  --node-vm-size Standard_NC6s_v3 \
  --priority Spot \
  --eviction-policy Delete \
  --spot-max-price -1 \
  --enable-cluster-autoscaler \
  --min-count 0 \
  --max-count 3 \
  --node-taints sku=gpu:NoSchedule
```

**Helm Values mit Spot**:
```yaml
nodeSelector:
  accelerator: nvidia
  kubernetes.azure.com/scalesetpriority: spot

tolerations:
- key: sku
  operator: Equal
  value: gpu
  effect: NoSchedule
- key: kubernetes.azure.com/scalesetpriority
  operator: Equal
  value: spot
  effect: NoSchedule
```

---

### 2. Cluster Autoscaler (Scale to Zero)

**Kostenersparnis**: 100% bei Nichtnutzung

```powershell
# GPU Nodepool mit Autoscaler
az aks nodepool update \
  --resource-group rg-vllm-aks \
  --cluster-name aks-vllm-cluster \
  --name gpupool \
  --enable-cluster-autoscaler \
  --min-count 0 \
  --max-count 3
```

**Vorteile**:
- Automatisches Scale-Down bei Inaktivität
- Min-Count auf 0 → keine Kosten ohne Last
- Scale-Up bei Bedarf (~3-5 Minuten)

**Monitoring Script**:
```powershell
# GPU-Node-Status überwachen
kubectl get nodes --selector=accelerator=nvidia -w
```

---

### 3. Reserved Instances (1-3 Jahre)

**Ersparnis**:
- 1 Jahr: ~30% Rabatt
- 3 Jahre: ~72% Rabatt

**Beispiel NC6s_v3**:
- Pay-as-you-go: €1,001/Monat
- 1-Jahres-Reservierung: ~€700/Monat
- 3-Jahres-Reservierung: ~€280/Monat

**Kaufen**:
1. Azure Portal → Reservations
2. Compute → Virtual Machine
3. Region, VM Size, Laufzeit wählen

**Wichtig**: Nur bei konstanter Nutzung sinnvoll!

---

### 4. Azure Savings Plan

**Flexible Alternative zu Reserved Instances**:
- Commitment auf Compute-Ausgaben (€/Stunde)
- Gilt über alle VM-Größen und Regions hinweg
- 1-3 Jahre Laufzeit
- Bis zu 65% Ersparnis

**Empfehlung**: Kombiniere mit Spot-Instanzen

---

### 5. Richtige VM-Größe wählen

#### Für 8B-Modelle (Llama 3.1 8B, Mistral 7B)
**Empfohlen**: Standard_NV6ads_A10_v5
- Kosten: ~€302/Monat
- vRAM: 24GB (ausreichend für FP16)
- Performance: Gut für Inference

**Alternative**: Standard_NC6s_v3
- Kosten: ~€1,001/Monat
- vRAM: 16GB (eng bei FP16)
- Performance: Schneller als A10

#### Für 70B-Modelle (Llama 3.1 70B)
**Empfohlen**: 2x Standard_NC24ads_A100_v4
- Kosten: ~€5,000/Monat
- vRAM: 160GB (mit Tensor Parallelism)
- Performance: Hervorragend

---

### 6. Quantisierung nutzen

**INT8 Quantisierung**:
- 50% weniger VRAM benötigt
- Kleinere GPU möglich
- Minimaler Qualitätsverlust

```yaml
# vLLM mit INT8
args:
- --quantization
- awq  # oder gptq, squeezellm
- --dtype
- int8
```

**Beispiel**:
- Llama 8B FP16: ~16GB VRAM → NC6s_v3 (€1,001/Monat)
- Llama 8B INT8: ~8GB VRAM → NV6ads_A10_v5 (€302/Monat)

**Ersparnis**: ~€700/Monat (70%)

---

### 7. Shared GPU für Development

**Azure Container Instances (ACI) mit GPU**:
- Nur für Tests/Development
- Pay-per-second Abrechnung
- Keine fixen Kosten

```bash
az container create \
  --resource-group rg-vllm \
  --name vllm-test \
  --image vllm/vllm-openai:latest \
  --gpu-count 1 \
  --cpu 4 \
  --memory 16
```

**Kosten**: ~€0.80/Stunde (nur bei Nutzung)

---

### 8. Multi-Tenancy (Mehrere Modelle pro GPU)

**vLLM unterstützt keine echte Multi-Tenancy**, aber:

#### Option A: Mehrere kleinere Modelle
```yaml
# 2x 8B-Modelle auf einer A100
resources:
  requests:
    nvidia.com/gpu: 1  # Geteilt über MPS
```

#### Option B: LoRA Adapter
- Ein Basis-Modell
- Mehrere LoRA-Adapter (minimal zusätzlicher VRAM)
- Dynamisches Switching

---

### 9. Batch Processing statt 24/7

**Strategie**:
- Cluster nur zu bestimmten Zeiten laufen lassen
- Batch-Verarbeitung statt Echtzeit
- CronJob für Scale-Up/Down

```yaml
# Scale-Down Job (täglich 18:00 Uhr)
apiVersion: batch/v1
kind: CronJob
metadata:
  name: scale-down-vllm
spec:
  schedule: "0 18 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: scaler
            image: bitnami/kubectl:latest
            command:
            - kubectl
            - scale
            - deployment/vllm-deployment
            - --replicas=0
            - -n
            - vllm
```

**Ersparnis**: ~66% bei 8-Stunden-Betrieb

---

### 10. Development vs Production

#### Development
- **VM**: Standard_NV6ads_A10_v5 (€302/Monat)
- **Modell**: Phi-3-mini (3.8B) oder Mistral 7B
- **Min Nodes**: 0 (Scale to Zero)
- **Spot**: Ja

**Geschätzte Kosten**: €50-150/Monat

#### Production
- **VM**: Standard_NC24ads_A100_v4 + Reserved Instance
- **Modell**: Llama 3.1 8B oder 70B
- **Min Nodes**: 2 (High Availability)
- **Spot**: Nein

**Geschätzte Kosten**: €3,500-7,000/Monat

---

## 📊 Kostenvergleich-Szenarien

### Szenario 1: Development/Testing (8 Std/Tag)
```
VM: Standard_NV6ads_A10_v5 (Spot)
Kosten: €0.04/Stunde * 8 Std * 22 Tage = ~€7/Monat
```

### Szenario 2: Produktiv (24/7, kleine Last)
```
VM: Standard_NC6s_v3 (Reserved 3 Jahre)
Kosten: ~€280/Monat
+ Cluster Kosten (System Nodes): ~€100/Monat
= €380/Monat total
```

### Szenario 3: High-Performance (24/7)
```
VM: 2x Standard_NC24ads_A100_v4 (Reserved 1 Jahr)
Kosten: €2,500 * 2 * 0.7 = ~€3,500/Monat
+ Cluster: ~€200/Monat
= €3,700/Monat total
```

### Szenario 4: Hybrid (Spot + Reserved)
```
Base Load: 1x NC6s_v3 (Reserved) = €280/Monat
Peak Load: 2x NC6s_v3 (Spot @ 90% off) = €20/Monat
= €300/Monat total
```

---

## 🎯 Empfehlungen nach Use Case

### Chatbot (mittlere Last)
- **VM**: Standard_NV6ads_A10_v5 oder NC6s_v3
- **Strategie**: Reserved Instance + Autoscaler (Min: 1, Max: 3)
- **Modell**: Llama 3.1 8B (INT8)
- **Kosten**: €300-500/Monat

### API Inference (hohe Last)
- **VM**: Standard_NC24ads_A100_v4
- **Strategie**: Reserved Instance + HPA
- **Modell**: Llama 3.1 8B (FP16)
- **Kosten**: €2,000-3,000/Monat

### Batch Processing (periodisch)
- **VM**: Standard_NC6s_v3 (Spot)
- **Strategie**: Scale to Zero + CronJob
- **Modell**: Beliebig
- **Kosten**: €50-200/Monat

### Development/Testing
- **VM**: Standard_NV6ads_A10_v5 (Spot)
- **Strategie**: Manuelles Scale Up/Down
- **Modell**: Phi-3-mini oder Mistral 7B
- **Kosten**: €10-50/Monat

---

## 📈 Monitoring & Alerts

### Cost Management Alert erstellen
```powershell
az consumption budget create \
  --resource-group rg-vllm-aks \
  --budget-name vllm-monthly-budget \
  --amount 1000 \
  --time-grain Monthly \
  --start-date $(Get-Date -Format "yyyy-MM-01") \
  --end-date "2025-12-31"
```

### Azure Cost Analysis nutzen
- Azure Portal → Cost Management + Billing
- Cost Analysis → Group by: Resource
- Filter: GPU VMs

---

## 💡 Bonus-Tipps

1. **GPU sharing (MPS)**: Nvidia Multi-Process Service für mehrere Pods pro GPU
2. **Preemptible Nodes**: Spot-Instanzen mit automatischem Retry
3. **Shutdown Schedule**: VMs nachts/Wochenende ausschalten
4. **Azure Hybrid Benefit**: Falls Windows Server Lizenzen vorhanden
5. **Regionsvergleich**: GPU-VMs in anderen Regionen evtl. günstiger

---

## 🔗 Nützliche Tools

- [Azure Pricing Calculator](https://azure.microsoft.com/en-us/pricing/calculator/)
- [AKS Cost Analysis](https://azure.microsoft.com/en-us/pricing/details/kubernetes-service/)
- [Spot Instance Pricing](https://azure.microsoft.com/en-us/pricing/spot/)
