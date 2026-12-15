# Proposal

## Why

foundry is a public VPS that is also a tailnet member and an exit node. if it is compromised, today's tailnet policy (not visible from the repo) most likely lets it reach everything on green and hoss, including Postgres, Prometheus, Alertmanager, Loki, and SSH. foundry needs very little from the tailnet: green's Caddy for ingress, the Foundry VTT app on green's port 30000 for `foundry.covercash.dev`, and green's dnsmasq for the AdGuard replica's internal zone.

## What Changes

- tag foundry in Tailscale and add an ACL that lets it reach only `tcp:443`, `tcp:30000`, and `udp:5354` on green
- allow the reverse directions the system needs (Prometheus scrape, AdGuard sync, SSH, metrics) from green and the operator's devices
- add ACL `tests` so a bad policy is rejected before it applies
- keep a copy of the policy in the repo's docs as the record

## Capabilities

### New Capabilities
- `tailnet-access`: which tailnet nodes may reach which services, with foundry restricted to its minimum

### Modified Capabilities

## Impact

- Tailscale admin console policy (tailnet-wide; a mistake can cut off devices)
- new section in `docs/network-runbook.md` (created by `dns-and-addressing-resilience`) or a standalone `docs/tailscale-acl.md` if that change has not landed
- no host configuration changes
