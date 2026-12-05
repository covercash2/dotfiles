# zigbee-pairing Specification

## Purpose

define when new Zigbee devices may join the network, so pairing is a deliberate, time-limited action and not a standing setting.

## Requirements

### Requirement: Zigbee joining is off by default
after zigbee2mqtt starts, joining of new devices SHALL be disabled. the configuration SHALL NOT carry a standing join option.

#### Scenario: after a restart
- **WHEN** zigbee2mqtt restarts
- **THEN** the bridge reports that joining is disabled

#### Scenario: configuration
- **WHEN** the zigbee2mqtt configuration is inspected
- **THEN** it contains no `permit_join` setting

### Requirement: Pairing is time-limited
when an operator enables joining, it SHALL close on its own after a bounded time.

#### Scenario: operator pairs a device
- **WHEN** the operator enables joining from the zigbee2mqtt frontend and does nothing further
- **THEN** joining is disabled again once the timer expires
