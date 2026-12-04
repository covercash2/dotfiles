# logging

every host ships its systemd journal to Loki on green with Vector. container stdout is included,
since `oci-containers` run as `podman-<name>.service` units. query it in Grafana Explore with the
Loki datasource.

config: [`modules/log-shipper.nix`](../modules/log-shipper.nix) for the shipper,
[`modules/green.nix`](../modules/green.nix) for Loki.

## labels

only `host`, `unit`, and `level` are labels. everything else from the journal is in the log body
as JSON, so filter it with `| json`.

## queries

```logql
{host="hoss"}
{host="hoss", unit="hermes-agent.service"}
{host="foundry", level="error"}
{unit=~"podman-.*"} |= "timeout"
{host="green"} | json | _SYSTEMD_UNIT="caddy.service" | line_format "{{.MESSAGE}}"
```

## retention and storage

- logs older than 30 days are deleted by the Loki compactor
- data lives in `/var/lib/loki` on green
- Loki listens on `127.0.0.1:3100` only. hosts reach it at `https://loki.green.chrash.net` through
  Caddy, which answers `403` to anything outside the tailnet. Loki itself has no authentication

## secrets in logs

the journal is shipped as-is, so anything a service logs, including tokens, is stored for 30 days
and readable by anyone on the tailnet who can reach Grafana or Loki. there is no scrubbing.

## outages

if Loki is unreachable, Vector buffers to disk (limit set by `services.log-shipper.bufferMaxBytes`)
and then stops reading the journal. it resumes from its checkpoint when Loki returns. entries
rotated out of the journal during a very long outage are lost.
