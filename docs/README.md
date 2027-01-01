# docs

start here. the [README](../README.md) is the overview; explanations live in this directory. conventions are in [styleguide.md](./styleguide.md).

## something is broken

| symptom | read |
|---|---|
| a build, a port or a driver fails after a rebuild | [troubleshooting.md](./troubleshooting.md) |
| a light, sensor or plug is `unavailable`, or an alert fired | [zigbee.md](./zigbee.md), then [homeassistant.md](./homeassistant.md) |
| a Matter or Thread device won't onboard | [matter-thread.md](./matter-thread.md), then [troubleshooting.md](./troubleshooting.md) |
| a scene, automation or dashboard doesn't do what it says | [homeassistant.md](./homeassistant.md) |
| a browser warns about a certificate | [certificates.md](./certificates.md) |
| DNS or a tailnet host is unreachable | [network-runbook.md](./network-runbook.md) |
| you need a host's logs | [logging.md](./logging.md) |
| a secret is missing or won't decrypt | [secrets.md](./secrets.md) |
| the VPS is unreachable | [digital_ocean.md](./digital_ocean.md) |

## how it is put together

- [topology.md](./topology.md): machines, services, addresses, how they connect
- [network-runbook.md](./network-runbook.md): Tailscale, router and DNS settings that live outside this repo
- [secrets.md](./secrets.md) and [certificates.md](./certificates.md): `sops` secrets and the internal CA
- [logging.md](./logging.md): journals to Loki, labels, queries, retention
- [digital_ocean.md](./digital_ocean.md): the VPS
- [services.md](./services.md): adding an HTTP service on green
- [authentik.md](./authentik.md): the identity provider
- [home-manager.md](./home-manager.md) and [rescue-disk.md](./rescue-disk.md)

## home automation

- [homeassistant.md](./homeassistant.md): config in the repo, dashboards, lights, alerts, rollback
- [zigbee.md](./zigbee.md): the radio, rebuilding the network, availability
- [matter-thread.md](./matter-thread.md): onboarding and debugging

## changes and rules

requirements live in [`openspec/specs`](../openspec/specs), one directory per capability. open changes are in [`openspec/changes`](../openspec/changes) and finished ones in its `archive/`. how we work together is in [AGENTS.md](../AGENTS.md).
