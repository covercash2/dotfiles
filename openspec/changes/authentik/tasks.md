# Tasks

## 1. Clean up the branch

- [x] 1.1 remove `openspec/specs/authentik-oidc/`, whose content is superseded by this change's spec
- [x] 1.2 read `modules/authentik.nix` and `docs/authentik.md` as they stand: everything in the module that runs containers, a `podman` network, a `version` option, `dataDir` or Redis goes away

## 2. Flake input and module

- [x] 2.1 user: choose the release tag. list the newest with `gh api repos/nix-community/authentik-nix/tags`, and read that release's notes
- [x] 2.2 `flake.nix`: add the input `authentik-nix.url = "github:nix-community/authentik-nix/version/<x.y.z>"`, without `inputs.nixpkgs.follows`, then `nix flake lock`
- [x] 2.3 `flake.nix`: add `authentik-nix.nixosModules.default` to `mkSystem`'s module list next to `sops-nix.nixosModules.sops`, or only to green's list if the other hosts should not carry it
- [x] 2.4 read the module's options from the locked source (`nix eval` or the flake's `module.nix`): the `settings` keys for the server's http, https and metrics listen addresses and for the trusted proxy ranges, and confirm `createDatabase` still defaults to true

## 3. Host module and secrets

- [x] 3.1 rewrite `modules/authentik.nix` as a thin module: `services.authentik.enable = true`, `environmentFile` pointing at the rendered template, and `settings` pinning the server's http, https and metrics listeners to `127.0.0.1` and the trusted proxy ranges to `127.0.0.1/32` and `::1/128`
- [x] 3.2 in the same module declare `authentik_secret_key` and `authentik_bootstrap_password` from `secrets/green.yaml`, and `sops.templates."authentik-env"` rendering `AUTHENTIK_SECRET_KEY` and `AUTHENTIK_BOOTSTRAP_PASSWORD` (and `AUTHENTIK_BOOTSTRAP_EMAIL`, if wanted) through `config.sops.placeholder`
- [x] 3.3 user: add the two secrets to `secrets/green.yaml` with the `secrets` helper, see `docs/secrets.md`. generate each value at random, and never paste one into this session
- [x] 3.4 user: run `just check_secrets` and confirm the file is still fully encrypted

## 4. Reach it

- [x] 4.1 `modules/green.nix`: add `authentik` to `services.green.routes` (`authentik.green.chrash.net`) and a vhost that uses the shared certificate, imports `tailnet_only` and proxies to `127.0.0.1:9000`, following the Miniflux vhost
- [x] 4.2 confirm no certificate or `dnsmasq` change is needed: `authentik.green.chrash.net` matches `*.green.chrash.net` in both
- [x] 4.3 `git add -N` new files, then `nix eval` green's drvPath, and `nix eval` the service's environment, settings and the Postgres database and role lists, and check the merged `ensureDatabases` and `ensureUsers` still hold `chrash` and `green`

## 5. Build cost

- [x] 5.1 build green on hoss (`nixos-rebuild build --flake .#green`) and note how long the Authentik build takes
- [ ] 5.2 user: decide whether `nix-community.cachix.org` is worth adding as a substituter. it is a nix setting on hoss and green and trusts a third party's cache, so call out that blast radius and add it only on a yes

## 6. Deploy

- [x] 6.1 user: commit with `jj` and run `just switch-green`. Postgres restarts, so expect a brief blip in the `green` service and Miniflux
- [ ] 6.2 user: check the Authentik server and worker are active (`systemctl status`), and that Miniflux and the `green` service reconnected
- [ ] 6.3 user: read the worker's log (`journalctl -u authentik-worker` or the unit the module names) and confirm the database migrations completed, including the `pg_trgm` and `pgcrypto` extensions

## 7. Verify

- [ ] 7.1 user: from a LAN device outside the tailnet, connect to green on ports 9000, 9443, 9300, 9001 and 9301 and confirm each is refused or dropped
- [ ] 7.2 user: on green, run `ss -ltnp` and confirm every Authentik listener is on `127.0.0.1` or `::1`, and that port 5432 is still only on `127.0.0.1` and the tailnet address
- [ ] 7.3 user: from a device outside Tailscale, request `https://authentik.green.chrash.net` (with the name pointed at green) and confirm `403`
- [ ] 7.4 user: from a tailnet device, open `https://authentik.green.chrash.net` and confirm the login page
- [ ] 7.5 user: log in as `akadmin` with the bootstrap password, and confirm a wrong password is rejected
- [ ] 7.6 user: in the admin UI read the Authentik version and confirm it equals the pinned tag, and run `nix flake update nixpkgs` (or any other input) on a scratch copy and confirm the Authentik input does not move
- [ ] 7.7 user: create a throwaway OAuth2/OpenID provider and application, request its `.well-known/openid-configuration` and confirm the `issuer` is under `https://authentik.green.chrash.net`, then delete both
- [ ] 7.8 user: search the store paths of the running system and the unit files for each secret value, and confirm there are no matches. read each value on green, never print it into this session
- [ ] 7.9 user: create a marker in Authentik (for example an extra user), restart the Authentik services and confirm the marker is still there, then `just switch-green` again and check once more

## 8. Docs

- [x] 8.1 rewrite `docs/authentik.md` for the native service: what runs, that there is no Redis, that it uses the shared Postgres over its socket, the bootstrap secret and first-login steps, and plainly that nothing backs up its data. link the spec, the module and `secrets.md` without repeating them
- [x] 8.2 confirm `docs/README.md` still links `authentik.md`
