# Proposal

## Why

hoss's tailnet DNS has exactly one resolver, green's AdGuard, so when green went down every lookup on hoss failed and its builds timed out. foundry runs an AdGuard replica that is not in the list. foundry's own resolver is a single plaintext `8.8.8.8`. the Zigbee/Thread radio (`192.168.1.165`) is hard-coded in two modules and `modules/thread.nix` already carries a TODO about whether it has a DHCP reservation; green moved to DHCP and its address now matters to anything using it for DNS. the topology docs still describe the old `192.168.2.x` network.

## What Changes

- give foundry a second upstream resolver
- add foundry's AdGuard replica as a second global Tailscale nameserver (admin console)
- reserve the radio's and green's LAN addresses on the router
- correct the topology docs and record the three out-of-repo settings in a runbook

## Capabilities

### New Capabilities
- `dns-resilience`: DNS keeps working when one resolver host is down, and fixed-address dependencies keep their addresses

### Modified Capabilities

## Impact

- `modules/foundry.nix`, `modules/thread.nix` (comment), `docs/topology.md`, `memory/project_topology.md`, new `docs/network-runbook.md`
- Tailscale admin console DNS settings, which affect every tailnet device: apply deliberately
- router DHCP reservations, outside the repo
