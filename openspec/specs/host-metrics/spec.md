# host-metrics Specification

## Purpose

define how hosts export system metrics to Prometheus and who may reach the exporter, so system metrics are not published to the LAN or the internet.

## Requirements

### Requirement: Metrics come from a native service
each host SHALL export system metrics through the NixOS node exporter module, and SHALL NOT run it as a container image.

#### Scenario: no exporter container
- **WHEN** the evaluated configuration of green, hoss, and foundry is inspected
- **THEN** none defines a `node_exporter` container

#### Scenario: scrape targets stay healthy
- **WHEN** Prometheus on green queries `up` for the green, hoss, and foundry system jobs
- **THEN** all three are `1`

### Requirement: The exporter is reachable only over Tailscale or locally
port 9100 SHALL be reachable only from the host itself and from tailnet addresses.

#### Scenario: internet client on foundry
- **WHEN** a client outside the tailnet connects to port 9100 on foundry's public address
- **THEN** the connection is refused or dropped

#### Scenario: LAN client on hoss
- **WHEN** a LAN client without Tailscale connects to port 9100 on hoss's LAN address
- **THEN** the connection is refused or dropped

### Requirement: A host runs no container runtime only for metrics
a host whose only container is the metrics exporter SHALL NOT enable a container runtime.

#### Scenario: foundry has no containers
- **WHEN** foundry's evaluated configuration is inspected
- **THEN** podman is disabled and no container is defined
