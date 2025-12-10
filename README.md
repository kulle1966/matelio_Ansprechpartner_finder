# Azure Email Token Authentication System

Ein vollständiges Azure-basiertes E-Mail-Token-Authentifizierungssystem mit Benutzerregistrierung und externer API-Integration.

## 🚀 Produktions-URLs

- **Frontend**: https://ansprechpartnerstore.z6.web.core.windows.net/
- **Backend API**: https://func-ansprechpartner-test.azurewebsites.net/api

## 📋 Inhaltsverzeichnis

- [Übersicht](#übersicht)
- [Architektur](#architektur)
- [Features](#features)
- [Voraussetzungen](#voraussetzungen)
- [Schnellstart](#schnellstart)
- [Deployment](#deployment)
- [Konfiguration](#konfiguration)
- [API-Referenz](#api-referenz)
- [Bruno API Testing](#bruno-api-testing)
- [Entwicklung](#entwicklung)
- [Troubleshooting](#troubleshooting)

## Übersicht

Dieses System implementiert eine sichere E-Mail-basierte Token-Authentifizierung für Benutzerregistrierung mit folgenden Hauptkomponenten:

- **Azure Functions (.NET 8)**: Serverless Backend mit 5 HTTP-Triggern
- **Azure Table Storage**: Persistente Token- und Benutzerdatenverwaltung
- **Azure Static Web App**: HTML/JavaScript Frontend mit Microsoft Fluent UI
- **Bruno API Collection**: Vollständige API-Testsammlung für alle Endpunkte

### Workflow

```
1. Token-Generierung → Generiert sicheren Link mit Token
2. E-Mail-Versand → Link wird an Benutzer gesendet
3. Link-Klick → Öffnet Registrierungsformular
4. Token-Validierung → Prüft Token-Gültigkeit
5. Formular-Ausfüllung → Benutzer gibt Daten ein
6. Daten-Speicherung → Speichert in Azure Table Storage
7. Optional: Notification → Benachrichtigt externes System
```

## Architektur

### Komponenten-Diagramm

```
┌─────────────────────────────────────────────────────────────┐
│                      Externe Systeme                         │
│  ┌──────────────┐              ┌──────────────────────┐     │
│  │ E-Mail-Token │              │ Notification API     │     │
│  │ Generator    │              │ (Optional)           │     │
│  └──────┬───────┘              └──────────▲───────────┘     │
│         │                                   │                │
└─────────┼───────────────────────────────────┼────────────────┘
          │                                   │
          ▼                                   │
┌─────────────────────────────────────────────┼────────────────┐
│              Azure Functions Backend        │                │
│  ┌──────────────────────────────────────────┼─────────────┐  │
│  │ TokenFunctions.cs                        │             │  │
│  │  • GenerateToken                         │             │  │
│  │  • ValidateToken                    NotificationService │
│  │  • ValidateEmailToken                    │             │  │
│  │  • SaveUserData  ────────────────────────┘             │  │
│  │  • TestNotification                                    │  │
│  └──────────────┬─────────────────────────────────────────┘  │
└─────────────────┼────────────────────────────────────────────┘
                  │
                  ▼
         ┌────────────────────┐
         │ Azure Table Storage│
         │  • Tokens Table    │
         │  • Users Table     │
         └────────────────────┘
                  ▲
                  │
┌─────────────────┼────────────────────────────────────────────┐
│  Static Web App (Azure Storage)                              │
│  ┌──────────────┴─────────────────────────────────────────┐  │
│  │ auth.html                                              │  │
│  │  • Token-Validierung                                   │  │
│  │  • Formular mit Validierung                            │  │
│  │  • Kategorien: Mitarbeiter, Sonstiges                  │  │
│  │  • Microsoft Fluent UI Styling                         │  │
│  └────────────────────────────────────────────────────────┘  │
│  config.js: API-Konfiguration                                │
└──────────────────────────────────────────────────────────────┘
```

### Technologie-Stack

- **Backend**: Azure Functions v4, .NET 8.0 Isolated Worker
- **Storage**: Azure Table Storage (Standard_LRS)
- **Frontend**: HTML5, JavaScript (ES6+), Microsoft Fluent UI
- **Hosting**: Azure Storage Static Website ($web container)
- **Tools**: Azure Functions Core Tools 4.5.0, Bruno API Client
- **Deployment**: Azure CLI, func CLI
- **Region**: West Europe
- **Subscription**: ADN-ORBDEV01-ThinkAI

## Features

### ✅ Token-Management
- ✅ Sichere Token-Generierung (256-bit)
- ✅ E-Mail-basierte Validierung
- ✅ Konfigurierbare Ablaufzeit (24 Stunden)
- ✅ Automatische Token-Bereinigung (nicht implementiert, kann hinzugefügt werden)

### ✅ Benutzerregistrierung
- ✅ Vollständiges Registrierungsformular (Vorname, Nachname, E-Mail, Telefon, Unternehmen)
- ✅ Kategorie-Auswahl: Mitarbeiter, Sonstiges
- ✅ Client-seitige und Server-seitige Validierung
- ✅ Speicherung in Azure Table Storage

### ✅ API-Integration
- ✅ Optionale externe Notification API
- ✅ Retry-Logik für Notification-Fehler
- ✅ Fehlgeschlagene Notifications blockieren Hauptprozess nicht

### ✅ Sicherheit
- ✅ Anonymous Authorization (für Testing/Demo)
- ✅ CORS-Konfiguration für Static Website
- ✅ Token-Validierung mit E-Mail-Verifikation
- ✅ Zeitbasierte Token-Ablauf

## Voraussetzungen

### Entwicklung
- **.NET 8 SDK** (8.0.416 oder höher)
- **Azure Functions Core Tools** (4.x)
- **Azure CLI** (für Deployment)
- **Visual Studio Code** (empfohlen)
  - Azure Functions Extension
  - C# Extension
- **Bruno** (für API-Testing, optional)

### Azure-Ressourcen
- **Azure-Abonnement** (z.B. ADN-ORBDEV01-ThinkAI)
- **Resource Group** (z.B. rg-ansprechpartner-test)
- **Storage Account** (Standard_LRS, z.B. ansprechpartnerstore)
- **Function App** (Consumption Plan, z.B. func-ansprechpartner-test)

## Schnellstart

### 1. Repository klonen

```powershell
git clone <repository-url>
cd Ansprechpartner_finder
```

### 2. Lokale Entwicklung

**Azure Functions starten:**

```powershell
cd AzureFunctions
func start --port 7071
```

**Verfügbare Endpunkte:**
- POST http://localhost:7071/api/token/generate
- POST http://localhost:7071/api/token/validate
- POST http://localhost:7071/api/token/validate-email
- POST http://localhost:7071/api/user/save
- GET/POST http://localhost:7071/api/test/notification

**Frontend lokal testen:**

```powershell
cd StaticWebApp
# Öffne index.html oder auth.html in Browser
# Oder starte lokalen Server:
python -m http.server 3000
```

### 3. Bruno API Testing verwenden

```powershell
# Bruno installieren (falls noch nicht installiert)
# https://www.usebruno.com/downloads

# Collection öffnen
cd bruno
# In Bruno: File → Open Collection → bruno-Ordner auswählen

# Environment auswählen: Local oder Production
# Requests ausführen in dieser Reihenfolge:
# 1. Token/Generate Token → Extrahiert Token automatisch
# 2. Token/Validate Token → Verwendet extrahierten Token
# 3. User/Save User Data → Speichert Benutzer
```

## Deployment

### Azure Functions deployen

```powershell
cd AzureFunctions

# Erste Bereitstellung
func azure functionapp publish func-ansprechpartner-test

# Mit spezifischer .NET-Version
func azure functionapp publish func-ansprechpartner-test --dotnet-version 8.0
```

### Static Web App deployen

```powershell
cd StaticWebApp

# auth.html hochladen
az storage blob upload `
  --account-name ansprechpartnerstore `
  --container-name '$web' `
  --name 'auth.html' `
  --file 'auth.html' `
  --content-type 'text/html' `
  --overwrite

# config.js hochladen
az storage blob upload `
  --account-name ansprechpartnerstore `
  --container-name '$web' `
  --name 'config.js' `
  --file 'config.js' `
  --content-type 'application/javascript' `
  --overwrite
```

### Cold Start Mitigation (Optional)

Consumption Plan hat 30-60 Sekunden Cold Start. Für bessere Performance:

**Option 1: Health Ping Script**

```powershell
# Startet PowerShell-Script für regelmäßige Pings
cd AzureAKS-vLLM\scripts
Start-Process powershell -ArgumentList "-NoExit", "-File", ".\health-ping.ps1" -WindowStyle Minimized
```

**Option 2: Upgrade zu Premium Plan**

```powershell
az functionapp update `
  --name func-ansprechpartner-test `
  --resource-group rg-ansprechpartner-test `
  --set alwaysOn=true
```

## Konfiguration

### Azure Function App Settings

Setze folgende Application Settings in der Function App:

```json
{
  "TableStorageConnectionString": "DefaultEndpointsProtocol=https;AccountName=ansprechpartnerstore;AccountKey=<KEY>;EndpointSuffix=core.windows.net",
  "TokenExpirationHours": "24",
  "AuthBaseUrl": "https://ansprechpartnerstore.z6.web.core.windows.net/auth.html",
  "NotificationApi__BaseUrl": "https://your-api.com",
  "NotificationApi__Enabled": "false",
  "NotificationApi__ApiKey": "your-api-key"
}
```

**Über Azure CLI setzen:**

```powershell
az functionapp config appsettings set `
  --name func-ansprechpartner-test `
  --resource-group rg-ansprechpartner-test `
  --settings "TokenExpirationHours=24" "AuthBaseUrl=https://ansprechpartnerstore.z6.web.core.windows.net/auth.html"
```

### CORS konfigurieren

```powershell
az functionapp cors add `
  --name func-ansprechpartner-test `
  --resource-group rg-ansprechpartner-test `
  --allowed-origins "https://ansprechpartnerstore.z6.web.core.windows.net"
```

### Frontend-Konfiguration

Passe `StaticWebApp/config.js` an:

```javascript
const config = {
    api: {
        baseUrl: 'https://func-ansprechpartner-test.azurewebsites.net/api',
        timeout: 30000 // 30 Sekunden für Cold Start
    },
    company: {
        name: 'Matelio',
        supportEmail: 'support@matelio.com'
    }
};
```

## API-Referenz

### 1. Generate Token

**Endpunkt:** `POST /api/token/generate`

**Request Body:**
```json
{
  "email": "user@example.com",
  "id": "12345",
  "entraGroupId": "group-abc-123"
}
```

**Response (200 OK):**
```json
{
  "success": true,
  "token": "a1b2c3d4e5f6...",
  "tokenUrl": "https://ansprechpartnerstore.z6.web.core.windows.net/auth.html?token=a1b2c3d4e5f6...",
  "expiresAt": "2024-01-15T14:30:00Z",
  "message": "Token erfolgreich generiert"
}
```

**Fehler (400 Bad Request):**
```json
{
  "success": false,
  "message": "E-Mail-Adresse ist erforderlich"
}
```

### 2. Validate Token

**Endpunkt:** `POST /api/token/validate`

**Request Body:**
```json
{
  "token": "a1b2c3d4e5f6...",
  "email": "user@example.com"
}
```

**Response (200 OK):**
```json
{
  "isValid": true,
  "message": "Token ist gültig",
  "email": "user@example.com",
  "id": "12345",
  "entraGroupId": "group-abc-123"
}
```

**Fehler (400 Bad Request):**
```json
{
  "isValid": false,
  "message": "Token oder E-Mail ungültig"
}
```

### 3. Validate Email Token

**Endpunkt:** `POST /api/token/validate-email`

**Request Body:**
```json
{
  "email": "user@example.com",
  "token": "a1b2c3d4e5f6..."
}
```

**Response:** Identisch zu Validate Token

### 4. Save User Data

**Endpunkt:** `POST /api/user/save`

**Request Body:**
```json
{
  "token": "a1b2c3d4e5f6...",
  "email": "user@example.com",
  "firstName": "Max",
  "lastName": "Mustermann",
  "phone": "+49 123 456789",
  "company": "Matelio GmbH",
  "category": "Mitarbeiter",
  "id": "12345",
  "entraGroupId": "group-abc-123"
}
```

**Response (200 OK):**
```json
{
  "success": true,
  "message": "Daten erfolgreich gespeichert",
  "notificationSent": false
}
```

**Fehler (400 Bad Request):**
```json
{
  "success": false,
  "message": "Token ist ungültig oder abgelaufen"
}
```

### 5. Test Notification

**Endpunkt:** `GET /api/test/notification` oder `POST /api/test/notification`

**Request Body (POST):**
```json
{
  "email": "test@example.com",
  "firstName": "Test",
  "lastName": "User"
}
```

**Response (200 OK):**
```json
{
  "success": true,
  "message": "Notification API test completed",
  "notificationSent": false,
  "details": "Notification API is disabled in configuration"
}
```

## Bruno API Testing

### Collection-Struktur

```
bruno/
├── bruno.json                          # Collection-Metadaten
├── environments/
│   ├── Local.bru                       # Lokale Umgebung (localhost:7071)
│   └── Production.bru                  # Produktions-Umgebung (func-ansprechpartner-test)
├── Token/
│   ├── Generate Token.bru              # Token generieren + Auto-Extraktion
│   ├── Validate Token.bru              # Token validieren
│   └── Validate Email Token.bru        # E-Mail + Token validieren
├── User/
│   └── Save User Data.bru              # Benutzer speichern
├── Testing/
│   └── Test Notification.bru           # Notification API testen
└── README.md                           # Bruno-Dokumentation
```

### Features

- ✅ **Auto-Token-Extraktion**: Generate Token speichert Token automatisch in Variable
- ✅ **Environment-Support**: Wechsel zwischen Local und Production
- ✅ **Test-Assertions**: Status-Code und Response-Validierung
- ✅ **Pre-Request Scripts**: Dynamische Test-Daten
- ✅ **Post-Response Scripts**: Token-Extraktion und Logging

### Verwendung

1. **Collection öffnen**: Bruno → File → Open Collection → `bruno`-Ordner
2. **Environment wählen**: Dropdown oben rechts → `Local` oder `Production`
3. **Workflow testen**:
   - `Token/Generate Token` ausführen → Token wird in Variable gespeichert
   - `Token/Validate Token` ausführen → Verwendet gespeicherten Token
   - `User/Save User Data` ausführen → Speichert Benutzer mit Token

## Entwicklung

### Projektstruktur

```
Ansprechpartner_finder/
├── AzureFunctions/
│   ├── Functions/
│   │   └── TokenFunctions.cs           # Alle HTTP-Trigger
│   ├── Models/
│   │   ├── TokenEntity.cs              # Table Storage Entity für Tokens
│   │   └── UserEntity.cs               # Table Storage Entity für Benutzer
│   ├── Services/
│   │   └── NotificationService.cs      # Externe API-Integration
│   ├── Program.cs                      # DI-Konfiguration
│   ├── host.json                       # Functions Runtime-Config
│   ├── local.settings.json             # Lokale Umgebungsvariablen
│   ├── global.json                     # .NET SDK-Version
│   └── EmailTokenAuth.csproj           # Projekt-Dependencies
├── StaticWebApp/
│   ├── auth.html                       # Registrierungsformular
│   ├── config.js                       # API-Konfiguration
│   └── index.html                      # Landing Page (optional)
├── bruno/                              # Bruno API Collection
├── .github/
│   └── copilot-instructions.md         # GitHub Copilot Kontext
├── deployment.md                       # Azure Deployment-Anleitung
└── README.md                           # Diese Datei
```

### Wichtige Dateien

**AzureFunctions/Functions/TokenFunctions.cs:**
- Zeile 35: `GenerateToken` - Token-Generierung mit 256-bit Sicherheit
- Zeile 107: `ValidateToken` - Token-Validierung mit E-Mail-Verifikation
- Zeile 235: `ValidateEmailToken` - Alternative Validierung
- Zeile 290: `SaveUserData` - Benutzerregistrierung mit Notification
- Zeile 404: `TestNotification` - Notification API Testing

**AzureFunctions/Services/NotificationService.cs:**
- Optionaler Service für externe API-Benachrichtigungen
- Retry-Logik: 3 Versuche mit exponentiellem Backoff
- Fehler blockieren Hauptprozess nicht

**StaticWebApp/auth.html:**
- Zeilen 483-493: Kategorie-Pickliste (Mitarbeiter, Sonstiges)
- Zeilen 200-250: Token-Validierung beim Seitenaufruf
- Zeilen 300-400: Formular-Validierung und Submission

### Lokale Entwicklung mit Azurite

```powershell
# Azurite installieren
npm install -g azurite

# Azurite starten
azurite --location c:\azurite --debug c:\azurite\debug.log

# In local.settings.json verwenden
"TableStorageConnectionString": "UseDevelopmentStorage=true"
```

### Debugging in VS Code

**.vscode/launch.json:**

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Attach to .NET Functions",
      "type": "coreclr",
      "request": "attach",
      "processId": "${command:azureFunctions.pickProcess}"
    }
  ]
}
```

### NuGet-Pakete

```xml
<PackageReference Include="Azure.Data.Tables" Version="12.8.3" />
<PackageReference Include="Microsoft.Azure.Functions.Worker" Version="1.21.0" />
<PackageReference Include="Microsoft.Azure.Functions.Worker.Extensions.Http" Version="3.1.0" />
<PackageReference Include="Microsoft.Azure.Functions.Worker.Sdk" Version="1.17.0" />
```

## Troubleshooting

### Problem: Cold Start (30-60 Sekunden Verzögerung)

**Ursache:** Consumption Plan lädt Function App bei Inaktivität herunter

**Lösung 1: Health Ping**
```powershell
cd AzureAKS-vLLM\scripts
Start-Process powershell -ArgumentList "-NoExit", "-File", ".\health-ping.ps1" -WindowStyle Minimized
```

**Lösung 2: Timeout erhöhen**
```javascript
// config.js
api: { timeout: 30000 } // 30 Sekunden
```

**Lösung 3: Premium Plan** (kostet mehr)
```powershell
az functionapp update --name func-ansprechpartner-test --set alwaysOn=true
```

### Problem: CORS-Fehler im Browser

**Symptom:** `Access-Control-Allow-Origin` Fehler in Console

**Lösung:**
```powershell
# CORS für Static Website hinzufügen
az functionapp cors add `
  --name func-ansprechpartner-test `
  --resource-group rg-ansprechpartner-test `
  --allowed-origins "https://ansprechpartnerstore.z6.web.core.windows.net"

# Oder Wildcard für Testing
az functionapp cors add --name func-ansprechpartner-test --allowed-origins "*"
```

### Problem: 403 Forbidden bei Function App

**Ursache:** VNET-Integration, Private Endpoints, oder IP-Restrictions

**Diagnose:**
```powershell
# Function App-Konfiguration prüfen
az functionapp show --name func-ansprechpartner-test --query "{vnet:virtualNetworkSubnetId, privateEndpoints:privateEndpointConnections}"

# Netzwerk-Einstellungen prüfen
az functionapp config access-restriction show --name func-ansprechpartner-test
```

**Lösung:** Verwende Function App ohne VNET-Restrictions (z.B. func-ansprechpartner-test)

### Problem: Token-Validierung schlägt fehl

**Symptom:** "Token ist ungültig oder abgelaufen"

**Diagnose:**
1. Token-Ablaufzeit prüfen (Standard: 24 Stunden)
2. E-Mail-Übereinstimmung prüfen
3. Table Storage prüfen:

```powershell
# Token in Storage prüfen
az storage entity show `
  --account-name ansprechpartnerstore `
  --table-name tokens `
  --partition-key "TokenPartition" `
  --row-key "<token>"
```

**Lösung:**
- Neuen Token generieren
- `TokenExpirationHours` in App Settings erhöhen
- E-Mail-Adresse korrekt schreiben (case-sensitive)

### Problem: Notification API schlägt fehl

**Symptom:** Benutzer wird gespeichert, aber Notification-Fehler

**Verhalten:** Notification-Fehler blockieren Hauptprozess NICHT

**Diagnose:**
```powershell
# Logs prüfen
func azure functionapp logstream func-ansprechpartner-test
```

**Lösung:**
- Notification API deaktivieren: `NotificationApi__Enabled = false`
- API-Key prüfen: `NotificationApi__ApiKey`
- Base-URL prüfen: `NotificationApi__BaseUrl`

### Problem: Deployment schlägt fehl

**Symptom:** `func azure functionapp publish` Fehler

**Lösung 1: .NET-Version erzwingen**
```powershell
# global.json erstellen
@"
{
  "sdk": {
    "version": "8.0.416",
    "rollForward": "latestFeature"
  }
}
"@ | Out-File -FilePath "global.json" -Encoding UTF8

func azure functionapp publish func-ansprechpartner-test --dotnet-version 8.0
```

**Lösung 2: Manuell deployen**
```powershell
# Projekt builden
dotnet publish -c Release -o ./publish

# ZIP erstellen
Compress-Archive -Path ./publish/* -DestinationPath deploy.zip -Force

# ZIP hochladen
az functionapp deployment source config-zip `
  --name func-ansprechpartner-test `
  --resource-group rg-ansprechpartner-test `
  --src deploy.zip
```

### Problem: Static Website zeigt 404

**Ursache:** Blob nicht korrekt hochgeladen oder $web Container nicht aktiviert

**Lösung:**
```powershell
# Static Website aktivieren
az storage blob service-properties update `
  --account-name ansprechpartnerstore `
  --static-website --index-document index.html

# Datei erneut hochladen
az storage blob upload `
  --account-name ansprechpartnerstore `
  --container-name '$web' `
  --name 'auth.html' `
  --file 'auth.html' `
  --overwrite

# URL prüfen
az storage account show `
  --name ansprechpartnerstore `
  --query "primaryEndpoints.web" -o tsv
```

## Lizenz

Dieses Projekt ist proprietär und für interne Nutzung bei Matelio bestimmt.

## Support

Bei Fragen oder Problemen:
- **E-Mail**: support@matelio.com
- **Documentation**: Siehe `deployment.md` und `bruno/README.md`
- **GitHub Issues**: (Nach Veröffentlichung verfügbar)