# Proposal: Agent Long-Term Memory System

## Problem Statement
The Hermes Agent currently lacks a structured, semantic long-term memory. While it can read/write files, it cannot perform efficient similarity searches across a large corpus of past interactions or knowledge without manual intervention or high-latency file scanning.

## Scope
Implement a "Memory Bridge" service that provides:
- **Semantic Search:** Vector-based retrieval of relevant information.
- **Persistent Storage:** Using the existing PostgreSQL instance on `green`.
- **Local LLM Integration:** Using Ollama for text embeddings.
- **NixOS Native:** Deployed as a systemd service via the `dotfiles` repository.

## Goals
- **Low Latency:** Vector search via `pgvector` should be sub-100ms.
- **Reliability:** Integrated into the NixOS lifecycle (auto-restart, dependency on Postgres/Ollama).
- **Simplicity:** Minimal dependencies in the Python runtime; no containers.

## Out of Scope
- Managing the PostgreSQL server itself (it's already managed in `dotfiles/modules/postgres.nix`).
- Managing the Ollama instance.
- Building a GUI for memory management.
