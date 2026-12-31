# Authentik Module

This module provides the configuration for **Authentik**, the central Identity Provider (IdP) for the homelab.

## Overview

Authentik manages authentication and authorization across the infrastructure, providing a unified Single Sign-On (SSO) experience via OIDC and SAML. It acts as the bridge between low-level system identities and high-level service access.

## Architecture: The Identity Stack

Authentik is positioned as the **Tier 2 Identity Layer** within the home lab architecture:

| Tier | Role | Description |
| :--- | :--- | :--- |
| **Tier 1** | **Source of Truth** | Primary credentials (e.g., local system users, primary email accounts) used to authenticate administrators to Authentik itself. |
| **Tier 2** | **Identity Orchestration** | **Authentik**. Centralizes identity, handles MFA, and issues tokens (OIDC/SAML) to downstream services. |
| **Tier 3** | **Downstream Services** | Applications (e.g., SilverBullet, Grafana, Immich) that delegate authentication to Authentik. |

## Module Usage

### Enabling the Module

To enable Authentik in your NixOS configuration, add the module to your `imports` list:

```nix
{
  imports = [
    ./modules/authentik
  ];
}
```

### Configuration Options

The module provides the following configuration options (examples):

| Option | Description | Default |
| :--- | :--- | :--- |
| `services.authentik.domain` | The FQDN used for the Authentik interface (e.g., `auth.green.chrash.net`). | `""` |
| `services.authentik.secretKey` | The secret key for signing session cookies and tokens. | `""` (Required) |
| `services.authentik.outpost.enabled` | Whether to deploy an Authentik Outpost for proxying. | `true` |

> [!IMPORTANT]
> Sensitive values like `secretKey` should be managed via **sops-nix** or a similar secret management tool.

## Guide: Setting up SilverBullet OIDC Client

To integrate SilverBullet with Authentik, follow these steps:

### 1. Authentik Configuration
1. Log in to the Authentik Admin interface.
2. Navigate to **Resources** > **Providers** and create a new **OAuth2/OpenID Connect Provider**.
   - **Name**: `SilverBullet`
   - **Redirect URIs**: `https://silverbullet.green.chrash.net/api/auth/oidc/callback`
   - **Signing Key**: Select your default certificate.
3. Navigate to **Resources** > **Applications** and create a new Application.
   - **Name**: `SilverBullet`
   - **Slug**: `silverbullet`
   - **Provider**: Select the `SilverBullet` provider created in the previous step.
4. Copy the **Client ID** and **Client Secret** from the Provider settings.

### 2. SilverBullet Configuration
Update your SilverBullet configuration to use the new OIDC provider. In your NixOS module (or via the `silverbullet` service config):

```nix
services.silverbullet = {
  enable = true;
  # ... other config
  config = {
    auth = {
      providers = [
        {
          type = "oidc";
          name = "authentik";
          client_id = "<YOUR_CLIENT_ID>";
          client_secret = "<YOUR_CLIENT_SECRET>";
          issuer_url = "https://auth.green.chrash.net/application/o/silverbullet/";
        }
      ];
    };
  };
};
```

*Note: Replace `<YOUR_CLIENT_ID>`, `<YOUR_CLIENT_SECRET>`, and the `issuer_url` with your actual Authentik instance details.*
