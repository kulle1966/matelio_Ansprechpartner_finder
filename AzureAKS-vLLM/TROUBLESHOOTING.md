# vLLM auf Azure AKS - Troubleshooting Guide

## 🔧 Häufige Probleme und Lösungen

### 1. **GPU Quota nicht verfügbar**

**Problem**: Fehler beim Erstellen des GPU Nodepools
```
The operation could not be completed due to insufficient quota.
```

**Lösung**:
```powershell
# 1. Aktuelle Quota prüfen
az vm list-usage --location westeurope --query "[?contains(name.value,'NC')]" -o table

# 2. Quota-Erhöhung beantragen
# Azure Portal → Support → New Support Request
# Issue Type: Service and subscription limits (quotas)
# Quota Type: Compute-VM (cores-vCPUs)
```

**Alternative**: Günstigere GPU-VM wählen (NV6ads_A10_v5 statt NC40ads_H100_v5)

---

### 2. **Pod bleibt in "Pending" Status**

**Problem**:
```powershell
kubectl get pods -n vllm
# NAME                               READY   STATUS    RESTARTS   AGE
# vllm-deployment-xxx                0/1     Pending   0          5m
```

**Diagnose**:
```powershell
kubectl describe pod -n vllm -l app=vllm
```

**Mögliche Ursachen**:

#### a) Keine GPU-Nodes verfügbar
```powershell
# GPU-Nodes prüfen
kubectl get nodes --selector=accelerator=nvidia

# Lösung: GPU Nodepool skalieren
az aks nodepool scale --resource-group rg-vllm-aks `
                      --cluster-name aks-vllm-cluster `
                      --name gpupool `
                      --node-count 1
```

#### b) Tolerations fehlen
```yaml
# In deployment.yaml prüfen:
tolerations:
- key: sku
  operator: Equal
  value: gpu
  effect: NoSchedule
```

#### c) Nicht genug Ressourcen
```powershell
# Node-Kapazität prüfen
kubectl describe node <gpu-node-name>

# GPU-Ressourcen anzeigen
kubectl get nodes -o json | ConvertFrom-Json | ForEach-Object {
    $_.items | Where-Object { $_. status.capacity."nvidia.com/gpu" }
}
```

---

### 3. **Model Download schlägt fehl**

**Problem**: Pod startet nicht, Logs zeigen HuggingFace-Fehler

**Diagnose**:
```powershell
kubectl logs -n vllm -l app=vllm --tail=50
```

**Fehler**: "Repository not found" oder "Access denied"

**Lösung für Llama-Modelle**:
```powershell
# 1. HuggingFace Token erstellen: https://huggingface.co/settings/tokens
# 2. Zugriff auf Llama beantragen: https://huggingface.co/meta-llama

# 3. Token als Secret erstellen
kubectl create secret generic huggingface-token `
    --from-literal=token=hf_XXXXXXXXXX `
    --namespace=vllm
```

**Alternative**: Öffentliches Modell verwenden
```yaml
# In deployment.yaml ändern:
args:
- --model
- "microsoft/Phi-3-mini-128k-instruct"  # Kein Token benötigt
```

---

### 4. **Out of Memory (OOM) Fehler**

**Problem**: Pod crasht mit OOM-Error

**Diagnose**:
```powershell
kubectl describe pod -n vllm -l app=vllm | Select-String "OOM"
```

**Lösungen**:

#### a) Kleineres Modell verwenden
```yaml
# Statt Llama-70B → Llama-8B
args:
- --model
- "meta-llama/Llama-3.1-8B-Instruct"
```

#### b) GPU Memory reduzieren
```yaml
args:
- --gpu-memory-utilization
- "0.8"  # von 0.9 auf 0.8 reduzieren
```

#### c) Context Length reduzieren
```yaml
args:
- --max-model-len
- "4096"  # von 8192 auf 4096 reduzieren
```

#### d) Größere GPU wählen
```powershell
# A100 (80GB) statt V100 (16GB)
az aks nodepool add --node-vm-size Standard_NC24ads_A100_v4
```

---

### 5. **Langsame Inferenz-Geschwindigkeit**

**Problem**: Responses dauern sehr lange

**Optimierungen**:

#### a) Batch Size erhöhen
```yaml
args:
- --max-num-seqs
- "512"  # von 256 auf 512
```

#### b) KV-Cache optimieren
```yaml
args:
- --kv-cache-dtype
- "fp8"  # oder "int8" für weniger Memory
```

#### c) Flash Attention aktivieren
```yaml
env:
- name: VLLM_ATTENTION_BACKEND
  value: "FLASH_ATTN"
```

#### d) Tensor Parallelism nutzen (multi-GPU)
```yaml
args:
- --tensor-parallel-size
- "2"  # für 2 GPUs

resources:
  requests:
    nvidia.com/gpu: 2  # entsprechend anpassen
```

---

### 6. **Service hat keine externe IP**

**Problem**:
```powershell
kubectl get svc -n vllm vllm-service
# EXTERNAL-IP zeigt "<pending>"
```

**Diagnose**:
```powershell
kubectl describe svc vllm-service -n vllm
```

**Lösungen**:

#### a) Warten (kann 2-5 Min dauern)
```powershell
kubectl get svc vllm-service -n vllm -w
```

#### b) Azure Load Balancer Limits prüfen
```powershell
az network lb list --resource-group MC_<resource-group>_<cluster>_<location>
```

#### c) ClusterIP + Port-Forward nutzen
```yaml
# Service Type ändern
spec:
  type: ClusterIP  # statt LoadBalancer
```

```powershell
# Lokaler Zugriff via Port-Forward
kubectl port-forward svc/vllm-service -n vllm 8000:8000
# API erreichbar unter http://localhost:8000
```

---

### 7. **NVIDIA Device Plugin fehlt**

**Problem**: GPUs nicht sichtbar in Pods

**Diagnose**:
```powershell
kubectl get pods -n kube-system | Select-String nvidia
```

**Lösung**: Manuell installieren
```powershell
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.14.0/nvidia-device-plugin.yml
```

**Überprüfen**:
```powershell
kubectl get nodes -o json | ConvertFrom-Json | ForEach-Object {
    $_.items.status.capacity | Where-Object { $_."nvidia.com/gpu" }
}
```

---

### 8. **Helm Installation schlägt fehl**

**Problem**: Helm Chart Installation-Fehler

**Diagnose**:
```powershell
helm install vllm ./helm-chart/vllm --namespace vllm --dry-run --debug
```

**Häufige Fehler**:

#### a) Template-Syntax-Fehler
```powershell
# Chart validieren
helm lint ./helm-chart/vllm
```

#### b) Namespace existiert nicht
```powershell
kubectl create namespace vllm
```

#### c) Values-Datei fehlerhaft
```powershell
# Values testen
helm template vllm ./helm-chart/vllm --values custom-values.yaml
```

---

### 9. **Health Checks schlagen fehl**

**Problem**: Pod wird ständig neu gestartet

**Diagnose**:
```powershell
kubectl logs -n vllm -l app=vllm --previous
kubectl describe pod -n vllm -l app=vllm
```

**Lösung**: Startup Probe Timeout erhöhen
```yaml
startupProbe:
  initialDelaySeconds: 60   # von 30 auf 60
  failureThreshold: 30      # von 20 auf 30 (= 15 Min)
```

---

### 10. **Kosten zu hoch**

**Optimierungen**:

#### a) Spot-Instanzen nutzen
```powershell
az aks nodepool add --priority Spot --spot-max-price -1 --eviction-policy Delete
```

#### b) Cluster Autoscaler aktivieren
```powershell
# Scale to Zero bei Nichtnutzung
az aks nodepool update --enable-cluster-autoscaler --min-count 0 --max-count 3
```

#### c) Günstigere GPU-VM wählen
```
Standard_NV6ads_A10_v5  (~€300/Monat) statt
Standard_NC40ads_H100_v5 (~€4,000/Monat)
```

#### d) Reserved Instances kaufen
- Bis zu 72% Ersparnis bei 3-Jahres-Commitment
- Azure Portal → Reservations → Compute

---

## 📞 Support-Ressourcen

### Logs sammeln
```powershell
# Alle relevanten Logs sammeln
kubectl logs -n vllm -l app=vllm --all-containers > vllm-logs.txt
kubectl describe pod -n vllm -l app=vllm > vllm-pod-describe.txt
kubectl get events -n vllm --sort-by='.lastTimestamp' > vllm-events.txt
```

### Azure Support
- Azure Portal → Support → New Support Request
- Tech Community: https://techcommunity.microsoft.com/

### vLLM Community
- GitHub Issues: https://github.com/vllm-project/vllm/issues
- Discord: https://discord.gg/vllm
- Docs: https://docs.vllm.ai/

---

## 🔍 Nützliche Debug-Befehle

```powershell
# Cluster-Status
kubectl cluster-info
kubectl get nodes -o wide

# GPU-Nodes prüfen
kubectl get nodes --selector=accelerator=nvidia -o wide

# vLLM Pod-Status
kubectl get pods -n vllm -l app=vllm -o wide

# Logs (Live)
kubectl logs -n vllm -l app=vllm -f

# Pod-Ressourcen
kubectl top pod -n vllm

# Node-Ressourcen
kubectl top nodes

# Events
kubectl get events -n vllm --sort-by='.lastTimestamp'

# Service-Details
kubectl describe svc vllm-service -n vllm

# GPU-Auslastung (im Pod)
kubectl exec -n vllm -it <pod-name> -- nvidia-smi
```
