# ============================================================================
# Azure Subscription Setup & Verification
# ============================================================================

Write-Host "🔐 Azure Subscription Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Azure Login Status prüfen
# ============================================================================
Write-Host "`n🔍 Prüfe Azure Login-Status..." -ForegroundColor Yellow

try {
    $account = az account show 2>$null | ConvertFrom-Json
    Write-Host "✅ Bereits eingeloggt als: $($account.user.name)" -ForegroundColor Green
} catch {
    Write-Host "⚠️ Nicht eingeloggt. Starte Login..." -ForegroundColor Yellow
    az login
    $account = az account show | ConvertFrom-Json
}

# ============================================================================
# 2. Alle verfügbaren Subscriptions anzeigen
# ============================================================================
Write-Host "`n📋 Verfügbare Subscriptions:" -ForegroundColor Yellow

$subscriptions = az account list | ConvertFrom-Json

$subscriptions | ForEach-Object {
    $isDefault = if ($_.isDefault) { " ⭐ (AKTIV)" } else { "" }
    Write-Host "   [$($_.name)]$isDefault" -ForegroundColor Cyan
    Write-Host "   ID: $($_.id)" -ForegroundColor Gray
    Write-Host "   State: $($_.state)" -ForegroundColor Gray
    Write-Host ""
}

# ============================================================================
# 3. Subscription auswählen
# ============================================================================
Write-Host "📌 Aktuelle Subscription:" -ForegroundColor Yellow
Write-Host "   Name: $($account.name)" -ForegroundColor White
Write-Host "   ID:   $($account.id)" -ForegroundColor White

Write-Host "`n❓ Ist dies die richtige Subscription für vLLM?" -ForegroundColor Yellow
$confirm = Read-Host "   [J]a / [N]ein / [W]echseln"

if ($confirm -eq "W" -or $confirm -eq "w") {
    Write-Host "`n🔄 Subscription wechseln:" -ForegroundColor Yellow
    
    # Liste mit Index
    for ($i = 0; $i -lt $subscriptions.Count; $i++) {
        Write-Host "   [$i] $($subscriptions[$i].name)" -ForegroundColor Cyan
    }
    
    $selection = Read-Host "`nWähle Nummer"
    
    if ($selection -match '^\d+$' -and [int]$selection -lt $subscriptions.Count) {
        $selectedSub = $subscriptions[[int]$selection]
        
        az account set --subscription $selectedSub.id
        
        Write-Host "✅ Subscription gewechselt zu: $($selectedSub.name)" -ForegroundColor Green
        
        # Verification
        $newAccount = az account show | ConvertFrom-Json
        Write-Host "   ID: $($newAccount.id)" -ForegroundColor Gray
    } else {
        Write-Host "❌ Ungültige Auswahl" -ForegroundColor Red
        exit 1
    }
} elseif ($confirm -eq "N" -or $confirm -eq "n") {
    Write-Host "❌ Bitte wechseln Sie manuell die Subscription:" -ForegroundColor Red
    Write-Host "   az account set --subscription <SUBSCRIPTION_ID>" -ForegroundColor Cyan
    exit 1
}

# ============================================================================
# 4. GPU Quota prüfen
# ============================================================================
Write-Host "`n🎮 Prüfe GPU Quota in westeurope..." -ForegroundColor Yellow

$quotas = az vm list-usage --location westeurope --query "[?contains(name.value,'NC')]" | ConvertFrom-Json

if ($quotas.Count -gt 0) {
    Write-Host "📊 GPU Quota-Status:" -ForegroundColor Cyan
    $quotas | ForEach-Object {
        $usage = "$($_.currentValue) / $($_.limit)"
        $available = $_.limit - $_.currentValue
        
        $color = if ($available -gt 0) { "Green" } else { "Red" }
        Write-Host "   $($_.localName): $usage (verfügbar: $available)" -ForegroundColor $color
    }
    
    # Prüfe ob mindestens 6 vCPUs verfügbar
    $ncQuota = $quotas | Where-Object { $_.name.value -like "*NC*" } | Select-Object -First 1
    if ($ncQuota -and (($ncQuota.limit - $ncQuota.currentValue) -lt 6)) {
        Write-Host "`n⚠️ WARNUNG: Möglicherweise nicht genug GPU-Quota!" -ForegroundColor Yellow
        Write-Host "   Benötigt: Mindestens 6 vCPUs für Standard_NC6s_v3" -ForegroundColor Gray
        Write-Host "   Quota-Erhöhung beantragen:" -ForegroundColor Yellow
        Write-Host "   https://portal.azure.com -> Support -> New Support Request" -ForegroundColor Cyan
    }
} else {
    Write-Host "⚠️ Keine GPU-Quota gefunden. Möglicherweise noch nie beantragt." -ForegroundColor Yellow
    Write-Host "   Quota-Erhöhung beantragen:" -ForegroundColor Yellow
    Write-Host "   https://portal.azure.com -> Support -> New Support Request" -ForegroundColor Cyan
}

# ============================================================================
# 5. Resource Provider registrieren
# ============================================================================
Write-Host "`n🔧 Prüfe Resource Provider..." -ForegroundColor Yellow

$requiredProviders = @(
    "Microsoft.Compute",
    "Microsoft.ContainerService",
    "Microsoft.Network",
    "Microsoft.Storage"
)

foreach ($provider in $requiredProviders) {
    $status = az provider show --namespace $provider --query "registrationState" -o tsv
    
    if ($status -eq "Registered") {
        Write-Host "   ✅ $provider" -ForegroundColor Green
    } else {
        Write-Host "   ⏳ Registriere $provider..." -ForegroundColor Yellow
        az provider register --namespace $provider
        Write-Host "   ✅ $provider registriert (kann einige Minuten dauern)" -ForegroundColor Green
    }
}

# ============================================================================
# 6. Kosten-Budget erstellen (optional)
# ============================================================================
Write-Host "`n💰 Möchten Sie ein Kosten-Budget einrichten?" -ForegroundColor Yellow
Write-Host "   (Verhindert unerwartete hohe Rechnungen)" -ForegroundColor Gray
$budgetConfirm = Read-Host "   [J]a / [N]ein"

if ($budgetConfirm -eq "J" -or $budgetConfirm -eq "j") {
    $budgetAmount = Read-Host "   Budget-Betrag in EUR (z.B. 500)"
    
    if ($budgetAmount -match '^\d+$') {
        $subscriptionId = (az account show --query id -o tsv)
        $startDate = (Get-Date -Format "yyyy-MM-01")
        $endDate = (Get-Date).AddYears(1).ToString("yyyy-MM-dd")
        
        Write-Host "   Erstelle Budget: €$budgetAmount/Monat..." -ForegroundColor Gray
        
        # Budget erstellen
        az consumption budget create `
            --budget-name "vllm-monthly-budget" `
            --amount $budgetAmount `
            --time-grain Monthly `
            --start-date $startDate `
            --end-date $endDate `
            --resource-group-filter "rg-vllm-aks" 2>$null
        
        Write-Host "   ✅ Budget erstellt" -ForegroundColor Green
        Write-Host "   ℹ️ Alerts können im Azure Portal konfiguriert werden" -ForegroundColor Cyan
    }
}

# ============================================================================
# 7. Zusammenfassung
# ============================================================================
Write-Host "`n✅ Setup abgeschlossen!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan

$finalAccount = az account show | ConvertFrom-Json

Write-Host "`n📌 Aktive Subscription:" -ForegroundColor Yellow
Write-Host "   Name: $($finalAccount.name)" -ForegroundColor White
Write-Host "   ID:   $($finalAccount.id)" -ForegroundColor White
Write-Host "   Tenant: $($finalAccount.tenantId)" -ForegroundColor Gray

Write-Host "`n🚀 Nächster Schritt:" -ForegroundColor Yellow
Write-Host "   .\01-create-aks-cluster.ps1" -ForegroundColor Cyan

Write-Host "`n💡 Tipp: Subscription speichern für spätere Verwendung:" -ForegroundColor Yellow
Write-Host "   Set environment variable AZURE_SUBSCRIPTION_ID = $($finalAccount.id)" -ForegroundColor Cyan
