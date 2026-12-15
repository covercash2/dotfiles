# Design

## Context

hoss reports one Tailscale resolver, `100.64.163.18` (green). foundry's AdGuard replica (`modules/adguard-replica.nix`, tailnet-only) is kept in sync from green but is not advertised. AdGuard forwards `*.chrash.net` to dnsmasq on green's tailnet address, so internal names depend on green even through the replica. foundry's `systemd.network` sets `DNS = "8.8.8.8"`. green and hoss use DHCP through NetworkManager. the radio's address is a plain string in `modules/zigbee_receiver.nix` and `modules/thread.nix`.

## Goals / Non-Goals

**Goals:**
- public DNS keeps working if either green or foundry is down
- the two address dependencies cannot move silently

**Non-Goals:**
- replicating the internal `*.chrash.net` zone to foundry
- running a third resolver or a local caching resolver on every host

## Decisions

**Second nameserver in the Tailscale admin console, not in the repo.** the resolver list is tailnet-wide state held by Tailscale, so the change is made there and recorded in a runbook. it affects every device, so apply it deliberately and verify with `tailscale dns status` on one device first.

**Accept that internal names still need green.** the replica's `*.chrash.net` forward points at green's dnsmasq. internal names failing while green is down is correct: those services are down too.

**Second upstream on foundry via `systemd.network`.** `DNS` takes a list, so adding a different provider (`1.1.1.1`) is one line and needs no new service.

**Router reservations, documented, not scripted.** DHCP leases live on the router. reserving by MAC is simpler and sturdier than static addresses on each device, and it avoids the problem that led foundry to static config.

## Risks / Trade-offs

- [a tailnet-wide DNS change breaks every device] → add the second resolver, check one device with `tailscale dns status` and a lookup, and keep the console's previous setting at hand to revert
- [replica lags green's AdGuard config] → adguardhome-sync copies it every 30 minutes; acceptable for public resolution
- [reservations are lost if the router resets] → record the MAC-to-address table in the runbook
