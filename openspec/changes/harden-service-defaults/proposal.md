# Proposal

## Why

`modules/green.nix` hard-codes Grafana's `admin_password = "admin"` and a placeholder `secret_key = "change_this_secret_key_for_production"`. the live admin password differs (a login with `admin:admin` returned `401`), but the secret key is a publicly known value and a rebuilt instance would start with default credentials. separately, `modules/zigbee_receiver.nix` sets `permit_join = true`, an option zigbee2mqtt 2.x removed. it appears to be ignored, but it reads as an always-open pairing window and hides what the real behavior is.

## What Changes

- read Grafana's admin password and secret key from `sops` secrets instead of literals
- remove the stale `permit_join` option and confirm that device joining is off until explicitly enabled

## Capabilities

### New Capabilities
- `grafana-secrets`: where Grafana's credentials and signing key come from
- `zigbee-pairing`: when new Zigbee devices may join

### Modified Capabilities

## Impact

- `modules/green.nix`, `modules/sops.nix`, `secrets/green.yaml` (encrypted), `modules/zigbee_receiver.nix`
- anything Grafana stored encrypted with the old key becomes unreadable after the key changes (expected to be nothing; see design)
