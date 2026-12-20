# Proposal

## Why

the dashboards are the last part of Home Assistant's day-to-day config that only exists in the UI's storage (`.storage/lovelace*`). a card change can't be reviewed or rolled back, and rebuilding green gives empty dashboards. they also hold stale entity ids: the lights and sensors renamed when the Zigbee network was rebuilt, so cards that point at `light.0xb0ce…` or `sensor.0x00158d…` show "entity not available".

the repo is public, and the Overview dashboard has cards for bank, card, retirement and brokerage balances and for the car. those must not end up in git.

## What Changes

- add a YAML dashboard `home-overview` in `homeassistant/dashboards/`, built from the Overview dashboard's views 0 to 4, with stale entity ids fixed. it is mounted read-only like the other config files
- leave the existing UI-managed `Overview` dashboard alone. it stays the default and keeps the finance view and the car card, so no card has to be moved before the deploy. trim its public cards in the UI later if you want to
- leave `Map` alone: it is only the built-in map strategy, so there is nothing to lose
- pin `weather-radar-card` (upstream `Makin-Things/weather-radar-card`) with `fetchFromGitHub`, mount it read-only under `www/community`, and register it with `lovelace.resource_mode: yaml` and `resources`
- list entity ids the repo can't resolve and let you decide, instead of guessing
- document how to add a dashboard and that private cards stay out of the repo, in `docs/homeassistant.md`

## Capabilities

### New Capabilities

### Modified Capabilities
- `homeassistant-config`: adds requirements that the public dashboard comes from the repo, that private cards stay out of it, and that the custom card is pinned; extends the state requirement to cover the UI-managed dashboards

## Impact

- `modules/homeassistant.nix` (new mounts; the container is recreated, so Home Assistant restarts on deploy)
- `homeassistant/configuration.yaml` (a `lovelace:` block)
- new `homeassistant/dashboards/`, an updated `docs/homeassistant.md`
- `resource_mode: yaml` makes the YAML `resources` list the only source of custom card scripts. the UI's resource list stops applying, and it holds only the radar card
- the declared dashboard can't be edited in the UI. the UI-managed `Overview` and `Map` keep working
- out of scope: moving the private cards into the repo (encrypted or not), the non-root change, and cleaning up Overview in the UI
