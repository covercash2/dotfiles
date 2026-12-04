# Proposal

## Why

several services listen on addresses the LAN can reach although only on-host or tailnet clients need them. green opens AdGuard's admin UI (3000), the Matter server websocket (5580), and the OTBR REST and web ports (8081, 8080) to the whole LAN, and Home Assistant, their only consumer, runs with `--network=host`. Prometheus and Alertmanager answer without any login through Caddy. hoss's Ollama binds `0.0.0.0` with no auth, and Postgres binds `*` and leans on the firewall alone.

## What Changes

- close ports 3000, 5580, 8080, and 8081 on green to the LAN
- add one shared Caddy snippet that returns `403` to clients outside the tailnet and localhost, and apply it to every green vhost
- bind Ollama on hoss to loopback
- bind Postgres to loopback and green's tailnet address

## Capabilities

### New Capabilities
- `network-exposure`: which service interfaces are reachable from the LAN versus only locally or over Tailscale

### Modified Capabilities

## Impact

- `modules/adguard.nix`, `modules/thread.nix`, `modules/green.nix`, `modules/hoss.nix`, `modules/postgres.nix`
- anything on the LAN that talked to these ports directly loses access (assumed to be nothing; see design)
