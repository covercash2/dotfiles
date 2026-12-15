# dns-resilience Specification

## Purpose

define how DNS and fixed addresses survive the loss of a single host or a router restart, so one machine going down does not take name resolution with it.

## Requirements

### Requirement: DNS survives the loss of one resolver host
tailnet devices SHALL have at least two global resolvers on different hosts, and each host's own resolver SHALL have at least two upstreams.

#### Scenario: green's resolver is down
- **WHEN** AdGuard on green is stopped
- **THEN** hoss still resolves public names such as `github.com`

#### Scenario: one upstream unreachable on foundry
- **WHEN** one of foundry's configured upstream resolvers does not answer
- **THEN** foundry still resolves public names

### Requirement: Fixed-address dependencies keep their addresses
the Zigbee/Thread radio and green SHALL keep the same LAN address across router and device restarts.

#### Scenario: router restart
- **WHEN** the router restarts and the radio and green renew their leases
- **THEN** each receives the same address as before

#### Scenario: radio consumers reconnect
- **WHEN** the radio restarts
- **THEN** zigbee2mqtt and the Thread border router reconnect at the same address without configuration changes
