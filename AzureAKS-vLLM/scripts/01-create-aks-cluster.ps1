# ============================================================================
# Azure AKS Cluster Setup für vLLM mit GPU-Support
# ============================================================================

param(
    [string]$ResourceGroup = "rg-vllm-aks",
    [string]$ClusterName = "aks-vllm-cluster",
    [string]$Location = "westeurope",
    [string]$KubernetesVersion = "1.28.3"
)

Write-Host "Azure AKS Cluster Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Resource Group erstellen
# ============================================================================
Write-Host "`nErstelle Resource Group: $ResourceGroup" -ForegroundColor Yellow

az group create `
    --name $ResourceGroup `
    --location $Location

if ($LASTEXITCODE -ne 0) {
    Write-Host "Fehler beim Erstellen der Resource Group" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 2. AKS Cluster erstellen (ohne GPU Nodes)
# ============================================================================
Write-Host "`nErstelle AKS Cluster: $ClusterName" -ForegroundColor Yellow
Write-Host "   Kubernetes Version: $KubernetesVersion" -ForegroundColor Gray
Write-Host "   System Nodepool: Standard_DS2_v2 - 2 Nodes" -ForegroundColor Gray

az aks create `
    --resource-group $ResourceGroup `
    --name $ClusterName `
    --location $Location `
    --kubernetes-version $KubernetesVersion `
    --node-count 2 `
    --node-vm-size Standard_DS2_v2 `
    --nodepool-name systempool `
    --enable-managed-identity `
    --network-plugin azure `
    --network-policy azure `
    --generate-ssh-keys `
    --enable-cluster-autoscaler `
    --min-count 1 `
    --max-count 3

if ($LASTEXITCODE -ne 0) {
    Write-Host "Fehler beim Erstellen des AKS Clusters" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 3. kubectl Credentials abrufen
# ============================================================================
Write-Host "`nHole kubectl Credentials" -ForegroundColor Yellow

az aks get-credentials `
    --resource-group $ResourceGroup `
    --name $ClusterName `
    --overwrite-existing

# ============================================================================
# 4. Cluster Status prüfen
# ============================================================================
Write-Host "`nCluster Status:" -ForegroundColor Green
kubectl get nodes
kubectl get pods --all-namespaces

# ============================================================================
# 5. NVIDIA Device Plugin vorbereiten
# ============================================================================
Write-Host "`nNVIDIA Device Plugin wird automatisch installiert" -ForegroundColor Yellow
Write-Host "   beim Hinzufügen des GPU Nodepools" -ForegroundColor Gray

# ============================================================================
# Zusammenfassung
# ============================================================================
Write-Host "`nAKS Cluster erfolgreich erstellt!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Resource Group: $ResourceGroup" -ForegroundColor White
Write-Host "Cluster Name:   $ClusterName" -ForegroundColor White
Write-Host "Location:       $Location" -ForegroundColor White
Write-Host "`nNächster Schritt:" -ForegroundColor Yellow
Write-Host "  .\02-add-gpu-nodepool.ps1" -ForegroundColor Cyan
