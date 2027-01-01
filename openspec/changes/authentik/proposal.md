# Proposal

## Why

the homelab has no single sign-on. each service has its own login, or none, and a new service that wants OIDC has no provider to point at. PR #48 adds Authentik as that provider, but as four containers (Postgres, Redis, server, worker) that no host imports, with no vhost in front and no defined first admin.

two things in that design are already settled:
- green has a native Postgres, and a second one is one server too many
- Authentik dropped Redis in release 2025.10, so there is nothing to run for it, in a container or natively

the PR also added a main spec, `openspec/specs/authentik-oidc/`, directly, with no change behind it. its requirements describe the architecture ("deployed as containers", "Tier 2") or things nobody can test yet (client credentials for an API client that does not exist), and none of what broke in review: exposure, secrets, pinning, persistence.

this change runs Authentik natively with the community `authentik-nix` flake against green's existing Postgres, and writes the requirements the deployment has to meet.

## What Changes

- add `github:nix-community/authentik-nix` as a flake input pinned to a release tag, and import its module in green's module list in `flake.nix`
- replace the PR's container module `modules/authentik.nix` with a thin host module: enable the service, pin every listener to loopback, and render one environment file from `sops`
- use green's existing Postgres over its unix socket. the module adds an `authentik` database and role, so no network listener and no `pg_hba` rule is added
- register `authentik` in `services.green.routes` and add a `tailnet_only` Caddy vhost for `authentik.green.chrash.net` that proxies to `127.0.0.1:9000`
- two `sops` secrets: the Authentik secret key and the bootstrap admin password
- remove `openspec/specs/authentik-oidc/`, superseded by the `authentik` spec in this change
- rewrite `docs/authentik.md`: what runs, that nothing backs it up, the first-login steps

## Capabilities

### New Capabilities
- `authentik`: where the identity provider is reachable from, how its secrets are kept, that its version is pinned, that its data persists, that it adds no database listener, that it serves an OIDC discovery document, and how its first admin is created

### Modified Capabilities

## Impact

- `flake.nix`, `flake.lock`, `modules/green.nix`, `modules/authentik.nix`, `secrets/green.yaml`, `docs/authentik.md`, and the removal of `openspec/specs/authentik-oidc/`
- **the deploy restarts Postgres.** adding a database and role changes Postgres's start-up script. the `green` service, Miniflux and anything else using the shared instance lose their connections briefly, and Postgres now also holds Authentik's state
- the flake adds a second `nixpkgs` (its README advises against making it follow ours, because of Python dependencies), and building Authentik's Python environment on the build host may be slow. green's substituters list only `devenv.cachix.org`
- `authentik-nix` is community packaging, not affiliated with upstream
- the existing wildcard certificate and the `dnsmasq` zone for `*.green.chrash.net` already cover `authentik.green.chrash.net`, so no certificate or DNS change is needed
- nothing on green backs up its state. Authentik's users, providers and flows live in the shared Postgres on `/mnt/space`, so losing the disk loses them. see the design
- out of scope: SilverBullet or any other client (none exists yet), MFA and flow design, backups, blueprints, the PR's `agent-memory` work and its `pgvector` change
- the repo is public: no secret values or account names go in the spec, design or docs
