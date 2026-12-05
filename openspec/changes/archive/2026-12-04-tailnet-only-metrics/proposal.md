# Proposal

## Why

foundry's node_exporter (port 9100) is reachable from the whole internet, and hoss's is open to the LAN. Prometheus on green only needs them over Tailscale. all three hosts run the exporter as a `:latest` podman container with host PID and the root filesystem mounted, although NixOS has `services.prometheus.exporters.node`. on foundry that container is the only reason podman is enabled.

## What Changes

- replace the node_exporter containers on green, hoss, and foundry with the native NixOS module, in one shared module
- open port 9100 only on `tailscale0` (hoss, foundry); green is scraped over loopback and opens nothing
- disable podman on foundry, since nothing else uses it
- keep Prometheus scrape targets and metric names unchanged so existing dashboards keep working

## Capabilities

### New Capabilities
- `host-metrics`: how hosts export system metrics and who can reach the exporter

### Modified Capabilities

## Impact

- new `modules/node-exporter.nix`; `modules/green.nix`, `modules/hoss.nix`, `modules/foundry.nix`, `flake.nix`
- Prometheus scrape config in `modules/green.nix` is unchanged
- metrics gap of a few seconds per host during the switch
