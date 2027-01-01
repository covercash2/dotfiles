# Design

## Context

PR #48's [`modules/authentik.nix`](../../../modules/authentik.nix) runs four containers (Postgres, Redis, server, worker) on a private `podman` network, and [`docs/authentik.md`](../../../docs/authentik.md) describes them. this change replaces that with Authentik running as services from the community [`authentik-nix`](https://github.com/nix-community/authentik-nix) flake, against green's existing Postgres.

what green already has, read from the repo:
- a `tailnet_only` Caddy snippet that answers `403` outside `100.64.0.0/10`, the tailnet IPv6 range and loopback, used by every vhost ([`modules/green.nix`](../../../modules/green.nix)). routes are registered in `services.green.routes`, and each vhost uses `tls` with the shared wildcard certificate for `*.green.chrash.net`
- [`modules/dnsmasq.nix`](../../../modules/dnsmasq.nix) answers `/green.chrash.net/` and every subdomain of it with green's tailnet address, so `authentik.green.chrash.net` already resolves
- a native Postgres ([`modules/postgres.nix`](../../../modules/postgres.nix)) on `/mnt/space/postgres`, listening on loopback and the tailnet address only (`network-exposure`). its `authentication` is overridden, and the first rule is `local all all trust`, so any local unix-socket connection is accepted without a password
- state on `/mnt/space` (`postgres`, `homeassistant`). nothing on green is backed up: a search of `modules/` for `restic`, `borg`, snapshots and backup jobs finds none

what the flake provides, read from its README and `module.nix`:
- `inputs.authentik-nix.nixosModules.default`, with `services.authentik.enable`, `environmentFile` (a systemd `EnvironmentFile`, root-only, on the host), a freeform `settings`, `createDatabase` (default true), an optional nginx block (off) and `worker.listenHTTP` / `worker.listenMetrics` (defaulting to `[::1]:9001` and `[::1]:9301`)
- with `createDatabase`, it adds `ensureDatabases = [ "authentik" ]` and an `ensureUsers` entry with `ensureDBOwnership` to `services.postgresql`, and points Authentik at the socket `/run/postgresql` as user `authentik`. the services run as a dynamic user, ordered after Postgres
- no Redis. upstream removed it in release 2025.10, moving caching, the embedded outpost and websockets to Postgres, and the flake's releases (2026.x) are newer. Authentik therefore opens about 50% more Postgres connections than before
- releases are tags named `version/<x.y.z>`; the flake is not affiliated with upstream

it does not set the server's listen addresses, so Authentik's defaults apply: `0.0.0.0:9000` (http), `9443` (https), `9300` (metrics). those must be pinned to loopback here.

## Goals / Non-Goals

**Goals:**
- Authentik reachable from the tailnet at one address, and from nowhere else
- no secret value in the Nix store or in a unit file
- a pinned version
- data that survives restarts and rebuilds
- no new Postgres exposure
- a first admin without a default password

**Non-Goals:**
- SilverBullet or any OIDC client, and machine-to-machine (client credentials) flows. no client exists, so there is nothing to verify
- flow, MFA and policy design, and Authentik blueprints
- backups (see below)
- the `agent-memory` work in the same PR

## Decisions

**Native through `authentik-nix`, not containers.** there is no Authentik module in nixpkgs, so a native deployment needs the community flake. the repo prefers native NixOS services over containers, and the flake's module does what the container module had to hand-build: an `authentik` database and role, the Postgres connection over the socket, ordering after Postgres, and a separate worker. alternatives:
- keep two containers on the host network, with every listener pinned to loopback, a `pg_hba` line for `127.0.0.1`, a unit that sets the role's password from `sops`, and distinct loopback ports for server and worker. it works, but it is more wiring, and a container compromise would sit on the host's network next to Postgres
- keep the private `podman` network and widen Postgres to the bridge. rejected: it changes what `network-exposure` says Postgres listens on

the costs of the flake are real: a new flake input, a second `nixpkgs` (its README advises against `inputs.nixpkgs.follows`, because of Python dependencies), community packaging that upstream does not support, and a Python environment to build. recommended: accept them. the flake's tests include a VM run of the module, and it tracks upstream releases.

**No Redis.** with the flake's 2026.x releases there is no Redis to run, natively or in a container. the answer to "why a container when there is a NixOS package" is that neither is needed.

**The existing Postgres over its socket.** the flake's `createDatabase` is enabled, and its database and role merge into the lists in `modules/postgres.nix`. the socket connection is accepted by the `local all all trust` rule, so there is no password, no `pg_hba` change and no listener. consequences:
- the deploy changes Postgres's start-up script, so **Postgres restarts**. the `green` service, Miniflux and anything else on the shared instance lose their connections for a moment and reconnect
- Postgres is now one instance holding Authentik's state, so the same outage or disk loss now affects identity as well
- `local all all trust` is pre-existing and means any local process can connect as any role. Authentik does not make it worse, but it is not improved by the socket either
- Authentik's migrations create extensions (it uses `pg_trgm` and `pgcrypto`). both are trusted extensions, so the database owner can create them. the first task after deploy is to read the worker's log and confirm the migrations passed

**Loopback listeners, set in `settings`.** the module pins the worker to `[::1]`. the server's http, https and metrics listeners are set to `127.0.0.1` through `services.authentik.settings`, and the trusted proxy ranges to `127.0.0.1/32` and `::1/128`, so Authentik reads the client address from Caddy's `X-Forwarded-For`. the module only sets trusted proxies when its own nginx block is on. the exact `settings` key names are not confirmed here, so a task reads them from the module and Authentik's configuration reference and checks them with `ss -ltnp`. the keys were confirmed from the pinned source: `listen.http`, `https` and `metrics` (lists), `debug` and `debug_py`, and `listen.trusted_proxy_cidrs`. the first deploy also showed a required setting the plan had missed: since the 2026 releases the server refuses to start without `web.base_url`, so it is set to the vhost URL.

**Tailnet-only vhost.** add `authentik` to `services.green.routes` and a vhost that imports `tailnet_only` and proxies to `127.0.0.1:9000`, the same shape as Miniflux and ntfy. the flake's nginx block stays off. no certificate or DNS change is needed, because the wildcard certificate and the `dnsmasq` zone already cover the name.

**Secrets: two, one file.** the PR's module needed a database password and a Redis password as well. with the socket and no Redis, Authentik needs `AUTHENTIK_SECRET_KEY` and the bootstrap password. `sops` renders both through one `sops.templates."authentik-env"` into an environment file under `/run/secrets/rendered/`, and `services.authentik.environmentFile` points at it. the store holds only the placeholders, and the unit file holds a path. `AUTHENTIK_BOOTSTRAP_EMAIL` is not a secret but is personal, so it goes in the same template if wanted.

**First admin from a secret.** Authentik creates `akadmin` on first start when `AUTHENTIK_BOOTSTRAP_PASSWORD` is set, and ignores the variable once the user exists. so no default credential exists, and the password is not chosen in a browser on an exposed first-run page. the variable stays in the environment file, inert. rotating the admin password is done in Authentik, not in `sops`.

**Version pinned by the input tag.** the flake input is `github:nix-community/authentik-nix/version/<x.y.z>`, so `nix flake update` does not move it, and `flake.lock` records the revision. the user chooses the tag, and upgrades are a deliberate edit. there is no `version` option, because the tag is the pin. upgrade one release at a time and read the release notes, since a release migrates the database.

**State and persistence.** the database is in the shared Postgres on `/mnt/space/postgres`. media (uploaded icons and files) is in the service's state directory, which for a dynamic-user service is under `/var/lib` on the root filesystem. a rebuild and a restart touch neither. whether to move media to `/mnt/space`, like the rest of green's state, is left to a task: check where the module puts it, and relocate only if it is large or the root disk is tight.

**Backups: none, and this change does not add them.** nothing on green is backed up. Authentik's users, providers, applications and flows are in its Postgres, so losing the disk loses them. that is the same position as Home Assistant's registry and the Zigbee network. the spec says the data persists, not that it is recoverable, and `docs/authentik.md` says so plainly. a backup job for green's state is a separate change. a cheaper partial answer for later: Authentik blueprints kept in the repo would make providers and applications declarative, the way `homeassistant/` is.

**Build cost is a user decision.** green is built on hoss (`just switch-green`), and Authentik's Python environment may be slow to build. green's substituters list only `devenv.cachix.org`, so the first build may compile more than expected. adding `nix-community.cachix.org` as a substituter and trusted key would speed it up, but it is a network-wide nix change on hoss and green, and it trusts a third party's cache. the task checks how long the build takes first, and leaves the decision to the user.

**Discovery needs an application.** the discovery document exists per application (`/application/o/<slug>/.well-known/openid-configuration`), so it cannot be checked until one exists. the verification creates a throwaway application in the admin UI and deletes it afterwards. creating applications stays a UI step, as Home Assistant's helpers are.

## Risks / Trade-offs

- [the deploy restarts the shared Postgres] → brief, and the clients reconnect. deploy when nothing needs it, and check `green` and Miniflux afterwards
- [no backup, and now the identity provider shares Postgres with the other services] → accepted and written down. the follow-up change is a backup for green's state
- [community packaging, not upstream's] → accepted. pin the tag, read the flake's release notes, and be ready to fall back to containers on the host network (the other decision above)
- [a second `nixpkgs` in the closure] → accepted, because its README advises against `follows`
- [the `settings` key names for the listen addresses and proxy ranges are unconfirmed] → a task reads them and `ss -ltnp` checks the result. an unpinned listener would break the reachability requirement
- [`local all all trust`] → pre-existing, see above
- [a release migrates the database, and the tag is a hand-edited pin] → upgrade one release at a time after a Postgres dump by hand, since nothing backs up

## Migration Plan

1. remove `openspec/specs/authentik-oidc/`, superseded by this change's spec
2. user: add `authentik_secret_key` and `authentik_bootstrap_password` to `secrets/green.yaml` with the `secrets` helper, see [`docs/secrets.md`](../../../docs/secrets.md)
3. user: choose the release tag. add the flake input, `nix flake lock`, and import the module in green's list
4. replace `modules/authentik.nix` with the thin module, add the route and the vhost. `git add -N` any new file, then `nix eval` green and read the published listeners and unit settings
5. user: commit with `jj` and `just switch-green` (Postgres restarts)
6. verify from the tasks: the refused ports, `403` outside the tailnet, the login page and first login on the tailnet, the discovery document, no secret in the store, data present after a restart, loopback-only listeners, unchanged Postgres listeners
7. docs: the missing backup and the first-login steps

## Rollback

revert the commit and `just switch-green`. the Authentik services and the vhost go, and Postgres restarts again. the `authentik` database and role stay in Postgres until removed by hand (`DROP DATABASE authentik; DROP ROLE authentik;`), and the state directory stays on disk, so a later switch finds them again.
