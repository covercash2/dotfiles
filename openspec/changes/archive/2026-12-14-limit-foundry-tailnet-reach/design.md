# Design

## Context

nothing in the repo defines the tailnet policy; it lives in the Tailscale admin console. foundry connects to green for ingress (`reverse_proxy` to `green.faun-truck.ts.net`, plus `green.faun-truck.ts.net:30000` for the Foundry VTT vhost), for the AdGuard replica's forward to dnsmasq on `100.64.163.18:5354`, and as an exit node. green and the operator reach foundry for Prometheus (9100), AdGuard sync (3000), and SSH. I cannot read the current policy from here, so the first task is to read it.

## Goals / Non-Goals

**Goals:**
- limit what a compromised foundry can reach
- keep every flow listed above working
- make a bad edit fail loudly

**Non-Goals:**
- per-user or per-service tags for the whole tailnet
- changing foundry's exit-node role

## Decisions

**Tag-based rule for foundry only.** tag the node, then allow the tag to reach `tcp:443`, `tcp:30000`, and `udp:5354` on green. 30000 is the Foundry VTT app that `foundry.covercash.dev` proxies to directly; the alternative of routing it through green's Caddy on 443 was left for later. everything else keeps its current policy, so the change is narrow.

**ACL `tests` block.** Tailscale evaluates `tests` when the policy is saved and rejects the save on failure. include one test per allowed flow and one per denied flow above.

**The record lives in the docs.** the policy is not in the repo, so a copy next to the runbook lets a later edit be compared and restored.

## Risks / Trade-offs

- [a bad policy cuts off devices or ingress] → the `tests` block, and applying it while a second device holds an open session to the admin console; keep the previous policy text to paste back
- [foundry needs a flow I did not list] → watch for failures on both public vhosts, AdGuard replica lookups, and Loki shipping (which goes through green's HTTPS port) after applying
- [the existing policy is the permissive default] → rules only add access and never override each other, so the allow-all grant must be replaced, not outranked: members keep access to everything and the foundry tag gets its own narrow grant
