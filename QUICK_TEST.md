# 🧪 Schnell-Test Anleitung

## Voraussetzungen
1. Azure Functions laufen auf `http://localhost:7071`
2. Webserver läuft auf `http://localhost:3000` (optional für Tests)

## Test-Schritte

### 1. Token generieren
```powershell
$body = '{"email":"test@example.com","id":"12345","entraGroupId":"test-group"}'
$response = Invoke-RestMethod -Uri "http://localhost:7071/api/token/generate" -Method POST -ContentType "application/json" -Body $body
Write-Host "Link: $($response.link)"
```

### 2. Generierten Link kopieren und öffnen
- Der Link hat das Format: `http://localhost:3000/auth.html?token=ABC123...`
- Link in Browser öffnen

### 3. Registrierung testen
1. **Email eingeben**: `test@example.com` (gleiche wie bei Generierung)
2. **"E-Mail Validieren"** klicken
3. **Benutzerformular ausfüllen**:
   - Vorname: Max
   - Nachname: Mustermann  
   - Kategorie: Partner
   - Email: max.mustermann@example.com
4. **"Daten Speichern"** klicken

### 4. Erfolg prüfen
✅ "Daten erfolgreich gespeichert!" sollte angezeigt werden

## Schnell-Test PowerShell (alles in einem)
```powershell
# Token generieren
$body = '{"email":"test@example.com","id":"12345","entraGroupId":"test-group"}'
$response = Invoke-RestMethod -Uri "http://localhost:7071/api/token/generate" -Method POST -ContentType "application/json" -Body $body

# Link anzeigen und in Zwischenablage kopieren
Write-Host "Generierter Link:" -ForegroundColor Green
Write-Host $response.link -ForegroundColor Yellow
$response.link | Set-Clipboard
Write-Host "Link wurde in Zwischenablage kopiert!" -ForegroundColor Green

# Browser öffnen (optional)
Start-Process $response.link
```