# Synotix n8n-Workflows

Sammlung von n8n-Automatisierungs-Workflows für KI-gestützte Geschäftsprozesse —
entwickelt von [Synotix](https://synotix.de), einer KI-Agentur für den deutschen
Mittelstand.

> ⚠️ **Hinweis:** Alle Beispiel-Eingaben in diesen Workflows (Namen, Firmen,
> E-Mails, Lead-Anfragen) sind **frei erfunden** und dienen nur zu Demo-/Testzwecken.
> Es handelt sich **nicht** um echte Kunden- oder Personendaten.

## Inhalt

### Einzelne Workflows
| Datei | Funktion |
|-------|----------|
| `synotix-lead-qualifier.json` | Automatische Lead-Bewertung und CRM-Routing |
| `email_analyzer_workflow.json` | E-Mail-Analyse (OpenAI) |
| `email-analyzer-gemini-v3.json` | E-Mail-Analyse (Google Gemini) |

### Enterprise-System (`Infrastruktur/`)
Modulares 5-Workflow-System für Industriekunden nach dem 3-Säulen-Prinzip:

```
SharePoint / SQL / Netzlaufwerke
        ↓
01 Data Pipeline (Ingestion → Pinecone Vector Store)
        ↓
02 Central Intelligence Router (Webhook → 5 Kategorien)
     ↓                   ↓
03 RAG System       04 Security & Compliance (DSGVO, Audit Trail)
        ↓
05 Multi-Output Distribution (Dashboard, Slack, ERP, E-Mail)
```

| Datei | Beschreibung |
|-------|--------------|
| `01_Data_Pipeline_Ingestion.json` | Stündlicher Trigger, Deduplizierung, Pinecone |
| `02_Central_Intelligence_Router.json` | AI-Router: ERP / Docs / Markt / Produktion / Knowledge |
| `03_Knowledge_Retrieval_RAG.json` | Vector Search + LLM-Antworten + Query History |
| `04_Security_Logging_Compliance.json` | Prompt-Injection-Detection, DSGVO-Checks, SIEM |
| `05_Multi_Output_Distribution.json` | 6+ Output-Kanäle inkl. ERP-REST und Archivierung |
| `SQL_SCHEMA.sql` | Tabellen für `audit_trail`, `rag_query_history`, `knowledge_archive` |

## Setup

1. Workflows in n8n importieren (Import from File).
2. `CONFIG_GLOBAL_VARIABLES.env.example` zu `CONFIG_GLOBAL_VARIABLES.env` kopieren
   und mit echten Werten füllen (die echte Datei ist gitignored).
3. Credentials in n8n hinterlegen (OpenAI, Pinecone, SharePoint, SQL, Slack, SMTP).
4. Webhook-URLs nach dem Import anpassen.

**Benötigte Credentials:** OpenAI · Pinecone · SharePoint OAuth2 · Microsoft SQL ·
Slack · SMTP · SIEM

## Sicherheit

- Echte Keys/Secrets gehören ausschließlich in `CONFIG_*.env` (gitignored).
- Niemals Credentials direkt in die Workflow-JSONs schreiben.

---
© Synotix · Lokale KI, deutsche Server, Open-Source-Stack
