# Spec Delta

## MODIFIED Requirements

### Requirement: Ingest is reachable only over Tailscale
the store SHALL be reachable over HTTPS at `https://loki.green.chrash.net`, only from Tailscale and from green itself. it SHALL NOT be reachable on any other network address or port.

#### Scenario: tailnet host can push
- **WHEN** a shipper on hoss pushes logs to `https://loki.green.chrash.net`
- **THEN** the certificate verifies and the push succeeds

#### Scenario: LAN host cannot push
- **WHEN** a non-Tailscale client connects to port 3100 on green's LAN address, or requests `https://loki.green.chrash.net`
- **THEN** the port connection is refused or dropped, and the HTTPS request gets `403` with no log data
