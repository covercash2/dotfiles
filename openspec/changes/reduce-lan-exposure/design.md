# Design

## Context

green's firewall opens 3000 (from AdGuard's `openFirewall = true`), and `modules/thread.nix` opens 8080, 8081, and 5580 on all interfaces. Home Assistant runs as a container with `--network=host`, so it reaches these over localhost. Caddy vhosts in `modules/green.nix` each repeat a `tls ...` line and a `reverse_proxy`; the Loki vhost already has a `remote_ip` filter. `*.green.chrash.net` names resolve to green's tailnet address, so a client without Tailscale cannot resolve them to begin with. foundry proxies its public vhosts to green over Tailscale. Ollama is set to `host = "0.0.0.0"`, and its only on-host consumer found is `modules/hermes.nix` at `localhost:11434`. Postgres has `enableTCPIP = true` and a firewall rule limiting 5432 to `tailscale0`.

## Goals / Non-Goals

**Goals:**
- remove LAN reachability that no consumer needs
- one filter definition shared by all vhosts

**Non-Goals:**
- adding authentication to Prometheus or Alertmanager
- exposing anything new

## Decisions

**Close the ports instead of authenticating them.** the Matter websocket and OTBR REST API have no auth, so the only protection is reachability. AdGuard's UI stays available at `adguard.green.chrash.net`, so closing 3000 loses no access.

**One Caddy snippet, imported per vhost.** the Loki vhost's inline `remote_ip` block becomes a named snippet (`tailnet_only`), defined once and imported by every vhost, so a new vhost cannot forget it. Ranges: `100.64.0.0/10`, `fd7a:115c:a1e0::/48`, `127.0.0.1`, `::1`.

**Public ingress is unaffected.** foundry reaches green from its own tailnet address, so its public vhosts still pass the filter. the filter protects against direct LAN access only, not against what foundry chooses to proxy.

**Postgres binds the tailnet address with the dnsmasq ordering.** the address does not exist until tailscaled is up. `modules/dnsmasq.nix` already solves this with `after = tailscaled.service`, `Restart = on-failure`, and a short `RestartSec`; Postgres gets the same.

## Risks / Trade-offs

- [a LAN device without Tailscale uses a green vhost directly] → assumed none, since those names do not resolve for it; check Caddy access logs for non-tailnet clients before deploying
- [Ollama has a consumer I did not find, such as a container reaching the host address] → grep for `11434` and `host.containers.internal` across the repo, and watch for connection errors after deploy; revert is one line
- [Postgres fails to bind at boot] → the ordering above, verified by a reboot
- [HA integrations rely on the LAN ports] → they use localhost under host networking; verify both integrations after deploy and keep a revert path
