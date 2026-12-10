# network-exposure Specification

## Purpose

define which service interfaces the LAN can reach, so device-control and admin surfaces are available only on the host itself or over Tailscale.

## Requirements

### Requirement: Device-control interfaces are not exposed to the LAN
the AdGuard admin UI, the Matter server websocket, and the OTBR REST and web interfaces on green SHALL be reachable only from green itself.

#### Scenario: LAN client
- **WHEN** a LAN client connects to green on ports 3000, 5580, 8080, or 8081
- **THEN** the connection is refused or dropped

#### Scenario: Home Assistant integrations keep working
- **WHEN** Home Assistant on green talks to the Matter server and OTBR
- **THEN** both integrations stay connected

### Requirement: Internal web UIs are tailnet-only
every green reverse-proxy vhost SHALL answer `403` to clients outside Tailscale and green itself.

#### Scenario: tailnet client
- **WHEN** a tailnet device requests `https://prometheus.green.chrash.net`
- **THEN** it receives the normal response

#### Scenario: non-tailnet client
- **WHEN** a client outside Tailscale requests any green vhost
- **THEN** it receives `403`

#### Scenario: public ingress through foundry
- **WHEN** a request enters through foundry's public vhost
- **THEN** it still reaches green, because foundry connects from a tailnet address

### Requirement: Ollama listens on loopback
the Ollama server on hoss SHALL listen only on the loopback interface.

#### Scenario: listener address
- **WHEN** the listening sockets on hoss are inspected
- **THEN** port 11434 is bound to `127.0.0.1` only

#### Scenario: local consumers
- **WHEN** the Hermes agent on hoss sends a request to Ollama
- **THEN** the request succeeds

### Requirement: Postgres listens only on loopback and the tailnet
Postgres SHALL bind loopback and green's tailnet address only, and SHALL start correctly after a reboot.

#### Scenario: listener addresses
- **WHEN** the listening sockets on green are inspected
- **THEN** port 5432 is bound only to `127.0.0.1` and the tailnet address

#### Scenario: boot ordering
- **WHEN** green reboots
- **THEN** Postgres is active without a manual restart
