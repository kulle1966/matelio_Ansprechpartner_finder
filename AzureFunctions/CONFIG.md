# Konfiguration - Azure Email Token Authentication

## Konfigurationsparameter

### AuthBaseUrl
- **Beschreibung**: Die Basis-URL für Token-Authentifizierung Links
- **Standardwert**: `https://ihre-domain.com/auth`
- **Beispiel**: `https://myapp.azurestaticapps.net/auth`
- **Verwendung**: Generiert Links in der Form `{AuthBaseUrl}?token={GENERATED_TOKEN}`

### TokenExpirationHours
- **Beschreibung**: Standardablaufzeit für Token in Stunden
- **Standardwert**: `24`
- **Beispiel**: `48` (für 48 Stunden)

## Konfigurationsdateien

### Lokale Entwicklung: `local.settings.json`
```json
{
  "Values": {
    "AuthBaseUrl": "http://localhost:3000/auth",
    "TokenExpirationHours": "24"
  }
}
```

### Produktion: `appsettings.json`
```json
{
  "AuthBaseUrl": "https://ihre-domain.com/auth",
  "TokenExpirationHours": "24"
}
```

### Azure Functions App Settings
Für die Produktion in Azure Functions:
- `AuthBaseUrl` = `https://ihre-domain.com/auth`
- `TokenExpirationHours` = `24`

## Verwendung

Das System generiert nun Links in folgender Form:
- **Lokal**: `http://localhost:3000/auth?token=ABC123...`
- **Produktion**: `https://ihre-domain.com/auth?token=ABC123...`

## Anpassung für verschiedene Umgebungen

1. **Development**: Setzen Sie `AuthBaseUrl` auf lokale URL
2. **Staging**: Verwenden Sie Staging-Domain URL  
3. **Production**: Konfigurieren Sie Production-Domain URL

Die URL wird automatisch aus der Konfiguration gelesen und muss nicht im Code geändert werden.