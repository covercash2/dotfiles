# Design

## Context

green, hoss, and foundry each define `virtualisation.oci-containers.containers.node_exporter` with `image = quay.io/prometheus/node-exporter:latest`, `pull = "newer"`, host PID, and `/` mounted at `/host`. hoss and foundry list 9100 in their global `allowedTCPPorts`. Prometheus scrapes `localhost:9100`, `hoss:9100`, and `foundry.chrash.net:9100`; the last two names resolve to tailnet addresses.

## Goals / Non-Goals

**Goals:**
- the same metrics, from a pinned, declarative service
- no exposure beyond the tailnet

**Non-Goals:**
- authentication or TLS on the exporter (the tailnet is the boundary)
- changing the Prometheus scrape config or dashboards

## Decisions

**Native module over the container.** `services.prometheus.exporters.node` is in nixpkgs, follows the pinned nixpkgs instead of `:latest`, needs no host mount or host PID namespace, and matches the repo's preference for a NixOS option over a container.

**Shared module `modules/node-exporter.nix`.** one `enable` per host and one firewall rule, instead of three copies.

**Firewall on `tailscale0`, not a listen address.** the tailnet address does not exist until tailscaled is up, so binding to it needs the ordering workaround `modules/dnsmasq.nix` carries. an interface-scoped firewall rule gives the same reachability with no ordering concern. green opens nothing because Prometheus is local.

**Drop podman on foundry.** the exporter is its only container.

## Risks / Trade-offs

- [metric differences from the container build] → the native module uses the same exporter and default collectors; verify `node_filesystem_avail_bytes` and `node_network_receive_bytes_total` still populate the Grafana dashboards
- [hoss still needs podman] → leave hoss and green container support alone; only remove it from foundry
- [exporter listens on all interfaces locally] → harmless behind the interface-scoped firewall rule
