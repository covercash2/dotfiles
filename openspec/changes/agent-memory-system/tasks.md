# Implementation Tasks

- [ ] **Phase 1: Specification & Setup**
    - [ ] Create OpenSpec directory structure.
    - [ ] Write `proposal.md`, `specs/requirements.md`, `design.md`, and `tasks.md`.
    - [ ] Create `feat/agent-memory` bookmark in `dotfiles`.

- [ ] **Phase 2: Infrastructure (NixOS)**
    - [ ] Update `dotfiles/modules/postgres.nix` to enable `pgvector`.
    - [ ] Create `dotfiles/modules/memory.nix` (service definition).
    - [ ] Configure `sops` template for memory service secrets.

- [ ] **Phase 3: Implementation (Python)**
    - [ ] Implement core `MemoryBridge` class (Embed, Store, Query).
    - [ ] Implement minimal REST/JSON-RPC server.
    - [ ] Add error handling for connectivity issues.

- [ ] **Phase 4: Verification**
    - [ ] Deploy to `green` (or local test).
    - [ ] Execute end-to-end test: Store $\rightarrow$ Query $\rightarrow$ Verify.
