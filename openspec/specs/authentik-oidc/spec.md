# authentik-oidc Specification

## Purpose

Define the deployment and configuration of Authentik as a Tier 2 identity provider in the NixOS home lab, providing OIDC for users and machine-to-machine authentication for the SilverBullet API.

## Requirements

### Requirement: Containerized deployment via NixOS
Authentik SHALL be deployed as a set of OCI containers managed by `virtualisation.oci-containers` in the NixOS configuration.

#### Scenario: NixOS rebuild
- **WHEN** `nixos-rebuild switch` is executed
- **THEN** the Authentik OCI containers are pulled and started according to the defined Nix configuration

### Requirement: User authentication via OIDC
Authentik SHALL serve as an OpenID Connect (OIDC) provider for user-facing applications in the home lab.

#### Scenario: User login to a service
- **WHEN** a user attempts to authenticate with a service that supports OIDC
- **THEN** Authentik handles the authentication flow and provides identity tokens to the service

### Requirement: Machine authentication via Client Credentials
Authentik SHALL support the Client Credentials flow to allow the SilverBullet API to authenticate programmatically.

#### Scenario: SilverBullet API access
- **WHEN** the SilverBullet API uses a client ID and client secret to request an access token
- **THEN** Authentik issues a valid JWT access token for the SilverBullet service identity

### Requirement: Tier 2 Identity Architecture
Authentik SHALL function as a Tier 2 identity provider, relying on Tier 1 credentials (e.g., primary email or local accounts) for its own administration/authentication while providing downstream identity to Tier 3 services.

#### Scenario: Tier 2 role verification
- **WHEN** a Tier 3 service requests identity from Authentik
- **THEN** Authentik acts as the source of truth for that service's identity context
