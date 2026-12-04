# central-logging Specification

## Purpose

collect system and container logs from every NixOS host into one queryable store on green, so cross-host debugging does not require `ssh` and per-host `journalctl`.

## Requirements

### Requirement: Hosts ship journal logs to green
each of hoss, foundry, and green SHALL forward its systemd journal to the central log store on green.

#### Scenario: service log is queryable centrally
- **WHEN** a systemd unit on hoss writes a log line
- **THEN** the line is retrievable from the central store, labeled with host `hoss` and the unit name, within one minute

#### Scenario: container logs are included
- **WHEN** an `oci-containers` container on foundry writes to stdout
- **THEN** the line is retrievable from the central store, labeled with host `foundry` and the container's unit name

### Requirement: Shipping tolerates central store downtime
a host's log shipper SHALL buffer undelivered logs on disk and resume delivery when the store is reachable again.

#### Scenario: green restarts
- **WHEN** the central store on green is unavailable for five minutes and then returns
- **THEN** logs written by other hosts during the outage are delivered afterward without duplication of the whole backlog

#### Scenario: buffer is bounded
- **WHEN** the outage outlasts the buffer limit
- **THEN** the shipper stops reading new entries from the journal, resumes from its last position when the store returns, and the shipper's disk usage stays within the configured limit

### Requirement: Log labels are low cardinality
shipped logs SHALL carry only the labels `host`, `unit`, and `level`. all other journal fields SHALL stay in the log body.

#### Scenario: label set is fixed
- **WHEN** logs from any host are ingested
- **THEN** each stream's label names are a subset of `host`, `unit`, and `level`

### Requirement: Logs are retained for a bounded period
the central store SHALL delete logs older than 30 days and SHALL NOT grow without bound.

#### Scenario: old logs are removed
- **WHEN** a log entry is older than 30 days and the compactor has run
- **THEN** the entry is no longer returned by queries

### Requirement: Ingest is reachable only over Tailscale
the store SHALL be reachable over HTTPS at `https://loki.green.chrash.net`, only from Tailscale and from green itself. it SHALL NOT be reachable on any other network address or port.

#### Scenario: tailnet host can push
- **WHEN** a shipper on hoss pushes logs to `https://loki.green.chrash.net`
- **THEN** the certificate verifies and the push succeeds

#### Scenario: LAN host cannot push
- **WHEN** a non-Tailscale client connects to port 3100 on green's LAN address, or requests `https://loki.green.chrash.net`
- **THEN** the port connection is refused or dropped, and the HTTPS request gets `403` with no log data

### Requirement: Logs are queryable from Grafana
Grafana on green SHALL provide a Loki datasource, provisioned declaratively, without changing the default datasource.

#### Scenario: explore logs
- **WHEN** a user opens Explore in Grafana and selects the Loki datasource
- **THEN** they can filter by `host` and `unit` and see recent logs

#### Scenario: default datasource unchanged
- **WHEN** a user opens a new panel in Grafana
- **THEN** Prometheus is still the default datasource
