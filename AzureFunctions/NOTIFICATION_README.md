# Notification API Integration

## Übersicht
Diese Implementierung ermöglicht es, automatisch eine externe API zu benachrichtigen, wenn neue Einträge in der Azure Table gespeichert werden.

## Konfiguration

### notification-config.json
Die Konfiguration erfolgt über die Datei `notification-config.json`:

```json
{
  "NotificationApi": {
    "Enabled": true,
    "BaseUrl": "https://colleague-api.example.com",
    "Endpoints": {
      "NewEntry": "/api/notifications/new-entry",
      "UpdateEntry": "/api/notifications/update-entry"
    },
    "Authentication": {
      "Type": "ApiKey",
      "HeaderName": "X-API-Key",
      "ApiKey": "your-api-key-here"
    },
    "Timeout": 10000,
    "RetryAttempts": 3,
    "RetryDelay": 1000
  },
  "Logging": {
    "LogNotificationCalls": true,
    "LogLevel": "Information"
  }
}
```

### Konfigurationsparameter

- **Enabled**: `true/false` - Aktiviert/deaktiviert die Notification-Funktion
- **BaseUrl**: Die Basis-URL der Kollegen-API
- **Endpoints**: Verschiedene Endpunkte für unterschiedliche Operationen
- **Authentication**: 
  - **Type**: Derzeit nur "ApiKey" unterstützt
  - **HeaderName**: HTTP-Header Name für den API-Key
  - **ApiKey**: Der tatsächliche API-Key
- **Timeout**: Timeout in Millisekunden für HTTP-Requests
- **RetryAttempts**: Anzahl der Wiederholungsversuche bei Fehlern
- **RetryDelay**: Wartezeit zwischen Wiederholungsversuchen in Millisekunden

## API-Endpunkte

### POST /api/test/notification
Testet die Notification-Konfiguration und sendet eine Test-Nachricht.

**Response:**
```json
{
  "Success": true,
  "Message": "Test notification sent successfully",
  "Configuration": {
    "Enabled": true,
    "BaseUrl": "https://colleague-api.example.com",
    "HasApiKey": true,
    "Timeout": 10000,
    "RetryAttempts": 3,
    "RetryDelay": 1000
  },
  "IsEnabled": true
}
```

## Payload-Format

Wenn ein neuer Benutzer gespeichert wird, sendet das System folgende Daten:

```json
{
  "timestamp": "2025-11-02T10:30:00Z",
  "entryType": "UserData",
  "data": {
    "tenantId": "customer-tenant-123",
    "email": "user@example.com",
    "firstName": "Max",
    "lastName": "Mustermann",
    "category": "External",
    "userEmail": "admin@company.com",
    "entraGroupId": "group-123",
    "createdAt": "2025-11-02T10:30:00Z",
    "tableKey": "user@example.com_20251102103000",
    "tokenId": "generated-token-abc123"
  },
  "source": "EmailTokenAuth"
}
```

## Implementierungsdetails

### NotificationService
- **Retry-Mechanismus**: Automatische Wiederholung bei 5xx-Fehlern
- **Error-Handling**: 4xx-Fehler werden nicht wiederholt
- **Logging**: Detaillierte Logs für Debugging
- **Non-blocking**: Notification-Fehler blockieren nicht die Hauptfunktion

### Integration
- Wird in `SaveUserData` automatisch aufgerufen
- Läuft asynchron im Hintergrund
- Fehler werden geloggt, aber nicht an den Client weitergegeben

## Anpassung für Ihren Kollegen

1. **BaseUrl anpassen**: Setzen Sie die URL der API Ihres Kollegen
2. **Endpunkte definieren**: Passen Sie die Endpunkt-Pfade an
3. **Authentication**: Konfigurieren Sie den API-Key
4. **Payload anpassen**: Falls nötig, erweitern Sie die Datenstruktur

## Lokale Entwicklung

Für lokale Tests können Sie:
1. `Enabled: false` setzen, um Notifications zu deaktivieren
2. Den Test-Endpunkt verwenden: `GET /api/test/notification`
3. Logs in der Azure Functions Console verfolgen

## Produktiv-Deployment

1. Konfiguration in Azure App Settings verschieben
2. API-Keys sicher in Azure Key Vault speichern
3. Environment-spezifische Endpunkte konfigurieren