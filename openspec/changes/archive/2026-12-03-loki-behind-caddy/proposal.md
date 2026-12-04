# Proposal

## Why

Loki ingest was served as plain HTTP on port 3100, open on green's Tailscale interface. it now sits behind the reverse proxy at `https://loki.green.chrash.net`, with Loki bound to loopback. the `central-logging` spec still describes the old mechanism, so its ingest requirement no longer matches how the system behaves.

## What Changes

- reword the "Ingest is reachable only over Tailscale" requirement to describe the HTTPS endpoint, tailnet-only access, a `403` for everyone else, and no directly reachable Loki port
- reword the "tailnet host can push" and "LAN host cannot push" scenarios to match: HTTPS endpoint for shippers, `403` over HTTPS and a refused direct port for everyone else
- no code changes: the proxy route, loopback bind, removed firewall rule, and shipper URLs are already in place

## Capabilities

### New Capabilities

### Modified Capabilities
- `central-logging`: the ingest-access requirement changes from "ingest port open on the Tailscale interface" to "HTTPS endpoint, tailnet only, no direct port"

## Impact

- `openspec/specs/central-logging/spec.md`, updated when this change is archived
- no effect on hosts or services: shippers already use `https://loki.green.chrash.net`
