# Design

## Context

Grafana's `settings.security` in `modules/green.nix` holds `admin_user`, `admin_password = "admin"`, and `secret_key = "change_this_secret_key_for_production"`. `admin_password` only seeds the first database; the existing admin account keeps its stored password. `secret_key` encrypts secure fields stored in Grafana's database. green already manages secrets with `sops` in `modules/sops.nix` and `secrets/green.yaml`, with per-secret owners. Grafana's datasources are provisioned from Nix with no secure fields. zigbee2mqtt on green is version 2.14, whose journal shows no "allowing new devices to join" message, and 2.x removed the `permit_join` option.

## Goals / Non-Goals

**Goals:**
- no usable secret in the repo
- an honest zigbee2mqtt config

**Non-Goals:**
- rotating the live admin password (it is not the repo's literal)
- changing how zigbee devices are paired in practice

## Decisions

**Grafana's `$__file{}` provider with sops files.** Grafana reads a setting from a file path via `$__file{/run/secrets/...}`, so the values never enter the Nix store. secrets are owned by the `grafana` user with mode `0400`, like the other secrets in `modules/sops.nix`.

**Treat `secret_key` as a one-time change.** anything encrypted with the old key is unreadable afterward. the provisioned datasources hold no secrets, so the expected loss is nothing. check the database for stored secure data first rather than assume.

**Delete `permit_join`, then verify behavior.** the option is documented as removed in 2.x. removing it makes the config say what is true, and a check of the bridge's reported state proves joining is off.

## Risks / Trade-offs

- [secure data stored under the old key, such as UI-created datasources or service-account tokens] → count them first; if any exist, re-create them after the switch or migrate with Grafana's secrets-migration command
- [Grafana fails to start if a secret file is missing] → the sops secrets exist before the Grafana unit starts; verify the unit is active after deploy
- [I cannot read `secrets/green.yaml` plaintext] → the operator adds the two secret values with `sops`; the tasks mark that step
