# grafana-secrets Specification

## Purpose

define where Grafana's admin credentials and signing key come from, so no usable secret is stored in the repository and a fresh install cannot start with default credentials.

## Requirements

### Requirement: Grafana secrets come from encrypted storage
Grafana's admin password and secret key SHALL be read at runtime from `sops`-managed files. the repository SHALL NOT contain either value in plaintext.

#### Scenario: repository search
- **WHEN** the repository is searched for Grafana's `admin_password` and `secret_key` settings
- **THEN** each refers to a secret file path and none holds a literal value

#### Scenario: existing login keeps working
- **WHEN** the operator logs in to Grafana after the change with the password they used before
- **THEN** the login succeeds

### Requirement: A new Grafana instance has no default credentials
an instance created from an empty database SHALL NOT accept `admin` with the password `admin`.

#### Scenario: empty database
- **WHEN** Grafana starts with an empty data directory and the sops secrets in place
- **THEN** a login with `admin:admin` fails and a login with the configured password succeeds
