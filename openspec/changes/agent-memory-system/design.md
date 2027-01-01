# Design: Memory Bridge Architecture

## High-Level Component Diagram
[Agent] <--> [Memory Bridge (Python Service)] <--> [Ollama (Embeddings)]
                                     |
                                     +--> [PostgreSQL (pgvector)]

## Software Stack
- **Language:** Python 3.11+ (via Nix)
- **DB Driver:** `psycopg[binary]`
- **HTTP Client:** `httpx` (for Ollama API)
- **NixOS:** Systemd service with `environmentFiles` for secrets.

## Data Schema (PostgreSQL)
```sql
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS agent_memories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    content TEXT NOT NULL,
    embedding vector(768), -- Matches nomic-embed-text dim
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX ON agent_memories USING ivfflat (embedding vector_cosine_ops);
```

## Service Lifecycle
1. **Start:** Systemd starts the service after `postgresql.service` and `ollama.service` (or networking).
2. **Config:** Uses `sops` secrets for `GREEN_DB_URL`.
3. **Shutdown:** Graceful termination via SIGTERM.
