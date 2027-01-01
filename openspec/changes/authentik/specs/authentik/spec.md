# Spec Delta

## Purpose

define how Authentik, the homelab's OIDC identity provider, is exposed, configured and kept, so it is reachable only over Tailscale, holds no secrets in the Nix store, runs a known version, keeps its data and adds no new database exposure.

## ADDED Requirements

### Requirement: Authentik is reachable only through the tailnet-only vhost
every Authentik listener SHALL bind green's loopback interface only, and Authentik SHALL be served at `authentik.green.chrash.net` behind the tailnet-only Caddy vhost.

#### Scenario: tailnet client
- **WHEN** a tailnet device requests `https://authentik.green.chrash.net`
- **THEN** it receives the Authentik login page

#### Scenario: non-tailnet client
- **WHEN** a client outside Tailscale requests `https://authentik.green.chrash.net`
- **THEN** it receives `403`

#### Scenario: LAN client on an Authentik port
- **WHEN** a LAN client connects to green on port 9000, 9443, 9300, 9001 or 9301
- **THEN** the connection is refused or dropped

#### Scenario: listening sockets
- **WHEN** the listening sockets on green are inspected
- **THEN** every Authentik listener is bound to `127.0.0.1` or `::1`

### Requirement: Secrets stay out of the Nix store and the unit files
the Authentik secret key and the bootstrap admin password SHALL come from `sops`, and SHALL NOT appear in the Nix store or in any unit file.

#### Scenario: store and unit files
- **WHEN** the Nix store paths of the running system and its unit files are searched for the value of each secret
- **THEN** no file contains it

#### Scenario: secrets at runtime
- **WHEN** Authentik starts
- **THEN** it reads the secrets from a file rendered under `/run`

### Requirement: The Authentik version is pinned
the Authentik version SHALL be fixed by the flake lock, and SHALL NOT move when the flake's other inputs are updated.

#### Scenario: flake update
- **WHEN** `nix flake update` is run
- **THEN** the Authentik input stays on its pinned release

#### Scenario: version
- **WHEN** the running Authentik version is read from the admin interface
- **THEN** it equals the pinned release

### Requirement: Authentik data survives restarts and rebuilds
the Authentik database and media SHALL persist when the service is restarted and when green is rebuilt.

#### Scenario: service restart
- **WHEN** the Authentik services are restarted
- **THEN** existing users, providers and applications are still present

#### Scenario: rebuild
- **WHEN** green is rebuilt and switched
- **THEN** existing users, providers and applications are still present

### Requirement: Authentik adds no database listener
Authentik SHALL use green's existing Postgres without any new network listener or network access rule, so Postgres stays reachable only on loopback and green's tailnet address.

#### Scenario: listener addresses
- **WHEN** the listening sockets on green are inspected after Authentik is enabled
- **THEN** port 5432 is bound only to `127.0.0.1` and the tailnet address, as before

#### Scenario: Authentik can use the database
- **WHEN** Authentik has started
- **THEN** its migrations have completed and the login page is served

### Requirement: An application publishes an OIDC discovery document
for an application with an OAuth2/OpenID provider, Authentik SHALL serve the OIDC discovery document at the vhost.

#### Scenario: discovery document
- **WHEN** a tailnet client requests `https://authentik.green.chrash.net/application/o/<slug>/.well-known/openid-configuration` for a configured application
- **THEN** it receives a JSON document whose `issuer` is under `https://authentik.green.chrash.net`

### Requirement: The first administrator comes from a secret
on first start, Authentik SHALL create its administrator account from the bootstrap password in `sops`, and there SHALL be no default or well-known credential.

#### Scenario: first login
- **WHEN** the operator logs in as `akadmin` with the bootstrap password after the first start
- **THEN** login succeeds

#### Scenario: no default credential
- **WHEN** a login with any password other than the bootstrap password is attempted for `akadmin`
- **THEN** it fails
