# tailnet-access Specification

## Purpose

define which tailnet nodes may reach which services, so a compromised internet-facing node cannot reach internal services it does not need.

## Requirements

### Requirement: foundry reaches only its required services
foundry SHALL be able to open connections on the tailnet only to green's HTTPS port, green's Foundry VTT port, and green's internal-DNS port. all other tailnet destinations SHALL be refused.

#### Scenario: required ingress works
- **WHEN** a request arrives at foundry's public vhost
- **THEN** foundry proxies it to green over Tailscale and the response is served

#### Scenario: Foundry VTT ingress works
- **WHEN** a request arrives at `foundry.covercash.dev`
- **THEN** foundry proxies it to green's Foundry VTT port over Tailscale and the response is served

#### Scenario: internal zone forwarding works
- **WHEN** foundry's AdGuard replica resolves a `*.chrash.net` name
- **THEN** it reaches green's internal DNS and returns the answer

#### Scenario: database is unreachable from foundry
- **WHEN** foundry connects to green on port 5432 or to hoss on any port
- **THEN** the connection is refused or times out

### Requirement: Administrative reach is preserved
the operator's own devices and green SHALL keep the access they need to manage and monitor foundry.

#### Scenario: monitoring and sync
- **WHEN** Prometheus on green scrapes foundry and AdGuard sync pushes to foundry
- **THEN** both succeed

#### Scenario: administration
- **WHEN** the operator connects to foundry over SSH from a tailnet device
- **THEN** the connection succeeds

### Requirement: Policy changes are tested before they apply
the tailnet policy SHALL include tests asserting the allowed and denied connections for foundry and for the radio.

#### Scenario: a policy that breaks ingress
- **WHEN** an edit would deny foundry's access to green on port 443
- **THEN** the policy tests fail and the change is not saved

#### Scenario: a policy that cuts off the radio
- **WHEN** an edit would deny green's access to the radio's Zigbee port
- **THEN** the policy tests fail and the change is not saved

### Requirement: The radio has no outbound tailnet access
the SLZB-MR1U radio SHALL be tagged `tag:iot`, and that tag SHALL carry no grants, so the radio cannot open connections to any other tailnet node.

#### Scenario: radio to green
- **WHEN** the radio connects to green on port 5432, 22, or 443
- **THEN** the connection is refused or times out

#### Scenario: radio to hoss
- **WHEN** the radio connects to hoss on port 22 or 11434
- **THEN** the connection is refused or times out

### Requirement: The radio stays reachable and does not expire
the operator's devices and green SHALL keep reaching the radio's Zigbee, Thread, and web UI ports, and the radio's node key SHALL NOT expire.

#### Scenario: green's services
- **WHEN** zigbee2mqtt and `otbr` on green connect to the radio's ports
- **THEN** both stay connected after the radio is tagged

#### Scenario: operator access
- **WHEN** the operator requests the radio's web UI from a tailnet device
- **THEN** the page loads

#### Scenario: key expiry
- **WHEN** the radio's machine entry is viewed in the admin console
- **THEN** it shows key expiry disabled
