# Ansprechpartner Finder API - Bruno Collection

Diese Bruno Collection enthält alle API-Endpunkte für das Ansprechpartner Token Authentication System.

## 📋 Inhalte

### Token Management
- **Generate Token** - Generiert einen neuen Token mit Link
- **Validate Token** - Validiert Token und Email
- **Validate Email Token** - Email-spezifische Token-Validierung

### User Management
- **Save User Data** - Speichert Benutzerdaten nach Token-Validierung

### Testing
- **Test Notification** - Testet die Notification-API Integration

## 🚀 Verwendung

1. **Bruno öffnen**: `bruno` CLI oder Desktop App
2. **Collection laden**: Diese Collection öffnen
3. **Environment wählen**: 
   - `Local` für lokale Entwicklung (localhost:7071)
   - `Production` für Azure (func-ansprechpartner-test.azurewebsites.net)

## 🔄 Workflow

### Vollständiger Test-Workflow:
1. **Generate Token** ausführen
   - Token wird automatisch in `generatedToken` Variable gespeichert
   - Email wird in `testEmail` Variable gespeichert
   
2. **Validate Token** oder **Validate Email Token** ausführen
   - Verwendet automatisch die gespeicherten Variablen
   
3. **Save User Data** ausführen
   - Speichert die Registrierungsdaten
   - Token wird als "verwendet" markiert

## 🧪 Tests

Jeder Request enthält automatische Tests:
- Status Code Validierung
- Response Structure Checks
- Business Logic Validierung

## 📝 Environments

### Local
```
baseUrl: http://localhost:7071/api
timeout: 10000
```

### Production
```
baseUrl: https://func-ansprechpartner-test.azurewebsites.net/api
timeout: 30000
```

## 💡 Variablen

Die Collection nutzt folgende Variablen:
- `{{baseUrl}}` - API Base URL (environment-spezifisch)
- `{{timeout}}` - Request Timeout (environment-spezifisch)
- `{{generatedToken}}` - Automatisch gesetzt nach Token-Generierung
- `{{testEmail}}` - Automatisch gesetzt nach Token-Generierung

## 🔗 Frontend Integration

Der generierte Link kann direkt im Browser geöffnet werden:
```
https://ansprechpartnerstore.z6.web.core.windows.net/auth.html?token=GENERATED_TOKEN
```
