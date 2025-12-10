# ============================================================================
# Test-Script für vLLM OpenAI-kompatible API
# ============================================================================

param(
    [string]$ServiceIP = "",
    [int]$Port = 8000,
    [string]$Namespace = "vllm"
)

Write-Host "🧪 vLLM API Tests" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Service IP ermitteln
# ============================================================================
if (-not $ServiceIP) {
    Write-Host "`n🔍 Ermittle Service IP..." -ForegroundColor Yellow
    
    $ServiceIP = kubectl get service vllm-service -n $Namespace -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>$null
    
    if (-not $ServiceIP) {
        Write-Host "❌ Keine externe IP gefunden. LoadBalancer evtl. noch nicht bereit." -ForegroundColor Red
        Write-Host "💡 Manuell IP angeben mit: -ServiceIP <IP>" -ForegroundColor Yellow
        exit 1
    }
}

$baseUrl = "http://${ServiceIP}:${Port}"
Write-Host "✅ API URL: $baseUrl" -ForegroundColor Green

# ============================================================================
# 2. Health Check
# ============================================================================
Write-Host "`n🏥 Health Check" -ForegroundColor Yellow

try {
    $health = Invoke-RestMethod -Uri "$baseUrl/health" -Method GET -TimeoutSec 5
    Write-Host "✅ Service is healthy" -ForegroundColor Green
} catch {
    Write-Host "❌ Health check failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 3. Models List
# ============================================================================
Write-Host "`n📋 Verfügbare Modelle" -ForegroundColor Yellow

try {
    $models = Invoke-RestMethod -Uri "$baseUrl/v1/models" -Method GET
    $models.data | ForEach-Object {
        Write-Host "   - $($_.id)" -ForegroundColor Cyan
    }
    $modelName = $models.data[0].id
} catch {
    Write-Host "❌ Fehler beim Abrufen der Modelle: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 4. Completion Test
# ============================================================================
Write-Host "`n💬 Test: Completion (Legacy)" -ForegroundColor Yellow

$completionBody = @{
    model = $modelName
    prompt = "Schreibe eine kurze Geschichte über einen Roboter:"
    max_tokens = 100
    temperature = 0.7
} | ConvertTo-Json

try {
    $completionResult = Invoke-RestMethod -Uri "$baseUrl/v1/completions" `
                                         -Method POST `
                                         -ContentType "application/json" `
                                         -Body $completionBody
    
    Write-Host "✅ Completion erfolgreich" -ForegroundColor Green
    Write-Host "Antwort: $($completionResult.choices[0].text)" -ForegroundColor White
} catch {
    Write-Host "❌ Completion fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor Red
}

# ============================================================================
# 5. Chat Completion Test
# ============================================================================
Write-Host "`n💬 Test: Chat Completion (empfohlen)" -ForegroundColor Yellow

$chatBody = @{
    model = $modelName
    messages = @(
        @{
            role = "system"
            content = "Du bist ein hilfreicher deutscher Assistent."
        }
        @{
            role = "user"
            content = "Erkläre mir in 2 Sätzen, was vLLM ist."
        }
    )
    max_tokens = 150
    temperature = 0.7
    top_p = 0.9
} | ConvertTo-Json -Depth 10

try {
    $chatResult = Invoke-RestMethod -Uri "$baseUrl/v1/chat/completions" `
                                    -Method POST `
                                    -ContentType "application/json" `
                                    -Body $chatBody
    
    Write-Host "✅ Chat Completion erfolgreich" -ForegroundColor Green
    Write-Host "Antwort: $($chatResult.choices[0].message.content)" -ForegroundColor White
    Write-Host "`nToken Usage:" -ForegroundColor Gray
    Write-Host "  Prompt:     $($chatResult.usage.prompt_tokens)" -ForegroundColor Gray
    Write-Host "  Completion: $($chatResult.usage.completion_tokens)" -ForegroundColor Gray
    Write-Host "  Total:      $($chatResult.usage.total_tokens)" -ForegroundColor Gray
} catch {
    Write-Host "❌ Chat Completion fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor Red
}

# ============================================================================
# 6. Streaming Test
# ============================================================================
Write-Host "`n📡 Test: Streaming (SSE)" -ForegroundColor Yellow

$streamBody = @{
    model = $modelName
    messages = @(
        @{role = "user"; content = "Zähle von 1 bis 5"}
    )
    max_tokens = 50
    stream = $true
} | ConvertTo-Json -Depth 10

Write-Host "Streaming nicht direkt in PowerShell testbar." -ForegroundColor Gray
Write-Host "Verwende curl für Streaming-Tests:" -ForegroundColor Yellow
Write-Host @"
curl -X POST "$baseUrl/v1/chat/completions" \
     -H "Content-Type: application/json" \
     -d '$streamBody'
"@ -ForegroundColor Cyan

# ============================================================================
# 7. Performance Test
# ============================================================================
Write-Host "`n⚡ Performance Test (5 Anfragen)" -ForegroundColor Yellow

$testPrompts = @(
    "Was ist die Hauptstadt von Deutschland?"
    "Erkläre Quantenphysik in einem Satz."
    "Schreibe ein Haiku über KI."
    "Was ist 42 * 137?"
    "Nenne 3 Programmiersprachen."
)

$totalTime = 0
$successCount = 0

foreach ($prompt in $testPrompts) {
    $body = @{
        model = $modelName
        messages = @(@{role = "user"; content = $prompt})
        max_tokens = 50
    } | ConvertTo-Json -Depth 10
    
    try {
        $startTime = Get-Date
        $result = Invoke-RestMethod -Uri "$baseUrl/v1/chat/completions" `
                                    -Method POST `
                                    -ContentType "application/json" `
                                    -Body $body
        $endTime = Get-Date
        $duration = ($endTime - $startTime).TotalSeconds
        
        $totalTime += $duration
        $successCount++
        
        Write-Host "  ✅ ${duration}s - $prompt" -ForegroundColor Green
    } catch {
        Write-Host "  ❌ Fehler - $prompt" -ForegroundColor Red
    }
}

if ($successCount -gt 0) {
    $avgTime = $totalTime / $successCount
    Write-Host "`n📊 Performance-Statistik:" -ForegroundColor Cyan
    Write-Host "  Erfolgreiche Anfragen: $successCount / $($testPrompts.Count)" -ForegroundColor White
    Write-Host "  Durchschnitt: ${avgTime}s" -ForegroundColor White
    Write-Host "  Gesamt: ${totalTime}s" -ForegroundColor White
}

# ============================================================================
# Zusammenfassung
# ============================================================================
Write-Host "`n✅ Tests abgeschlossen!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan
Write-Host "API URL: $baseUrl" -ForegroundColor White
Write-Host "Modell:  $modelName" -ForegroundColor White

Write-Host "`n💡 Integration in eigene Anwendung:" -ForegroundColor Yellow
Write-Host @"
# OpenAI Python SDK
from openai import OpenAI
client = OpenAI(
    base_url="$baseUrl/v1",
    api_key="dummy"  # vLLM benötigt keinen API Key
)

response = client.chat.completions.create(
    model="$modelName",
    messages=[{"role": "user", "content": "Hallo!"}]
)
print(response.choices[0].message.content)
"@ -ForegroundColor Cyan
