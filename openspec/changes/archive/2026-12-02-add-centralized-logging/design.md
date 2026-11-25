# Design

## Context

- green runs Grafana, Prometheus, and Alertmanager as NixOS services in `modules/green.nix`. Grafana datasources are provisioned there.
- hoss and foundry are scraped by Prometheus over Tailscale (`hoss:9100`, `foundry.chrash.net:9100`). foundry already reaches green as `green.faun-truck.ts.net`.
- containers are `virtualisation.oci-containers` on podman, so each runs as a `podman-<name>.service` unit. their stdout lands in the journal, so reading the journal covers both services and containers. verify this per host (task 1.3).
- green's firewall only opens public-facing ports. nothing internal is exposed beyond what Caddy proxies.

## Goals / Non-Goals

**Goals:**
- one declarative shipper module reused on all three hosts
- no new secrets, no new external dependencies beyond nixpkgs
- bounded disk use on green (retention) and on shippers (buffer)

**Non-Goals:**
- metrics or traces, changes to Prometheus or Alertmanager
- log-based alert rules (can follow once logs are flowing)
- authentication on ingest, multi-tenancy, or non-NixOS hosts
- shipping application log files that do not go through the journal

## Decisions

**Loki over OpenObserve.** Loki adds only the log store and plugs into the existing Grafana. OpenObserve brings its own UI, dashboards, and alerting, which would duplicate what is already running, and nixpkgs has `services.loki` while OpenObserve would need packaging or a container.

**Vector over Alloy and Promtail.** `services.vector` exists in nixpkgs, has a native `journald` source, and supports a disk buffer on the Loki sink. Promtail is deprecated upstream in favor of Alloy. Alloy would also work, but nixpkgs Vector config is plain TOML-as-Nix, and Vector's disk buffer is simpler to bound.

**Native NixOS modules, no OCI containers.** Loki and Vector both run via `services.loki` and `services.vector`, not `virtualisation.oci-containers`. the modules give declarative config, systemd hardening, and journal integration, and avoid image pulls and `:latest` drift.

**Single binary mode, filesystem storage, TSDB schema v13.** a homelab volume does not justify object storage or a distributed deployment. `compactor.retention_enabled` with `retention_period = "720h"` (30 days) enforces the retention requirement. data dir stays at the default `/var/lib/loki` unless green's root volume is tight (open question below).

**Fixed label set `host`, `unit`, `level`.** Loki performs badly with high-cardinality labels. everything else (pid, container id, `_SYSTEMD_*`) stays in the log line as structured JSON, queryable with `| json`.

**Tailscale-only ingest.** Loki listens on `0.0.0.0:3100`, but the firewall opens it only via `networking.firewall.interfaces.tailscale0.allowedTCPPorts`. this avoids introducing tokens or mTLS for a private tailnet. gRPC (9096) stays bound to localhost.

**Shipper on green points at `localhost`.** the same module takes the Loki URL as an option, so green does not depend on Tailscale to ship its own logs.

**Shipper module in `modules/log-shipper.nix`.** options: `services.log-shipper.lokiUrl` and `bufferMaxBytes`. keeps hoss, foundry, and green configs to one `enable` line each, matching the existing `modules/*.nix` layout.

## Risks / Trade-offs

- **[Vector uses CPU and memory on hoss]** → set conservative `batch` and `buffer` limits and `MemoryMax` on the unit. watch node-exporter after rollout.
- **[unauthenticated ingest]** → any tailnet device can push or read logs. acceptable for a single-user tailnet. revisit if the tailnet gains other users.
- **[journal contains secrets]** → services that log tokens will have them stored for 30 days. no scrubbing is planned. note in docs.
- **[Loki disk growth]** → retention caps it, but a noisy service can still fill the volume inside 30 days. add per-stream ingestion limits (`per_stream_rate_limit`) and check size after a week.
- **[long outage fills the shipper buffer]** → the Vector sink uses `when_full = "block"` (its disk buffer cannot drop the oldest). the source pauses and resumes from its checkpoint, so nothing is lost while the journal still holds the entries. entries rotated out of the journal during a very long outage are lost.

## Migration Plan

1. deploy Loki and the Grafana datasource on green, verify the `/ready` endpoint and an empty query in Grafana
2. enable the shipper on green and confirm local logs appear
3. enable on foundry, then hoss, checking each host's resource use
4. rollback: set the shipper `enable = false` on each host and rebuild. Loki can be removed with the datasource and firewall rule. no state outside `/var/lib/loki` and `/var/lib/vector`.

## Findings

- `services.loki` (Loki 3.7.8) and `services.vector` (0.60.0) exist in the pinned nixpkgs.
- green's root volume has 667G free (23% used), so the Loki data dir stays at `/var/lib/loki`. `/mnt/space` has 805G free but is not needed.
- container stdout reaches the journal: `journalctl -u podman-node_exporter.service` on green shows node_exporter's output. the `journald` source alone is enough, no podman source needed.
