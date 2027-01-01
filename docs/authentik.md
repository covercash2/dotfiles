# authentik

identity provider for the homelab. it runs natively on green from the community
[authentik-nix](https://github.com/nix-community/authentik-nix) flake, configured in
[`modules/authentik.nix`](../modules/authentik.nix). requirements are in
[`openspec/specs/authentik`](../openspec/specs/authentik/spec.md).

- **no Redis.** authentik dropped it in 2025.10, so there is nothing to run.
- **the shared Postgres.** it uses green's existing instance over the unix socket, as the role
  `authentik`, so there is no password and no new listener, see [topology.md](./topology.md). the
  flake adds the `authentik` database and role. **the first deploy restarts it.**
- **loopback only.** every listener is pinned to `127.0.0.1`, and Caddy serves
  `authentik.green.chrash.net` to the tailnet, see [services.md](./services.md).
- **the version is the flake input's tag.** `nix flake update` does not move it. to upgrade, edit
  the tag, read the release notes first, and go one release at a time, since a release migrates
  the database. the input does not follow our `nixpkgs`, because the flake's Python environment
  depends on its own, so the closure carries a second one.
- **not backed up.** nothing on green is. users, providers and flows live in Postgres, and media
  is in `/var/lib/authentik` on the root disk. losing either loses them.

## secrets

`authentik_secret_key` and `authentik_bootstrap_password` in `secrets/green.yaml`, see
[secrets.md](./secrets.md). the module renders both into one environment file under `/run`, so
they never enter the Nix store. `sops-nix` checks the keys when it builds, so a missing one fails
the build, not the switch.

## first login

on the first start authentik creates `akadmin` with the bootstrap password. log in at
`https://authentik.green.chrash.net` from a tailnet device, then change the password in the
admin interface. the variable is ignored once the user exists.

## a downstream service

in the admin interface create an OAuth2/OpenID provider and an application for the service, copy
the client id and secret into `sops`, and point the service at
`https://authentik.green.chrash.net/application/o/<slug>/`. the redirect URI is the service's
own callback, see its documentation.
