# authentik

identity provider for the homelab, run as containers by
[`modules/authentik.nix`](../modules/authentik.nix): the server, a worker, Postgres and Redis on a
private `podman` network. the server listens on `127.0.0.1:9000` only; put it behind a Caddy vhost
like the other services, see [services.md](./services.md). requirements are in
[`openspec/specs/authentik-oidc`](../openspec/specs/authentik-oidc/spec.md).

## enabling it

the module is not imported by any host yet. to use it, import it in the host's module list in
[`flake.nix`](../flake.nix) and set:

```nix
services.authentik = {
  enable = true;
  version = "<tag>"; # no default: pick and pin one
};
```

add `authentik_secret_key`, `authentik_db_password` and `authentik_redis_password` to
`secrets/green.yaml`, see [secrets.md](./secrets.md). templates render them into env files, so
they never enter the Nix store.

## a downstream service

in the admin interface create an OAuth2/OpenID provider and an application for the service, copy
the client id and secret into `sops`, and point the service at
`https://<authentik host>/application/o/<slug>/`. the redirect URI is the service's own
callback, see its documentation.
