// Configuration file for the application
// This file can be easily modified to change help text and other settings

window.APP_CONFIG = {
    // Help Modal Configuration
    helpContent: {
        title: "Hilfe & Informationen",
        content: `
            <p><strong>Willkommen zur Benutzer-Weiterleitung!</strong></p>
            <p>Diese Anwendung hilft Ihnen dabei, den richtigen Ansprechpartner einzuladen.</p>
            
            <h3>So funktioniert es:</h3>
            <ul>
                <li><strong>E-Mail eingeben:</strong> Geben Sie Ihre E-Mail-Adresse ein</li>
                <li><strong>Daten vervollständigen:</strong> Füllen Sie die erforderlichen Felder aus</li>
                <li><strong>Weiterleitung:</strong> Der neue Ansprechpartner wird automatisch registriert und nach Überprüfung eingeladen</li>
            </ul>
            
            <h3>Benötigen Sie weitere Hilfe?</h3>
            <p>Kontaktieren Sie unseren Support unter: <a href="mailto:support@matelio.com">support@matelio.com</a></p>
            
            <h3>Technischer Support:</h3>
            <ul>
                <li>E-Mail: <a href="mailto:tech-support@matelio.com">tech-support@matelio.com</a></li>
                <li>Telefon: +49 (0) 123 456 789</li>
                <li>Öffnungszeiten: Mo-Fr 9:00-17:00 Uhr</li>
            </ul>
        `
    },
    
    // API Configuration
    api: {
        baseUrl: 'https://func-ansprechpartner-test.azurewebsites.net/api',
        timeout: 30000 // 30 seconds (für Azure Cold Start)
    },
    
    // UI Configuration
    ui: {
        showHelpButton: true,
        autoCloseModalAfter: null, // null = manual close only, number = auto close after milliseconds
        enableKeyboardShortcuts: true
    },
    
    // Company Information
    company: {
        name: "Matelio",
        tagline: "Integrate. Collaborate. Elevate.",
        supportEmail: "support@matelio.com",
        techSupportEmail: "tech-support@matelio.com",
        phone: "+49 (0) 123 456 789"
    }
};