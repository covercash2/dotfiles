# Proposal

## Why

the SLZB-MR1U radio joined the tailnet so green can reach it by name. it is an untagged member device, so the `autogroup:member` grant lets it reach everything: Postgres, SSH, Prometheus, and every other service. it is a small embedded device running firmware we do not control, so that reach is the wrong default. its node key also expires (180 days by default), and when it does the radio drops off the tailnet and Zigbee and Thread stop with it.

## What Changes

- add `tag:iot` to the policy's `tagOwners` and tag the radio with it. tagged devices are not covered by the `autogroup:member` grant, and grants only add access, so the radio gets no outbound access
- green, hoss, eve, and the operator's other member devices keep reaching the radio through the existing member grant (ports 6638, 7638, and the web UI on 80)
- tagged devices do not expire, so the key-expiry problem goes away with the tag
- add policy `tests`: the radio is denied green's Postgres, SSH, and HTTPS and hoss's SSH and Ollama; green is accepted to the radio's three ports
- record the new policy text and the undo in `docs/network-runbook.md`, and correct the foundry undo note there (see design)

## Capabilities

### New Capabilities

### Modified Capabilities
- `tailnet-access`: adds requirements for the radio's lack of outbound access and non-expiring key, and extends the tests requirement to cover the radio

## Impact

- Tailscale admin console policy and the radio's machine entry (tailnet-wide policy; a mistake can cut off devices)
- `docs/network-runbook.md`
- no host configuration changes
- Zigbee and Thread depend on the radio being reachable, so the tag step is watched live
