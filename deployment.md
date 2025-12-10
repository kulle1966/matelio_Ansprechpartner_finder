# Azure Deployment Guide

Vollständige Anleitung zur Bereitstellung des Azure Email Token Authentication Systems.

## Inhaltsverzeichnis

- [Voraussetzungen](#voraussetzungen)
- [Azure-Ressourcen erstellen](#azure-ressourcen-erstellen)
- [Azure Functions deployen](#azure-functions-deployen)
- [Static Web App deployen](#static-web-app-deployen)
- [Konfiguration](#konfiguration)
- [Überprüfung](#überprüfung)
- [Production Checklist](#production-checklist)

## Voraussetzungen

### Software-Requirements

```powershell
# .NET SDK installieren
winget install Microsoft.DotNet.SDK.8

# Azure CLI installieren
winget install Microsoft.AzureCLI

# Azure Functions Core Tools installieren
npm install -g azure-functions-core-tools@4

# Azure CLI Login
az login

# Subscription setzen
az account set --subscription "ADN-ORBDEV01-ThinkAI"
```

### Benötigte Informationen

- **Subscription ID**: `<your-subscription-id>`
- **Region**: `westeurope` (oder gewünschte Region)
- **Resource Group Name**: z.B. `rg-ansprechpartner-test`
- **Storage Account Name**: z.B. `ansprechpartnerstore` (muss global eindeutig sein)
- **Function App Name**: z.B. `func-ansprechpartner-test` (muss global eindeutig sein)

## Azure-Ressourcen erstellen

### Schritt 1: Resource Group

```powershell
$resourceGroup = "rg-ansprechpartner-test"
$location = "westeurope"

az group create `
  --name $resourceGroup `
  --location $location
```

### Schritt 2: Storage Account

```powershell
$storageAccount = "ansprechpartnerstore"

# Storage Account erstellen
az storage account create `
  --name $storageAccount `
  --resource-group $resourceGroup `
  --location $location `
  --sku Standard_LRS `
  --kind StorageV2

# Connection String abrufen
$connectionString = az storage account show-connection-string `
  --name $storageAccount `
  --resource-group $resourceGroup `
  --query connectionString -o tsv

Write-Host "Connection String: $connectionString"
```

### Schritt 3: Static Website aktivieren

```powershell
# Static Website Feature aktivieren
az storage blob service-properties update `
  --account-name $storageAccount `
  --static-website `
  --404-document index.html `
  --index-document index.html

# Static Website URL abrufen
$staticWebsiteUrl = az storage account show `
  --name $storageAccount `
  --resource-group $resourceGroup `
  --query "primaryEndpoints.web" -o tsv

Write-Host "Static Website URL: $staticWebsiteUrl"
```

### Schritt 4: Function App erstellen

```powershell
$functionAppName = "func-ansprechpartner-test"

# Function App erstellen (Consumption Plan)
az functionapp create `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --storage-account $storageAccount `
  --consumption-plan-location $location `
  --runtime dotnet-isolated `
  --runtime-version 8 `
  --functions-version 4 `
  --os-type Windows

Write-Host "Function App erstellt: $functionAppName.azurewebsites.net"
```

## Azure Functions deployen

### Schritt 1: Projekt builden

```powershell
cd AzureFunctions

# Projekt builden und testen
dotnet build
dotnet test

# global.json prüfen (sollte .NET 8 verwenden)
Get-Content global.json
```

### Schritt 2: App Settings konfigurieren

```powershell
# Connection String setzen
az functionapp config appsettings set `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --settings "TableStorageConnectionString=$connectionString"

# Token-Konfiguration
az functionapp config appsettings set `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --settings "TokenExpirationHours=24"

# Auth Base URL (wird nach Static Website Deployment gesetzt)
$authBaseUrl = "$staticWebsiteUrl" + "auth.html"
az functionapp config appsettings set `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --settings "AuthBaseUrl=$authBaseUrl"

# Notification API (optional, deaktiviert)
az functionapp config appsettings set `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --settings "NotificationApi__Enabled=false" `
    "NotificationApi__BaseUrl=https://your-api.com" `
    "NotificationApi__ApiKey=your-key"
```

### Schritt 3: Deployen

```powershell
# Mit Azure Functions Core Tools deployen
func azure functionapp publish $functionAppName

# Alternative: Mit .NET-Version erzwingen
func azure functionapp publish $functionAppName --dotnet-version 8.0

# Bei Problemen: Manuelles Deployment
dotnet publish -c Release -o ./publish
Compress-Archive -Path ./publish/* -DestinationPath deploy.zip -Force
az functionapp deployment source config-zip `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --src deploy.zip
```

### Schritt 4: CORS konfigurieren

```powershell
# CORS für Static Website hinzufügen
az functionapp cors add `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --allowed-origins $staticWebsiteUrl.TrimEnd('/')

# Für Development: Wildcard hinzufügen (NICHT für Production!)
az functionapp cors add `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --allowed-origins "*"
```

## Static Web App deployen

### Schritt 1: config.js anpassen

```powershell
cd ..\StaticWebApp

# config.js bearbeiten
$configContent = @"
const config = {
    api: {
        baseUrl: 'https://$functionAppName.azurewebsites.net/api',
        timeout: 30000
    },
    company: {
        name: 'Matelio',
        supportEmail: 'support@matelio.com'
    }
};
"@

$configContent | Out-File -FilePath "config.js" -Encoding UTF8
```

### Schritt 2: Dateien hochladen

```powershell
# auth.html hochladen
az storage blob upload `
  --account-name $storageAccount `
  --container-name '$web' `
  --name 'auth.html' `
  --file 'auth.html' `
  --content-type 'text/html' `
  --overwrite

# config.js hochladen
az storage blob upload `
  --account-name $storageAccount `
  --container-name '$web' `
  --name 'config.js' `
  --file 'config.js' `
  --content-type 'application/javascript' `
  --overwrite

# Optional: index.html hochladen
az storage blob upload `
  --account-name $storageAccount `
  --container-name '$web' `
  --name 'index.html' `
  --file 'index.html' `
  --content-type 'text/html' `
  --overwrite
```

### Schritt 3: Überprüfung

```powershell
# Alle Dateien im $web Container auflisten
az storage blob list `
  --account-name $storageAccount `
  --container-name '$web' `
  --query "[].{Name:name, ContentType:properties.contentType}" `
  --output table

# Static Website URL im Browser öffnen
Start-Process $staticWebsiteUrl
```

## Konfiguration

### Table Storage Tables überprüfen

```powershell
# Tables auflisten
az storage table list `
  --account-name $storageAccount `
  --query "[].name" -o tsv

# Hinweis: Tables werden automatisch beim ersten API-Call erstellt
```

### Authorization Level anpassen

**Für Production: Function Level verwenden**

```csharp
// In TokenFunctions.cs ändern:
[Function("GenerateToken")]
public async Task<HttpResponseData> GenerateToken(
    [HttpTrigger(AuthorizationLevel.Function, "post")] HttpRequestData req) // Function statt Anonymous
```

**Function Key abrufen:**

```powershell
# Host Key abrufen
az functionapp keys list `
  --name $functionAppName `
  --resource-group $resourceGroup

# In API-Calls verwenden: ?code=<function-key>
```

### Cold Start Mitigation

**Option 1: Health Ping Script (Kostenlos)**

```powershell
# health-ping.ps1 erstellen
$healthPingScript = @"
`$url = 'https://$functionAppName.azurewebsites.net/api/test/notification'
Write-Host "Starting health ping for: `$url"
while (`$true) {
    try {
        `$response = Invoke-WebRequest -Uri `$url -Method GET -TimeoutSec 10
        Write-Host "`$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Status: `$(`$response.StatusCode)"
    }
    catch {
        Write-Host "`$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Error: `$(`$_.Exception.Message)"
    }
    Start-Sleep -Seconds 300
}
"@

$healthPingScript | Out-File -FilePath "health-ping.ps1" -Encoding UTF8

# Script starten (minimiert)
Start-Process powershell -ArgumentList "-NoExit", "-File", ".\health-ping.ps1" -WindowStyle Minimized
```

**Option 2: Always On (Premium Plan, kostet mehr)**

```powershell
# Zu Premium Plan upgraden
az functionapp update `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --set alwaysOn=true
```

## Überprüfung

### Smoke Tests

```powershell
# 1. Function App Health Check
$functionAppUrl = "https://$functionAppName.azurewebsites.net"
Invoke-WebRequest -Uri "$functionAppUrl/api/test/notification" -Method GET

# 2. Token generieren
$tokenResponse = Invoke-RestMethod -Uri "$functionAppUrl/api/token/generate" -Method POST -Body (@{
    email = "test@example.com"
    id = "12345"
    entraGroupId = "group-abc"
} | ConvertTo-Json) -ContentType "application/json"

Write-Host "Token: $($tokenResponse.token)"
Write-Host "Token URL: $($tokenResponse.tokenUrl)"

# 3. Token validieren
$validateResponse = Invoke-RestMethod -Uri "$functionAppUrl/api/token/validate" -Method POST -Body (@{
    token = $tokenResponse.token
    email = "test@example.com"
} | ConvertTo-Json) -ContentType "application/json"

Write-Host "Validation: $($validateResponse.isValid)"

# 4. Static Website prüfen
Start-Process $staticWebsiteUrl
```

### Logs anzeigen

```powershell
# Live Logs streamen
func azure functionapp logstream $functionAppName

# Oder über Azure CLI
az webapp log tail --name $functionAppName --resource-group $resourceGroup
```

### Application Insights (Optional)

```powershell
# Application Insights erstellen
az monitor app-insights component create `
  --app $functionAppName-insights `
  --location $location `
  --resource-group $resourceGroup

# Instrumentation Key abrufen
$instrumentationKey = az monitor app-insights component show `
  --app $functionAppName-insights `
  --resource-group $resourceGroup `
  --query instrumentationKey -o tsv

# In Function App konfigurieren
az functionapp config appsettings set `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --settings "APPINSIGHTS_INSTRUMENTATIONKEY=$instrumentationKey"
```

## Production Checklist

### Sicherheit

- [ ] Authorization Level auf `Function` ändern (statt `Anonymous`)
- [ ] Function Keys sicher speichern (Azure Key Vault)
- [ ] CORS auf spezifische Origins beschränken (nicht `*`)
- [ ] HTTPS erzwingen (automatisch bei Azure Functions)
- [ ] Connection Strings verschlüsseln (automatisch in App Settings)

### Performance

- [ ] Cold Start Mitigation aktivieren (Health Ping oder Always On)
- [ ] Application Insights aktivieren für Monitoring
- [ ] Table Storage Partitionierung optimieren (bei großen Datenmengen)
- [ ] `TokenExpirationHours` auf sinnverten Wert setzen (24h empfohlen)

### Monitoring

- [ ] Application Insights konfigurieren
- [ ] Alerts für Fehler einrichten
- [ ] Log-Level in `host.json` anpassen (Production: Warning)
- [ ] Storage-Metriken überwachen (Requests, Latency)

### Backup & Disaster Recovery

- [ ] Table Storage Backup-Strategie festlegen
- [ ] Function App Deployment Slots einrichten (für Blue/Green)
- [ ] ARM Templates erstellen für Infrastructure as Code
- [ ] Dokumentation aktuell halten

### Compliance

- [ ] DSGVO-Konformität prüfen (Benutzer-Daten-Löschung)
- [ ] Token-Ablauf-Bereinigung implementieren (Timer-Trigger)
- [ ] Audit-Logs aktivieren (Azure Monitor)
- [ ] Datenschutz-Dokumentation erstellen

## Rollback-Strategie

### Function App Rollback

```powershell
# Deployment Slots verwenden
az functionapp deployment slot create `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --slot staging

# In Staging deployen
func azure functionapp publish $functionAppName --slot staging

# Swap nach Production
az functionapp deployment slot swap `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --slot staging

# Bei Problemen: Zurück swappen
az functionapp deployment slot swap `
  --name $functionAppName `
  --resource-group $resourceGroup `
  --slot staging `
  --target-slot production
```

### Static Website Rollback

```powershell
# Backup erstellen
$backupFolder = "backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Path $backupFolder
az storage blob download-batch `
  --account-name $storageAccount `
  --source '$web' `
  --destination $backupFolder

# Wiederherstellen
az storage blob upload-batch `
  --account-name $storageAccount `
  --destination '$web' `
  --source $backupFolder `
  --overwrite
```

## Kosten-Übersicht (ca. Werte)

### Consumption Plan (aktuelle Konfiguration)

- **Function App**: ~0,00€ (100,000 Requests + 40,000 GB/s gratis/Monat)
- **Storage Account**: ~1-5€/Monat (Standard_LRS)
- **Static Website**: Im Storage Account enthalten
- **Bandwidth**: ~0,08€/GB (ausgehend)

**Gesamt**: ~5-10€/Monat bei geringer Nutzung

### Premium Plan (mit Always On)

- **Premium Plan EP1**: ~120€/Monat
- **Storage**: ~1-5€/Monat
- **Bandwidth**: ~0,08€/GB

**Gesamt**: ~125€/Monat (keine Cold Starts)

## Troubleshooting

Siehe Hauptdokumentation `README.md` Abschnitt "Troubleshooting".

## Weitere Ressourcen

- [Azure Functions Dokumentation](https://learn.microsoft.com/azure/azure-functions/)
- [Azure Storage Static Websites](https://learn.microsoft.com/azure/storage/blobs/storage-blob-static-website)
- [Azure Table Storage Best Practices](https://learn.microsoft.com/azure/storage/tables/table-storage-design-guide)
- [Azure Functions Performance](https://learn.microsoft.com/azure/azure-functions/performance-reliability)
