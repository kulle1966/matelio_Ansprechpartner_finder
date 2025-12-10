# Azure Email Token Authentication System - Copilot Instructions

## Projektübersicht
Dieses Projekt implementiert ein vollständiges Azure-basiertes E-Mail-Token-Authentifizierungssystem mit folgenden Komponenten:

### Technologie-Stack
- **Azure Functions**: .NET 8 isolated worker runtime
- **Azure Table Storage**: Token-Persistierung und E-Mail-Verwaltung
- **Static Web App**: HTML/JavaScript Frontend
- **C#**: Hauptprogrammiersprache für Backend-Logic

### Projektstruktur
```
AzureFunctions/
├── Functions/
│   └── TokenFunctions.cs     # HTTP Triggers für Token-Operationen
├── Models/
│   └── TokenEntity.cs        # Table Storage Entity
├── Program.cs                # Azure Functions Host-Konfiguration
├── host.json                 # Functions Runtime-Konfiguration
├── local.settings.json       # Lokale Entwicklungseinstellungen
└── EmailTokenAuth.csproj     # Projekt-Dependencies

StaticWebApp/
└── index.html                # Frontend Interface

deployment.md                 # Azure Deployment Anweisungen
README.md                     # Projekt-Dokumentation
```

### Kernfunktionalitäten
1. **Token-Generierung**: E-Mail-basierte sichere Token-Erstellung
2. **Token-Validierung**: Überprüfung von Token-Authentizität und Ablaufzeit
3. **Automatische Bereinigung**: Timer-gesteuerte Entfernung abgelaufener Token
4. **Frontend-Interface**: Benutzerfreundliche Web-Oberfläche

### Entwicklungsrichtlinien
- Verwende dependency injection für TableServiceClient
- Implementiere robuste Fehlerbehandlung
- Halte Security Best Practices ein
- Dokumentiere API-Endpunkte klar

### Lokale Entwicklung
Die Azure Functions laufen auf `http://localhost:7071` mit folgenden Endpunkten:
- POST `/api/token/generate` - Token-Generierung
- POST `/api/token/validate` - Token-Validierung