# Agent Memory System

A minimalist, local-first long-term memory system for the Hermes Agent.

## Architecture
- **Storage**: PostgreSQL with `pgvector` extension.
- **Embeddings**: Ollama (local LLM).
- **Interface**: FastAPI service acting as a bridge.
- **Management**: NixOS modules via `dotfiles`.

## Requirements
- PostgreSQL with `pgvector` installed.
- Ollama running locally.
- Python 3.14+ with `uv`.

## Installation & Running

1. **NixOS Configuration**:
   import [`modules/memory.nix`](../../modules/memory.nix) and set `services.memory-bridge.enable = true`. it needs a `memory_db_password` secret and a Postgres `memory` user and database with `CREATE EXTENSION vector`.
   
2. **Service Startup**:
   Once configured, the service will be managed by NixOS.

## Development

### Locking on NixOS

`uv` downloads its own Python, which NixOS can't run. `just lock` from the repo root uses the Nix one.

### Running Tests
```bash
uv run pytest
```

### Running the API Locally
```bash
export DATABASE_URL="postgresql://user:pass@localhost/db"
export OLLAMA_URL="http://localhost:11434"
uv run uvicorn src.bridge:app --host 127.0.0.1 --port 8765
```

### Using the CLI
```bash
# Store a memory
uv run python -m src.cli store "This is an important piece of info" --meta '{"importance": "high"}'

# Query memories
uv run python -m src.cli query "important info" --top_k 3

# Check health
uv run python -m src.cli health
```

## API Endpoints
- `POST /store`: Store content and metadata.
- `POST /query`: Perform vector similarity search.
- `GET /health`: Service status.
