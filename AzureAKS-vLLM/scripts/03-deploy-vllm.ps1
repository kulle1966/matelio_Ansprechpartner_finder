# ============================================================================
# vLLM Deployment auf AKS mit GPU-Support
# ============================================================================

param(
    [string]$Namespace = "vllm",
    [string]$ModelName = "meta-llama/Llama-3.1-8B-Instruct",
    # Alternative Modelle:
    # [string]$ModelName = "mistralai/Mistral-7B-Instruct-v0.3",
    # [string]$ModelName = "microsoft/Phi-3-mini-128k-instruct",
    
    [int]$GpuCount = 1,
    [string]$ServiceType = "LoadBalancer"  # oder "ClusterIP" für internen Zugriff
)

Write-Host "🚀 vLLM Deployment" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Namespace erstellen
# ============================================================================
Write-Host "`n📦 Erstelle Namespace: $Namespace" -ForegroundColor Yellow

kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -

# ============================================================================
# 2. HuggingFace Token Secret (optional, für private Modelle)
# ============================================================================
Write-Host "`n🔑 HuggingFace Token konfigurieren (optional)" -ForegroundColor Yellow
Write-Host "   Für Llama-Modelle benötigt man HF-Token mit Zugriff" -ForegroundColor Gray

$hfToken = Read-Host "HuggingFace Token eingeben (Enter für skip)"

if ($hfToken) {
    kubectl create secret generic huggingface-token `
        --from-literal=token=$hfToken `
        --namespace=$Namespace `
        --dry-run=client -o yaml | kubectl apply -f -
    
    Write-Host "   ✅ Token Secret erstellt" -ForegroundColor Green
}

# ============================================================================
# 3. vLLM Deployment YAML generieren
# ============================================================================
Write-Host "`n📝 Generiere vLLM Deployment YAML" -ForegroundColor Yellow

$deploymentYaml = @"
apiVersion: apps/v1
kind: Deployment
metadata:
  name: vllm-deployment
  namespace: $Namespace
  labels:
    app: vllm
spec:
  replicas: 1
  selector:
    matchLabels:
      app: vllm
  template:
    metadata:
      labels:
        app: vllm
    spec:
      nodeSelector:
        accelerator: nvidia
      tolerations:
      - key: sku
        operator: Equal
        value: gpu
        effect: NoSchedule
      containers:
      - name: vllm
        image: vllm/vllm-openai:latest
        imagePullPolicy: Always
        command:
        - python3
        - -m
        - vllm.entrypoints.openai.api_server
        args:
        - --model
        - $ModelName
        - --host
        - 0.0.0.0
        - --port
        - "8000"
        - --tensor-parallel-size
        - "$GpuCount"
        - --dtype
        - auto
        - --max-model-len
        - "8192"
        env:
        - name: HUGGING_FACE_HUB_TOKEN
          valueFrom:
            secretKeyRef:
              name: huggingface-token
              key: token
              optional: true
        ports:
        - containerPort: 8000
          protocol: TCP
          name: http
        resources:
          requests:
            nvidia.com/gpu: $GpuCount
            memory: "16Gi"
            cpu: "4"
          limits:
            nvidia.com/gpu: $GpuCount
            memory: "32Gi"
            cpu: "8"
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 300
          periodSeconds: 30
          timeoutSeconds: 10
        readinessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 60
          periodSeconds: 10
          timeoutSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: vllm-service
  namespace: $Namespace
  labels:
    app: vllm
spec:
  type: $ServiceType
  selector:
    app: vllm
  ports:
  - port: 8000
    targetPort: 8000
    protocol: TCP
    name: http
"@

# ============================================================================
# 4. Deployment anwenden
# ============================================================================
Write-Host "`n🚀 Deploye vLLM..." -ForegroundColor Yellow

$deploymentYaml | kubectl apply -f -

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Fehler beim Deployment" -ForegroundColor Red
    exit 1
}

# ============================================================================
# 5. Deployment Status überwachen
# ============================================================================
Write-Host "`n⏳ Warte auf Pod Initialisierung (Model Download kann 5-10 Min dauern)..." -ForegroundColor Yellow

$maxWait = 600  # 10 Minuten
$elapsed = 0
$checkInterval = 10

while ($elapsed -lt $maxWait) {
    $podStatus = kubectl get pods -n $Namespace -l app=vllm -o jsonpath='{.items[0].status.phase}' 2>$null
    
    if ($podStatus -eq "Running") {
        Write-Host "✅ Pod läuft!" -ForegroundColor Green
        break
    }
    
    Write-Host "   Status: $podStatus (${elapsed}s / ${maxWait}s)" -ForegroundColor Gray
    Start-Sleep -Seconds $checkInterval
    $elapsed += $checkInterval
}

# ============================================================================
# 6. Logs anzeigen
# ============================================================================
Write-Host "`n📋 vLLM Logs (letzte 20 Zeilen):" -ForegroundColor Yellow
kubectl logs -n $Namespace -l app=vllm --tail=20

# ============================================================================
# 7. Service Informationen
# ============================================================================
Write-Host "`n🌐 Service Informationen:" -ForegroundColor Green
kubectl get service vllm-service -n $Namespace

if ($ServiceType -eq "LoadBalancer") {
    Write-Host "`n⏳ Warte auf externe IP-Adresse..." -ForegroundColor Yellow
    
    $maxWait = 180
    $elapsed = 0
    
    while ($elapsed -lt $maxWait) {
        $externalIp = kubectl get service vllm-service -n $Namespace -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>$null
        
        if ($externalIp -and $externalIp -ne "") {
            Write-Host "✅ Externe IP: $externalIp" -ForegroundColor Green
            
            Write-Host "`n🧪 Test-Befehl:" -ForegroundColor Cyan
            Write-Host @"
`$body = @{
    model = "$ModelName"
    messages = @(
        @{role="system"; content="Du bist ein hilfreicher Assistent."}
        @{role="user"; content="Hallo, wie geht es dir?"}
    )
    max_tokens = 100
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://${externalIp}:8000/v1/chat/completions" ``
                  -Method POST ``
                  -ContentType "application/json" ``
                  -Body `$body
"@ -ForegroundColor White
            break
        }
        
        Write-Host "   Warte auf IP... (${elapsed}s / ${maxWait}s)" -ForegroundColor Gray
        Start-Sleep -Seconds 10
        $elapsed += 10
    }
}

# ============================================================================
# Zusammenfassung
# ============================================================================
Write-Host "`n✅ vLLM erfolgreich deployed!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Namespace:    $Namespace" -ForegroundColor White
Write-Host "Modell:       $ModelName" -ForegroundColor White
Write-Host "GPU Count:    $GpuCount" -ForegroundColor White
Write-Host "Service Type: $ServiceType" -ForegroundColor White

Write-Host "`n📚 Nützliche Befehle:" -ForegroundColor Yellow
Write-Host "  kubectl get pods -n $Namespace -w" -ForegroundColor Cyan
Write-Host "  kubectl logs -n $Namespace -l app=vllm -f" -ForegroundColor Cyan
Write-Host "  kubectl describe pod -n $Namespace -l app=vllm" -ForegroundColor Cyan
