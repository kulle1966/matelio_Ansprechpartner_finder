# ============================================================================
# GPU Nodepool für vLLM hinzufügen
# ============================================================================

param(
    [string]$ResourceGroup = "rg-vllm-aks",
    [string]$ClusterName = "aks-vllm-cluster",
    [string]$NodepoolName = "gpupool",
    
    # GPU VM Optionen (uncomment gewünschte Option)
    [string]$VmSize = "Standard_NC6s_v3",          # 1x V100 (16GB) - günstiger
    # [string]$VmSize = "Standard_NC24ads_A100_v4", # 1x A100 (80GB) - performant
    # [string]$VmSize = "Standard_NC40ads_H100_v5", # 1x H100 (80GB) - top performance
    # [string]$VmSize = "Standard_NV6ads_A10_v5",   # 1/6 A10 (24GB) - am günstigsten
    
    [int]$NodeCount = 1,
    [int]$MinCount = 0,
    [int]$MaxCount = 3,
    [switch]$UseSpotInstances = $false
)

Write-Host "🎮 GPU Nodepool Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# VM Size Info
# ============================================================================
Write-Host "`n📊 GPU VM Informationen:" -ForegroundColor Yellow

$vmInfo = @{
    "Standard_NC6s_v3" = "1x NVIDIA V100 (16GB VRAM) - ~€1,000/Monat"
    "Standard_NC24ads_A100_v4" = "1x NVIDIA A100 (80GB VRAM) - ~€2,500/Monat"
    "Standard_NC40ads_H100_v5" = "1x NVIDIA H100 (80GB VRAM) - ~€4,000/Monat"
    "Standard_NV6ads_A10_v5" = "1/6 NVIDIA A10 (24GB VRAM) - ~€300/Monat"
}

Write-Host "   VM Size: $VmSize" -ForegroundColor White
Write-Host "   $($vmInfo[$VmSize])" -ForegroundColor Gray

# ============================================================================
# Quota Check (optional)
# ============================================================================
Write-Host "`n🔍 Prüfe GPU Quota..." -ForegroundColor Yellow

$location = az aks show --resource-group $ResourceGroup --name $ClusterName --query location -o tsv
$quotaCheck = az vm list-usage --location $location --query "[?contains(name.value, 'NC')]" -o table

Write-Host $quotaCheck

# ============================================================================
# GPU Nodepool hinzufügen
# ============================================================================
Write-Host "`n➕ Füge GPU Nodepool hinzu: $NodepoolName" -ForegroundColor Yellow

$nodepoolArgs = @(
    "aks", "nodepool", "add",
    "--resource-group", $ResourceGroup,
    "--cluster-name", $ClusterName,
    "--name", $NodepoolName,
    "--node-vm-size", $VmSize,
    "--node-count", $NodeCount,
    "--enable-cluster-autoscaler",
    "--min-count", $MinCount,
    "--max-count", $MaxCount,
    "--node-taints", "sku=gpu:NoSchedule",
    "--labels", "workload=gpu", "accelerator=nvidia"
)

# Spot-Instanzen aktivieren (optional)
if ($UseSpotInstances) {
    Write-Host "   💰 Spot-Instanzen aktiviert (bis zu 90% günstiger)" -ForegroundColor Green
    $nodepoolArgs += "--priority", "Spot"
    $nodepoolArgs += "--eviction-policy", "Delete"
    $nodepoolArgs += "--spot-max-price", "-1"
}

az @nodepoolArgs

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Fehler beim Hinzufügen des GPU Nodepools" -ForegroundColor Red
    Write-Host "`n💡 Mögliche Ursachen:" -ForegroundColor Yellow
    Write-Host "   - Keine GPU Quota verfügbar" -ForegroundColor Gray
    Write-Host "   - VM Size in Region nicht verfügbar" -ForegroundColor Gray
    Write-Host "   - Quota-Erhöhung beantragen:" -ForegroundColor Gray
    Write-Host "     https://portal.azure.com -> Support -> New Support Request" -ForegroundColor Cyan
    exit 1
}

# ============================================================================
# NVIDIA Device Plugin Installation prüfen
# ============================================================================
Write-Host "`n🔧 Warte auf GPU Node Initialisierung..." -ForegroundColor Yellow
Start-Sleep -Seconds 30

Write-Host "`n🎮 NVIDIA Device Plugin Status:" -ForegroundColor Yellow
kubectl get pods -n kube-system | Select-String "nvidia"

Write-Host "`n📊 GPU Nodes:" -ForegroundColor Yellow
kubectl get nodes --selector=accelerator=nvidia -o wide

# ============================================================================
# GPU Resourcen anzeigen
# ============================================================================
Write-Host "`n💾 Verfügbare GPU Resourcen:" -ForegroundColor Green
kubectl get nodes -o json | ConvertFrom-Json | ForEach-Object {
    $_.items | Where-Object {
        $_.status.capacity."nvidia.com/gpu" -ne $null
    } | ForEach-Object {
        Write-Host "Node: $($_.metadata.name)" -ForegroundColor Cyan
        Write-Host "  GPUs: $($_.status.capacity.'nvidia.com/gpu')" -ForegroundColor White
        Write-Host "  VM Size: $($_.metadata.labels.'node.kubernetes.io/instance-type')" -ForegroundColor Gray
    }
}

# ============================================================================
# Zusammenfassung
# ============================================================================
Write-Host "`n✅ GPU Nodepool erfolgreich erstellt!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Nodepool Name:  $NodepoolName" -ForegroundColor White
Write-Host "VM Size:        $VmSize" -ForegroundColor White
Write-Host "Node Count:     $NodeCount (Min: $MinCount, Max: $MaxCount)" -ForegroundColor White
Write-Host "Spot Instanzen: $(if($UseSpotInstances){'Ja'}else{'Nein'})" -ForegroundColor White

Write-Host "`nNächster Schritt:" -ForegroundColor Yellow
Write-Host "  .\03-deploy-vllm.ps1" -ForegroundColor Cyan
