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
   Ensure your `configuration.nix` includes the `memory` module.
   
2. **Service Startup**:
   Once configured, the service will be managed by NixOS.

## Development

### Running Tests
```bash
uv run pytest
```

### Running the API Locally
```bash
export DATABASE_URL="postgresql://user:pass@localhost/db"
export OLLAMA_URL="http://localhost:11434/v1"
uv run uvicorn src.bridge:app --host 0.0.0.0 --port 8000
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
