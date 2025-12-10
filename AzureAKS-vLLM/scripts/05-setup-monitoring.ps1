# ============================================================================
# Monitoring Setup für vLLM auf AKS
# ============================================================================

param(
    [string]$ResourceGroup = "rg-vllm-aks",
    [string]$ClusterName = "aks-vllm-cluster",
    [string]$Namespace = "vllm"
)

Write-Host "📊 Monitoring Setup" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# ============================================================================
# 1. Prometheus & Grafana via Helm installieren
# ============================================================================
Write-Host "`n📦 Installiere Prometheus Stack" -ForegroundColor Yellow

# Helm Repo hinzufügen
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# kube-prometheus-stack installieren
helm install prometheus prometheus-community/kube-prometheus-stack `
    --namespace monitoring `
    --create-namespace `
    --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false `
    --set grafana.adminPassword="admin" `
    --wait

Write-Host "✅ Prometheus Stack installiert" -ForegroundColor Green

# ============================================================================
# 2. NVIDIA GPU Exporter
# ============================================================================
Write-Host "`n🎮 Installiere NVIDIA GPU Metrics Exporter" -ForegroundColor Yellow

helm repo add nvdp https://nvidia.github.io/dcgm-exporter/helm-charts
helm repo update

helm install dcgm-exporter nvdp/dcgm-exporter `
    --namespace monitoring `
    --set serviceMonitor.enabled=true `
    --wait

Write-Host "✅ GPU Exporter installiert" -ForegroundColor Green

# ============================================================================
# 3. Grafana Dashboard für GPUs
# ============================================================================
Write-Host "`n📊 Konfiguriere Grafana Dashboards" -ForegroundColor Yellow

# Port-Forward für Grafana
Write-Host "Starte Port-Forward für Grafana..." -ForegroundColor Gray
Start-Process powershell -ArgumentList "-Command", "kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80" -WindowStyle Hidden

Start-Sleep -Seconds 5

Write-Host "✅ Grafana erreichbar unter: http://localhost:3000" -ForegroundColor Green
Write-Host "   Username: admin" -ForegroundColor Gray
Write-Host "   Password: admin" -ForegroundColor Gray

Write-Host "`n💡 Importiere NVIDIA GPU Dashboard:" -ForegroundColor Yellow
Write-Host "   1. Öffne http://localhost:3000" -ForegroundColor White
Write-Host "   2. Dashboard → Import → ID: 12239" -ForegroundColor White
Write-Host "   3. Prometheus als Data Source wählen" -ForegroundColor White

# ============================================================================
# 4. ServiceMonitor für vLLM
# ============================================================================
Write-Host "`n📈 Erstelle ServiceMonitor für vLLM Metriken" -ForegroundColor Yellow

$serviceMonitorYaml = @"
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: vllm-metrics
  namespace: $Namespace
  labels:
    app: vllm
spec:
  selector:
    matchLabels:
      app: vllm
  endpoints:
  - port: http
    path: /metrics
    interval: 30s
"@

$serviceMonitorYaml | kubectl apply -f -

Write-Host "✅ ServiceMonitor erstellt" -ForegroundColor Green

# ============================================================================
# 5. Azure Monitor Integration (optional)
# ============================================================================
Write-Host "`n☁️ Azure Monitor Container Insights aktivieren" -ForegroundColor Yellow

az aks enable-addons `
    --resource-group $ResourceGroup `
    --name $ClusterName `
    --addons monitoring

Write-Host "✅ Azure Monitor aktiviert" -ForegroundColor Green

# ============================================================================
# Zusammenfassung
# ============================================================================
Write-Host "`n✅ Monitoring Setup abgeschlossen!" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Cyan

Write-Host "`n📊 Zugriff auf Monitoring-Tools:" -ForegroundColor Yellow
Write-Host "  Grafana:    http://localhost:3000 (User: admin, Pass: admin)" -ForegroundColor Cyan
Write-Host "  Prometheus: kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090" -ForegroundColor Cyan

Write-Host "`n📈 Wichtige Metriken:" -ForegroundColor Yellow
Write-Host "  GPU Utilization:        DCGM_FI_DEV_GPU_UTIL" -ForegroundColor White
Write-Host "  GPU Memory Used:        DCGM_FI_DEV_FB_USED" -ForegroundColor White
Write-Host "  GPU Temperature:        DCGM_FI_DEV_GPU_TEMP" -ForegroundColor White
Write-Host "  vLLM Request Count:     vllm_request_total" -ForegroundColor White
Write-Host "  vLLM Request Duration:  vllm_request_duration_seconds" -ForegroundColor White
