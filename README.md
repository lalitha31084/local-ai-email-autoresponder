# Local AI Email Auto-Responder

An intelligent, privacy-preserving email auto-responder that runs entirely on your local machine. Combines [n8n](https://n8n.io/) for workflow automation with [Ollama](https://ollama.ai/) for on-device LLM inference — no cloud dependencies, no API costs, full data privacy.

## Features

- **Fully Local** — All processing happens on your machine; email data never leaves your environment.
- **AI-Powered Replies** — Uses Llama 3 (8B) to generate contextually relevant, human-like responses.
- **Loop Prevention** — Automatically detects and avoids replying to its own messages.
- **Email Threading** — Replies are properly threaded (In-Reply-To / References headers).
- **Dockerized** — Simple one-command setup with Docker Compose.

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) and [Docker Compose](https://docs.docker.com/compose/install/)
- An email account with IMAP/SMTP access (app passwords recommended)
- At least 8 GB of RAM (16 GB recommended for running LLMs locally)

## Quick Start

### 1. Clone and Configure

Clone the repository and copy the environment file:

```bash
cp .env.example .env
```

Edit `.env` with your email credentials:

```env
# IMAP Configuration (incoming email)
IMAP_HOST=imap.gmail.com
IMAP_PORT=993
IMAP_USER=your-email@gmail.com
IMAP_PASSWORD=your-app-password

# SMTP Configuration (outgoing email)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=465
SMTP_USER=your-email@gmail.com
SMTP_PASSWORD=your-app-password

# Email sender address (must match SMTP_USER)
EMAIL_SMTP_USER=your-email@gmail.com
```

### 2. Start Services

```bash
docker-compose up -d --build
```

The first startup will take a few minutes as it downloads the Ollama LLM model (~4.7 GB).

### 3. Verify Services

Check that both containers are healthy:

```bash
docker-compose ps
```

Both `n8n_responder` and `ollama_responder` should show a `healthy` status.

### 4. Import the Workflow

1. Open n8n at [http://localhost:5678](http://localhost:5678)
2. Register a new account (local only, no cloud)
3. Go to **Workflows** → **Import from File**
4. Select `workflow.json` from the repository root
5. Open the imported workflow
6. Configure the **IMAP** and **SMTP** credential nodes with your email credentials
7. Click **Activate** to enable the workflow

### 5. Test It

Send an email to your configured address from a different account. Within a few minutes, you should receive an AI-generated reply.

## Architecture

```
                   ┌──────────────────────────────────────────────────┐
                   │                  n8n Workflow                    │
                   │                                                  │
  Email ─────────► │  IMAP Trigger ──► IF Node ──► HTTP Request ──► │ ────► SMTP Send ────► Reply
  Arrives          │  (Read Email)   (Loop Prevent)  (Ollama API)    │       (Send Email)
                   └──────────────────────┬───────────────────────────┘
                                          │
                                          ▼
                                  ┌──────────────┐
                                  │   Ollama      │
                                  │   llama3:8b   │
                                  └──────────────┘
```

- **IMAP Trigger** — Polls for new unread emails.
- **IF Node** — Checks sender and subject to prevent reply loops.
- **HTTP Request** — Sends the email content as a prompt to Ollama's API.
- **SMTP Send** — Delivers the AI-generated reply with proper threading headers.

## Project Structure

```
├── docker-compose.yml       # Service definitions for n8n and Ollama
├── Dockerfile.ollama        # Custom Ollama image with model pre-pull
├── ollama-entrypoint.sh     # Startup script to pull LLM model
├── workflow.json            # Exported n8n workflow
├── .env.example             # Environment variable template
├── submission.json          # Test credentials for evaluation
└── README.md                # This file
```

## Manual Model Pull

If the automatic model pull in the entrypoint fails, you can pull it manually:

```bash
docker exec ollama_responder ollama pull llama3:8b
```

## Environment Variables

| Variable | Description |
|---|---|
| `N8N_HOST` | n8n hostname |
| `N8N_PORT` | n8n web UI port |
| `N8N_PROTOCOL` | http or https |
| `WEBHOOK_URL` | Public webhook URL for n8n |
| `IMAP_HOST` | IMAP server hostname |
| `IMAP_PORT` | IMAP server port |
| `IMAP_USER` | IMAP email address |
| `IMAP_PASSWORD` | IMAP app password |
| `SMTP_HOST` | SMTP server hostname |
| `SMTP_PORT` | SMTP server port |
| `SMTP_USER` | SMTP email address |
| `SMTP_PASSWORD` | SMTP app password |
| `EMAIL_SMTP_USER` | Sender email address (must match SMTP_USER) |

## Troubleshooting

**n8n can't reach Ollama:** Ensure both containers are on the same Docker network. The HTTP request URL must use `http://ollama:11434/api/generate` (service name, not `localhost`).

**Model not found:** Run `docker exec ollama_responder ollama list` to verify the model is downloaded. The model name in the workflow must match exactly.

**Emails not being read:** Verify IMAP credentials and that the folder is set to `INBOX`. Some providers require an app-specific password.

**Infinite reply loop:** The IF node checks that the sender is not the same as `EMAIL_SMTP_USER` and that the subject doesn't start with `Re: AI Auto-Reply:`. Adjust the prefix if needed.
