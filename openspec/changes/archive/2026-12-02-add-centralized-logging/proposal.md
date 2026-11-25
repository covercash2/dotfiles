# Proposal

## Why

metrics and alerting are centralized on green (Prometheus, Grafana, Alertmanager), but logs are not. debugging a cross-host issue, like what hermes was doing on hoss when an alert fired on green, means `ssh` plus `journalctl` or `podman logs` per host. nothing is searchable after a reboot or a container recreate.

## What Changes

- run Loki on green as the single log store, with bounded retention and a size-limited local data dir
- run Vector on hoss, foundry, and green to read the systemd journal and ship it to Loki
- add Loki as a provisioned Grafana datasource (Prometheus stays the default)
- open the Loki ingest port on green to the Tailscale interface only, not the LAN or public interfaces
- logs only: no changes to Prometheus scrape config, alert rules, or Alertmanager

## Capabilities

### New Capabilities
- `central-logging`: log collection from every NixOS host into one queryable store, including labeling, retention, network exposure, and Grafana access

### Modified Capabilities

## Impact

- `modules/green.nix`: `services.loki`, Grafana datasource, firewall rule
- new `modules/log-shipper.nix`: shared Vector config imported by hoss, foundry, and green
- `modules/hoss.nix`, `modules/foundry.nix`: import the shipper module
- `docs/topology.md`: add Loki and Vector to the monitoring diagram
- extra disk on green for the Loki data dir and extra CPU/network on hoss, which already carries the GPU and hermes load
- no new external services and no secrets (ingest is unauthenticated, protected by the Tailscale-only listener)
