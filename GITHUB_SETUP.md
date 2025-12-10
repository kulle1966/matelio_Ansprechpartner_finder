# GitHub Repository Setup Guide

Anleitung zum Veröffentlichen des Ansprechpartner_finder Projekts auf GitHub.

## Voraussetzungen

- Git installiert und konfiguriert
- GitHub Account
- Git Credentials konfiguriert oder SSH Key eingerichtet

## Schritt 1: Git-Konfiguration (falls noch nicht geschehen)

```powershell
# Git User konfigurieren
git config --global user.name "Dein Name"
git config --global user.email "deine-email@matelio.com"

# Aktuelle Konfiguration prüfen
git config --list
```

## Schritt 2: Commit-Autor korrigieren (falls nötig)

```powershell
# Falls der initiale Commit mit falscher E-Mail erstellt wurde
git commit --amend --reset-author
```

## Schritt 3: GitHub Repository erstellen

### Option A: Über GitHub Web Interface

1. Gehe zu https://github.com/
2. Klicke auf **"New Repository"** (grüner Button oben rechts)
3. Repository-Einstellungen:
   - **Repository Name**: `Ansprechpartner_finder` oder `azure-email-token-auth`
   - **Description**: "Azure-basiertes E-Mail-Token-Authentifizierungssystem mit Benutzerregistrierung"
   - **Visibility**: 
     - **Private** (empfohlen für interne Projekte)
     - **Public** (nur wenn Open Source gewünscht)
   - **Initialize repository**: ❌ NICHT ankreuzen (wir haben bereits ein lokales Repository)
4. Klicke auf **"Create Repository"**

### Option B: Mit GitHub CLI (gh)

```powershell
# GitHub CLI installieren (falls noch nicht vorhanden)
winget install GitHub.cli

# Authentifizieren
gh auth login

# Private Repository erstellen
gh repo create Ansprechpartner_finder --private --source=. --remote=origin --push

# Oder Public Repository
gh repo create Ansprechpartner_finder --public --source=. --remote=origin --push
```

## Schritt 4: Remote Repository hinzufügen (Option A)

```powershell
# Im Projektverzeichnis
cd C:\DEV\Ansprechpartner_finder

# GitHub Repository URL ersetzen mit deiner tatsächlichen URL
git remote add origin https://github.com/your-username/Ansprechpartner_finder.git

# Oder mit SSH (empfohlen):
git remote add origin git@github.com:your-username/Ansprechpartner_finder.git

# Remote prüfen
git remote -v
```

## Schritt 5: Push zu GitHub

```powershell
# Main branch als Default setzen (falls noch 'master')
git branch -M main

# Ersten Push mit upstream
git push -u origin main
```

### Bei SSH-Problemen

```powershell
# SSH Key erstellen (falls noch nicht vorhanden)
ssh-keygen -t ed25519 -C "deine-email@matelio.com"

# SSH Key zum SSH Agent hinzufügen
Start-Service ssh-agent
ssh-add ~\.ssh\id_ed25519

# Public Key anzeigen und zu GitHub hinzufügen
Get-Content ~\.ssh\id_ed25519.pub
# Kopiere den Output und füge ihn zu GitHub hinzu:
# GitHub → Settings → SSH and GPG keys → New SSH key
```

### Bei HTTPS Authentication

```powershell
# Credential Helper aktivieren
git config --global credential.helper manager

# Beim ersten Push wird nach GitHub Credentials gefragt
# Verwende Personal Access Token statt Passwort
```

## Schritt 6: GitHub Personal Access Token erstellen (HTTPS)

Falls du HTTPS verwendest und nach Passwort gefragt wirst:

1. Gehe zu GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic)
2. Klicke "Generate new token (classic)"
3. Scope auswählen:
   - ✅ `repo` (Full control of private repositories)
   - ✅ `workflow` (Update GitHub Action workflows)
4. Token generieren und sicher speichern
5. Beim Git Push Token als Passwort verwenden

## Schritt 7: Repository-Einstellungen (GitHub Web)

### Secrets für GitHub Actions (optional)

Falls du später CI/CD hinzufügen möchtest:

1. Repository → Settings → Secrets and variables → Actions
2. Klicke "New repository secret"
3. Füge folgende Secrets hinzu:
   - `AZURE_SUBSCRIPTION_ID`
   - `AZURE_FUNCTION_APP_NAME`
   - `AZURE_STORAGE_ACCOUNT_NAME`
   - `AZURE_CREDENTIALS` (Service Principal JSON)

### Branch Protection Rules (empfohlen für Teams)

1. Repository → Settings → Branches
2. Klicke "Add branch protection rule"
3. Branch name pattern: `main`
4. Aktiviere:
   - ✅ Require pull request reviews before merging
   - ✅ Require status checks to pass before merging
   - ✅ Require branches to be up to date before merging

## Schritt 8: Repository-Dateien prüfen

### README Badge hinzufügen (optional)

Füge oben in `README.md` Badges hinzu:

```markdown
# Azure Email Token Authentication System

![Azure](https://img.shields.io/badge/Azure-Functions-blue)
![.NET](https://img.shields.io/badge/.NET-8.0-purple)
![License](https://img.shields.io/badge/license-Proprietary-red)
![Status](https://img.shields.io/badge/status-Production-green)

[Rest der README...]
```

### Commit und Push der Änderungen

```powershell
git add README.md
git commit -m "docs: Add status badges to README"
git push
```

## Schritt 9: Sensitive Daten prüfen

Stelle sicher, dass keine sensitiven Daten im Repository sind:

```powershell
# Prüfe ob .gitignore korrekt ist
Get-Content .gitignore

# Prüfe staged Dateien
git ls-files

# Wichtig: Diese Dateien dürfen NICHT committet werden:
# - local.settings.json
# - Connection Strings
# - API Keys
# - Passwords
```

### Falls versehentlich committed

```powershell
# Datei aus Git History entfernen (VORSICHT!)
git filter-branch --force --index-filter `
  "git rm --cached --ignore-unmatch AzureFunctions/local.settings.json" `
  --prune-empty --tag-name-filter cat -- --all

# Force push (nur wenn noch nicht mit Team geteilt!)
git push origin --force --all
```

## Schritt 10: Collaboration Setup (für Teams)

### Team-Mitglieder hinzufügen

1. Repository → Settings → Collaborators
2. Klicke "Add people"
3. Suche nach GitHub Username oder E-Mail
4. Wähle Permission Level:
   - **Read**: Nur lesen und clonen
   - **Triage**: Read + Issue Management
   - **Write**: Read + Triage + Push
   - **Maintain**: Write + Repository Settings
   - **Admin**: Full access

### Branching Strategy festlegen

**GitFlow (empfohlen für größere Teams):**

```
main          → Production
  ↓ merge
develop       → Integration branch
  ↓ branch
feature/*     → Feature branches
hotfix/*      → Critical fixes
release/*     → Release preparation
```

**GitHub Flow (einfacher, empfohlen für kleine Teams):**

```
main          → Production (protected)
  ↓ branch
feature/*     → Feature branches
```

**Beispiel-Workflow:**

```powershell
# Feature branch erstellen
git checkout -b feature/add-email-sending
git push -u origin feature/add-email-sending

# Nach Entwicklung: Pull Request auf GitHub erstellen
# Nach Review: Merge in main
```

## Schritt 11: GitHub Actions CI/CD (optional)

Erstelle `.github/workflows/azure-deploy.yml`:

```yaml
name: Deploy to Azure

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  deploy-functions:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup .NET
        uses: actions/setup-dotnet@v3
        with:
          dotnet-version: '8.0.x'
      
      - name: Build Function App
        run: |
          cd AzureFunctions
          dotnet build --configuration Release
      
      - name: Deploy to Azure Functions
        uses: Azure/functions-action@v1
        with:
          app-name: ${{ secrets.AZURE_FUNCTION_APP_NAME }}
          package: './AzureFunctions'
          publish-profile: ${{ secrets.AZURE_FUNCTIONAPP_PUBLISH_PROFILE }}
  
  deploy-static-web:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Upload to Azure Storage
        run: |
          az storage blob upload-batch \
            --account-name ${{ secrets.AZURE_STORAGE_ACCOUNT_NAME }} \
            --destination '$web' \
            --source './StaticWebApp' \
            --overwrite
```

## Schritt 12: Repository klonen (für Team-Mitglieder)

Team-Mitglieder können das Repository klonen:

```powershell
# Mit HTTPS
git clone https://github.com/your-username/Ansprechpartner_finder.git
cd Ansprechpartner_finder

# Mit SSH
git clone git@github.com:your-username/Ansprechpartner_finder.git
cd Ansprechpartner_finder

# Dependencies installieren
cd AzureFunctions
dotnet restore

# Lokale Entwicklung starten
func start
```

## Schritt 13: License hinzufügen (optional)

Erstelle `LICENSE` Datei im Root:

**Für proprietäre Software:**

```
Copyright (c) 2024 Matelio GmbH

All rights reserved.

This software is proprietary and confidential. Unauthorized copying,
distribution, or use of this software, via any medium, is strictly prohibited.
```

**Für Open Source (z.B. MIT):**

```
MIT License

Copyright (c) 2024 Matelio GmbH

Permission is hereby granted, free of charge, to any person obtaining a copy...
```

Commit und push:

```powershell
git add LICENSE
git commit -m "docs: Add license file"
git push
```

## Troubleshooting

### Problem: "Permission denied (publickey)"

**Lösung:**

```powershell
# SSH Key zu GitHub hinzufügen
Get-Content ~\.ssh\id_ed25519.pub
# Zu GitHub hochladen: Settings → SSH Keys
```

### Problem: "Updates were rejected"

**Lösung:**

```powershell
# Remote changes pullen
git pull origin main --rebase

# Konflikte lösen (falls vorhanden)
git rebase --continue

# Erneut pushen
git push
```

### Problem: "fatal: refusing to merge unrelated histories"

**Lösung:**

```powershell
git pull origin main --allow-unrelated-histories
```

### Problem: Large File Warning

**Lösung:**

```powershell
# Git LFS installieren
git lfs install

# Große Dateien tracken
git lfs track "*.zip"
git add .gitattributes
git commit -m "Add Git LFS tracking"
```

## Best Practices

1. ✅ **Commit Messages**: Verwende [Conventional Commits](https://www.conventionalcommits.org/)
   ```
   feat: Add email notification feature
   fix: Resolve token expiration bug
   docs: Update API documentation
   chore: Update dependencies
   ```

2. ✅ **Branch Naming**:
   ```
   feature/add-feature-name
   bugfix/fix-issue-123
   hotfix/critical-security-patch
   docs/update-readme
   ```

3. ✅ **Pull Requests**: 
   - Beschreibe Änderungen klar
   - Verlinke relevante Issues
   - Screenshots für UI-Änderungen
   - Tests durchgeführt bestätigen

4. ✅ **Code Reviews**:
   - Mindestens 1 Approval vor Merge
   - Prüfe auf sensitive Daten
   - Teste lokal vor Approval

5. ✅ **Versioning**:
   - Verwende Git Tags für Releases
   ```powershell
   git tag -a v1.0.0 -m "Initial release"
   git push origin v1.0.0
   ```

## Nächste Schritte

Nach erfolgreichem Push zu GitHub:

1. ✅ README auf GitHub prüfen (wird automatisch angezeigt)
2. ✅ Repository Beschreibung und Topics hinzufügen
3. ✅ GitHub Actions einrichten (optional)
4. ✅ Wiki erstellen für erweiterte Dokumentation (optional)
5. ✅ GitHub Projects für Issue Tracking erstellen (optional)
6. ✅ Team-Mitglieder einladen
7. ✅ Branch Protection Rules aktivieren

## Hilfreiche Links

- [GitHub Docs](https://docs.github.com/)
- [Git Cheat Sheet](https://training.github.com/downloads/github-git-cheat-sheet/)
- [Conventional Commits](https://www.conventionalcommits.org/)
- [GitHub Actions Docs](https://docs.github.com/en/actions)
- [Git Best Practices](https://github.com/trein/dev-best-practices/wiki/Git-Commit-Best-Practices)
