# ============================================================================
# Azure Subscription Setup & Verification - SIMPLIFIED
# ============================================================================

Write-Host "Azure Subscription Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Azure Login Status pruefen
# ============================================================================
Write-Host "`nPruefe Azure Login-Status..." -ForegroundColor Yellow

try {
    $accountJson = az account show 2>$null
    if ($LASTEXITCODE -eq 0) {
        $account = $accountJson | ConvertFrom-Json
        Write-Host "Bereits eingeloggt als: $($account.user.name)" -ForegroundColor Green
    } else {
        throw "Not logged in"
    }
} catch {
    Write-Host "Nicht eingeloggt. Starte Login..." -ForegroundColor Yellow
    az login
    $accountJson = az account show
    $account = $accountJson | ConvertFrom-Json
}

# ============================================================================
# 2. Alle verfuegbaren Subscriptions anzeigen
# ============================================================================
Write-Host "`nVerfuegbare Subscriptions:" -ForegroundColor Yellow

$subscriptionsJson = az account list
$subscriptions = $subscriptionsJson | ConvertFrom-Json

for ($i = 0; $i -lt $subscriptions.Count; $i++) {
    $sub = $subscriptions[$i]
    $isDefault = if ($sub.isDefault) { " (AKTIV)" } else { "" }
    Write-Host "   [$i] $($sub.name)$isDefault" -ForegroundColor Cyan
    Write-Host "       ID: $($sub.id)" -ForegroundColor Gray
    Write-Host ""
}

# ============================================================================
# 3. Subscription auswaehlen
# ============================================================================
$currentJson = az account show
$current = $currentJson | ConvertFrom-Json

Write-Host "Aktuelle Subscription:" -ForegroundColor Yellow
Write-Host "   Name: $($current.name)" -ForegroundColor White
Write-Host "   ID:   $($current.id)" -ForegroundColor White

Write-Host "`nIst dies die richtige Subscription fuer vLLM?" -ForegroundColor Yellow
$confirm = Read-Host "   [J]a / [W]echseln / [A]bbrechen"

if ($confirm -eq "W" -or $confirm -eq "w") {
    Write-Host "`nWaehle Subscription:" -ForegroundColor Yellow
    
    for ($i = 0; $i -lt $subscriptions.Count; $i++) {
        Write-Host "   [$i] $($subscriptions[$i].name)" -ForegroundColor Cyan
    }
    
    $selection = Read-Host "`nNummer eingeben"
    
    if ($selection -match '^\d+$' -and [int]$selection -lt $subscriptions.Count) {
        $selectedSub = $subscriptions[[int]$selection]
        
        Write-Host "Wechsle zu: $($selectedSub.name)" -ForegroundColor Gray
        az account set --subscription $selectedSub.id
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Subscription gewechselt!" -ForegroundColor Green
            $currentJson = az account show
            $current = $currentJson | ConvertFrom-Json
        } else {
            Write-Host "Fehler beim Wechseln!" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "Ungueltige Auswahl" -ForegroundColor Red
        exit 1
    }
} elseif ($confirm -eq "A" -or $confirm -eq "a") {
    Write-Host "Setup abgebrochen" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 4. Resource Provider registrieren
# ============================================================================
Write-Host "`nPruefe Resource Provider..." -ForegroundColor Yellow

$requiredProviders = @(
    "Microsoft.Compute",
    "Microsoft.ContainerService",
    "Microsoft.Network",
    "Microsoft.Storage"
)

foreach ($provider in $requiredProviders) {
    $status = az provider show --namespace $provider --query "registrationState" -o tsv 2>$null
    
    if ($status -eq "Registered") {
        Write-Host "   $provider - OK" -ForegroundColor Green
    } else {
        Write-Host "   Registriere $provider..." -ForegroundColor Yellow
        az provider register --namespace $provider
        Write-Host "   $provider registriert" -ForegroundColor Green
    }
}

# ============================================================================
# 5. GPU Quota pruefen (optional)
# ============================================================================
Write-Host "`nPruefe GPU Quota (optional)..." -ForegroundColor Yellow

try {
    $usageJson = az vm list-usage --location westeurope 2>$null
    if ($LASTEXITCODE -eq 0) {
        $usage = $usageJson | ConvertFrom-Json
        $ncUsage = $usage | Where-Object { $_.name.value -like "*standardNCSFamily*" -or $_.name.value -like "*standardNVFamily*" }
        
        if ($ncUsage) {
            foreach ($item in $ncUsage) {
                $available = $item.limit - $item.currentValue
                Write-Host "   $($item.localName): $($item.currentValue) / $($item.limit) (verfuegbar: $available)" -ForegroundColor Cyan
            }
        } else {
            Write-Host "   Keine GPU-Quota gefunden" -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "   Konnte Quota nicht abrufen" -ForegroundColor Gray
}

# ============================================================================
# 6. Zusammenfassung
# ============================================================================
Write-Host "`nSetup abgeschlossen!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan

$finalJson = az account show
$final = $finalJson | ConvertFrom-Json

Write-Host "`nAktive Subscription:" -ForegroundColor Yellow
Write-Host "   Name: $($final.name)" -ForegroundColor White
Write-Host "   ID:   $($final.id)" -ForegroundColor White

Write-Host "`nNaechster Schritt:" -ForegroundColor Yellow
Write-Host "   .\01-create-aks-cluster.ps1" -ForegroundColor Cyan

Write-Host "`nWichtige Informationen:" -ForegroundColor Yellow
Write-Host "   - GPU Quota benoetigt: Min. 6 vCPUs" -ForegroundColor Gray
Write-Host "   - Empfohlene Region: westeurope" -ForegroundColor Gray
Write-Host "   - Geschaetzte Kosten: 140-1200 EUR/Monat" -ForegroundColor Gray
