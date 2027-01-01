# Requirements: Agent Memory System

## Functional Requirements
1. **Store Memory:** The service must accept a text string and metadata, generate an embedding via Ollama, and store it in PostgreSQL.
2. **Retrieve Memory:** The service must accept a query string, generate an embedding, and return the top $K$ most similar text chunks.
3. **Metadata Support:** Each memory entry must support a JSONB field for arbitrary metadata (e.g., timestamp, source, importance).

## Technical Requirements
1. **NixOS Module:** A module in `dotfiles/modules/memory.nix` must define the `memory-bridge` systemd service.
2. **Database:** Use `pgvector` extension on the `green` PostgreSQL instance.
3. **Embedding Model:** The service must use a model provided by the local Ollama instance (default: `nomic-embed-text`).
4. **Connectivity:** The service must be able to communicate with `green` over Tailscale.

## Non-Functional Requirements
1. **Zero Containerization:** The service must run as a native Python process managed by systemd.
2. **Observability:** Systemd logs should provide clear error messages for DB or Ollama connection failures.
