# ssh-access Specification

## Purpose

define how every host authenticates SSH logins and throttles failed ones, so an internet-facing host cannot be entered with a guessed password.

## Requirements

### Requirement: SSH accepts public keys only
every host SHALL reject SSH password and keyboard-interactive authentication. the only accepted method SHALL be public key.

#### Scenario: methods advertised to an unauthenticated client
- **WHEN** a client attempts SSH authentication with the `none` method against any host
- **THEN** the server reports `publickey` as the only available method

#### Scenario: password login is refused
- **WHEN** a client with a valid username but no key tries to log in with a password
- **THEN** authentication fails without a password prompt

### Requirement: No plaintext account passwords in the configuration
the repository SHALL NOT define a plaintext initial or default password for any account.

#### Scenario: configuration search
- **WHEN** the repository is searched for `initialPassword` and `password =` assignments on accounts
- **THEN** no plaintext password is found

### Requirement: Failed logins are throttled with escalating bans
fail2ban SHALL ban an address after repeated SSH failures, SHALL lengthen the ban for repeat offenders, and SHALL never ban addresses in the tailnet range.

#### Scenario: repeat offender
- **WHEN** a non-tailnet address is banned, released, and fails again
- **THEN** the second ban is longer than the first

#### Scenario: tailnet address
- **WHEN** a tailnet device repeatedly fails SSH authentication
- **THEN** it is not banned
