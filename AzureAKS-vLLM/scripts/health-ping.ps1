# Health Ping Script für Azure Function App
# Hält die Function App wach, um Cold Start zu vermeiden

param(
    [string]$FunctionAppUrl = "https://func-ansprechpartner-test.azurewebsites.net",
    [int]$IntervalMinutes = 5
)

Write-Host "🏥 Health Ping gestartet" -ForegroundColor Green
Write-Host "URL: $FunctionAppUrl" -ForegroundColor Cyan
Write-Host "Intervall: $IntervalMinutes Minuten" -ForegroundColor Yellow
Write-Host "Drücke Ctrl+C zum Beenden`n" -ForegroundColor Gray

$count = 0
while ($true) {
    $count++
    $timestamp = Get-Date -Format "HH:mm:ss"
    
    try {
        $response = Invoke-WebRequest -Uri $FunctionAppUrl -Method GET -UseBasicParsing -TimeoutSec 30
        Write-Host "[$timestamp] ✅ Ping #$count - Status: $($response.StatusCode)" -ForegroundColor Green
    }
    catch {
        Write-Host "[$timestamp] ⚠️  Ping #$count - Fehler: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    
    Start-Sleep -Seconds ($IntervalMinutes * 60)
}
