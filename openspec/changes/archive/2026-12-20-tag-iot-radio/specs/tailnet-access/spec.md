# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Policy changes are tested before they apply
the tailnet policy SHALL include tests asserting the allowed and denied connections for foundry and for the radio.

#### Scenario: a policy that breaks ingress
- **WHEN** an edit would deny foundry's access to green on port 443
- **THEN** the policy tests fail and the change is not saved

#### Scenario: a policy that cuts off the radio
- **WHEN** an edit would deny green's access to the radio's Zigbee port
- **THEN** the policy tests fail and the change is not saved
