# Changelog

Alle wichtigen Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

## [1.0.0] - 2024-01-XX

### Initial Release

Vollständiges Azure Email Token Authentication System mit Benutzerregistrierung.

#### Features

**Backend (Azure Functions)**
- ✅ Token-Generierung mit 256-bit Sicherheit (`GenerateToken`)
- ✅ Token-Validierung mit E-Mail-Verifikation (`ValidateToken`, `ValidateEmailToken`)
- ✅ Benutzerregistrierung mit Datenpersistenz (`SaveUserData`)
- ✅ Notification API Integration mit Retry-Logik (`TestNotification`)
- ✅ Azure Table Storage für Token und Benutzerdaten
- ✅ Konfigurierbare Token-Ablaufzeit (Standard: 24 Stunden)
- ✅ .NET 8 Isolated Worker Runtime
- ✅ Anonymous Authorization für Testing/Demo

**Frontend (Static Web App)**
- ✅ Registrierungsformular mit Microsoft Fluent UI
- ✅ Client-seitige Formular-Validierung
- ✅ Kategorie-Auswahl: Mitarbeiter, Sonstiges
- ✅ Token-Validierung beim Seitenaufruf
- ✅ Responsive Design
- ✅ Fehlermeldungen und Erfolgsfeedback
- ✅ Azure Storage Static Website Hosting

**API Testing (Bruno)**
- ✅ Vollständige API-Testsammlung für alle 5 Endpunkte
- ✅ Lokale und Produktions-Environments
- ✅ Auto-Token-Extraktion aus Responses
- ✅ Test-Assertions für Validierung
- ✅ Pre-Request und Post-Response Scripts

**Deployment & Dokumentation**
- ✅ Produktions-Deployment auf Azure (func-ansprechpartner-test)
- ✅ Umfassende README mit Schnellstart und API-Referenz
- ✅ Detailliertes DEPLOYMENT.md mit Schritt-für-Schritt Anleitung
- ✅ Troubleshooting-Guide für häufige Probleme
- ✅ Production Checklist für Sicherheit und Performance
- ✅ Cold Start Mitigation Scripts
- ✅ CORS-Konfiguration
- ✅ Git-Repository mit .gitignore

#### Deployment Targets

**Production Environment**
- Frontend: https://ansprechpartnerstore.z6.web.core.windows.net/
- Backend: https://func-ansprechpartner-test.azurewebsites.net/api
- Storage: ansprechpartnerstore (Azure Table Storage)
- Region: West Europe
- Subscription: ADN-ORBDEV01-ThinkAI

**Azure Resources**
- Resource Group: `rg-ansprechpartner-test`
- Function App: `func-ansprechpartner-test` (Consumption Plan)
- Storage Account: `ansprechpartnerstore` (Standard_LRS)
- Static Website: Enabled on $web container

#### Technical Details

**Dependencies**
- Azure.Data.Tables 12.8.3
- Microsoft.Azure.Functions.Worker 1.21.0
- Microsoft.Azure.Functions.Worker.Extensions.Http 3.1.0
- Microsoft.Azure.Functions.Worker.Sdk 1.17.0
- .NET 8.0 SDK (8.0.416)

**API Endpoints**
1. `POST /api/token/generate` - Token-Generierung
2. `POST /api/token/validate` - Token-Validierung
3. `POST /api/token/validate-email` - E-Mail-Token-Validierung
4. `POST /api/user/save` - Benutzerregistrierung
5. `GET|POST /api/test/notification` - Notification API Test

**Configuration**
- `TokenExpirationHours`: 24
- `NotificationApi__Enabled`: false
- `AuthBaseUrl`: https://ansprechpartnerstore.z6.web.core.windows.net/auth.html
- CORS: Configured for static website + wildcard (development)
- Authorization: Anonymous (für Testing)

#### Known Issues

- Cold Start bei Consumption Plan (30-60 Sekunden) - Mitigation via health-ping.ps1
- Matelio Function Apps (matelio-e88a9985-fa, matelio01-e88a9985-fa) nicht zugänglich (403 Forbidden, VNET-Restrictions)

#### Breaking Changes

Keine (Initial Release)

---

## Semantic Versioning

Dieses Projekt folgt [Semantic Versioning](https://semver.org/):

- **MAJOR**: Inkompatible API-Änderungen
- **MINOR**: Neue Features (abwärtskompatibel)
- **PATCH**: Bugfixes (abwärtskompatibel)

## Geplante Features (Roadmap)

### v1.1.0
- [ ] Timer-Trigger für automatische Token-Bereinigung
- [ ] Application Insights Integration
- [ ] E-Mail-Versand für Token-Links (Azure Communication Services)
- [ ] Admin-Dashboard für Token-Verwaltung

### v1.2.0
- [ ] Multi-Language Support (EN, DE)
- [ ] Erweiterte Kategorie-Verwaltung (konfigurierbar)
- [ ] User-Export als CSV/Excel
- [ ] Rate Limiting für API-Endpunkte

### v2.0.0
- [ ] Azure AD B2C Integration
- [ ] OAuth 2.0 / OpenID Connect Support
- [ ] Premium Plan Deployment (Always On)
- [ ] Azure API Management Integration

## Migration Guides

### Von Anonymous zu Function Authorization

1. TokenFunctions.cs ändern:
   ```csharp
   [HttpTrigger(AuthorizationLevel.Function, "post")]
   ```

2. Function Key abrufen:
   ```powershell
   az functionapp keys list --name func-ansprechpartner-test
   ```

3. Frontend config.js anpassen:
   ```javascript
   api: {
       baseUrl: 'https://func-ansprechpartner-test.azurewebsites.net/api',
       functionKey: 'your-function-key'
   }
   ```

4. API-Calls mit Key:
   ```javascript
   fetch(`${config.api.baseUrl}/token/generate?code=${config.api.functionKey}`, {...})
   ```

### Von Consumption zu Premium Plan

1. App Service Plan erstellen:
   ```powershell
   az appservice plan create --name premium-plan --sku EP1
   ```

2. Function App migrieren:
   ```powershell
   az functionapp update --plan premium-plan
   ```

3. Always On aktivieren:
   ```powershell
   az functionapp update --set alwaysOn=true
   ```

## Support & Contributing

- **Issues**: [GitHub Issues](https://github.com/your-org/Ansprechpartner_finder/issues)
- **Discussions**: [GitHub Discussions](https://github.com/your-org/Ansprechpartner_finder/discussions)
- **Documentation**: Siehe README.md und DEPLOYMENT.md
- **E-Mail**: support@matelio.com
