# Azure Functions API Dokumentation
## Token-Generierung für Email-basierte Authentifizierung

### Überblick
Diese API generiert sichere Token mit zugehörigen URLs für Email-basierte Authentifizierung. Der generierte Link führt zur Benutzerregistrierung mit automatischer Token-Validierung.

---

## 🚀 **Token generieren**

### **Endpunkt**
```
POST /api/token/generate
```

### **URL (lokale Entwicklung)**
```
http://localhost:7071/api/token/generate
```

### **URL (Produktion)**
```
https://your-function-app.azurewebsites.net/api/token/generate
```

---

## 📝 **Request Format**

### **Headers**
```
Content-Type: application/json
```

### **Request Body**
```json
{
  "email": "benutzer@example.com",
  "id": "12345",
  "entraGroupId": "group-abc-123",
  "expirationHours": 24
}
```

### **Parameter**

| Parameter | Typ | Erforderlich | Beschreibung |
|-----------|-----|--------------|--------------|
| `email` | string | ✅ **Ja** | E-Mail-Adresse des Benutzers |
| `id` | string | ✅ **Ja** | Kunden-/Tenant-ID (eindeutige Mandantenkennung) |
| `entraGroupId` | string | ✅ **Ja** | Entra-Gruppenidentifikator |
| `expirationHours` | number | ❌ Nein | Token-Gültigkeit in Stunden (Standard: 24) |

---

## 📤 **Response Format**

### **Erfolgreiche Antwort (200 OK)**
```json
{
  "success": true,
  "message": "Token generated successfully",
  "link": "http://localhost:3000/auth.html?token=ABC123DEF456...",
  "expiresAt": "2025-11-03T14:30:00.000Z"
}
```

### **Fehler-Antwort (400 Bad Request)**
```json
{
  "success": false,
  "message": "Email and Tenant-ID are required"
}
```

### **Response-Felder**

| Feld | Typ | Beschreibung |
|------|-----|--------------|
| `success` | boolean | Erfolg der Operation |
| `message` | string | Statusnachricht |
| `link` | string | **Vollständige URL** für Benutzerregistrierung |
| `expiresAt` | string | Token-Ablaufzeit (ISO 8601) |

---

## 💻 **Beispiele**

### **PowerShell**
```powershell
$body = @{
    email = "max.mustermann@example.com"
    id = "TENANT_12345"
    entraGroupId = "sales-team-group"
    expirationHours = 48
} | ConvertTo-Json

$response = Invoke-RestMethod -Uri "http://localhost:7071/api/token/generate" `
                              -Method POST `
                              -ContentType "application/json" `
                              -Body $body

Write-Host "Generated Link: $($response.link)"
```

### **cURL**
```bash
curl -X POST "http://localhost:7071/api/token/generate" \
     -H "Content-Type: application/json" \
     -d '{
       "email": "max.mustermann@example.com",
       "id": "TENANT_12345", 
       "entraGroupId": "sales-team-group",
       "expirationHours": 48
     }'
```

### **JavaScript/Fetch**
```javascript
const response = await fetch('http://localhost:7071/api/token/generate', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    email: 'max.mustermann@example.com',
    id: 'TENANT_12345',
    entraGroupId: 'sales-team-group',
    expirationHours: 48
  })
});

const result = await response.json();
console.log('Generated Link:', result.link);
```

### **C# HttpClient**
```csharp
using var client = new HttpClient();

var request = new {
    email = "max.mustermann@example.com",
    id = "TENANT_12345",
    entraGroupId = "sales-team-group",
    expirationHours = 48
};

var json = JsonSerializer.Serialize(request);
var content = new StringContent(json, Encoding.UTF8, "application/json");

var response = await client.PostAsync("http://localhost:7071/api/token/generate", content);
var result = await response.Content.ReadAsStringAsync();

Console.WriteLine($"Generated Link: {result}");
```

---

## 🔄 **Workflow**

1. **Token-Generierung**: API wird mit Email, Tenant-ID und EntraGroupId aufgerufen
2. **Sicherer Token**: System generiert kryptographisch sicheren Token
3. **URL-Erstellung**: Token wird in konfigurierbare Base-URL eingebettet
4. **Link-Rückgabe**: Vollständige URL wird zurückgegeben
5. **Benutzer-Weiterleitung**: Link führt zur Registrierungsseite mit automatischer Token-Erkennung

---

## ⚙️ **Konfiguration**

### **Lokale Entwicklung (`local.settings.json`)**
```json
{
  "Values": {
    "AuthBaseUrl": "http://localhost:3000/auth.html",
    "TokenExpirationHours": "24"
  }
}
```

### **Produktion (Azure Functions App Settings)**
```
AuthBaseUrl = https://ihre-domain.com/auth.html
TokenExpirationHours = 24
```

---

## 🔒 **Sicherheit**

- **Token-Format**: Kryptographisch sicherer 256-Bit Token
- **Ablaufzeit**: Konfigurierbare Gültigkeit (Standard: 24 Stunden)
- **Einmalverwendung**: Token wird nach Nutzung invalidiert
- **Email-Bindung**: Token ist an spezifische Email-Adresse gebunden

---

## 🚨 **Fehlercodes**

| HTTP Code | Beschreibung | Lösung |
|-----------|--------------|---------|
| 400 | Ungültige Request-Daten | Email, Tenant-ID und EntraGroupId prüfen |
| 500 | Interner Server-Fehler | Logs prüfen, Azure Functions Status überprüfen |

---

## 📊 **Test-Beispiel**

```powershell
# Test mit vollständigen Daten
$testRequest = @{
    email = "test@example.com"
    id = "TENANT_001"
    entraGroupId = "test-group-id"
} | ConvertTo-Json

$result = Invoke-RestMethod -Uri "http://localhost:7071/api/token/generate" `
                            -Method POST `
                            -ContentType "application/json" `
                            -Body $testRequest

# Ausgabe: http://localhost:3000/auth.html?token=GENERATED_TOKEN
Write-Host "Test-Link: $($result.link)"
```

**Der generierte Link kann direkt im Browser geöffnet werden für die Benutzerregistrierung.**