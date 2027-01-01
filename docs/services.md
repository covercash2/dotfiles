# services on green

HTTP services follow the pattern in [`modules/sunshine.nix`](../modules/sunshine.nix):
enable the service, register a route in `services.green.routes`, configure a
[Caddy] virtual host using mkcert certs (`config.services.mkcert.certPath/keyPath`).
see [certificates.md](./certificates.md) for the CA and [topology.md](./topology.md) for the
services that exist.

for HTTPS backends, Caddy needs `transport http { tls_insecure_skip_verify }`.

some services run as user units — check with `systemctl --user status <service>`.

[Caddy]: https://caddyserver.com
