# Design

## Context

Home Assistant keeps two dashboards in `.storage`: `Overview` (`lovelace`, 16.1 kB, the default) and `Map` (154 B, just `strategy: {type: map}`), both storage mode. one custom card is registered in `lovelace_resources`: `weather-radar-card`, loaded from `/local/community/weather-radar-card/`, the only entry under `www/community`. the dashboard's file is in `~/temp/ha-export/storage` on green.

`Overview` has six views. view 0 (the default view) holds about eleven cards, among them a `car` grid. view 1 is a light card on `light.all_lights`. views 2 to 4 are statistics and history graphs and glances. view 5 is a `sections` view with `accounts` (bank, card, retirement and brokerage balance sensors, from the `simplefin` integration) and `graphs`. the file has no tokens or secrets.

the repo is public, so balances, account names and the car's sensors must not be committed.

Home Assistant's dashboard docs (version 2026.12.3) describe YAML dashboards added through `lovelace.dashboards.<url_path>` next to a UI-configured main dashboard, with `mode: yaml`, `filename`, `title`, `icon`, `show_in_sidebar` and `require_admin`. custom card scripts go in `lovelace.resources` and only take effect with `lovelace.resource_mode: yaml`. a dashboard's `url_path` needs a hyphen (`lovelace` is allowed for compatibility). the docs say an edited YAML file shows after the dashboard's Refresh, and resources after Reload resources. the docs do not say whether a changed `dashboards:` key needs a restart; the deploy restarts the container anyway.

## Goals / Non-Goals

**Goals:**
- the public cards are in the repo and rendered from it
- no private data is committed
- stale entity ids are fixed or listed
- rollback is one revert

**Non-Goals:**
- the finance view and the car card (they stay UI-managed)
- the `Map` dashboard
- making a YAML dashboard the default (the docs don't say it is possible)
- the UI's resource list beyond what `resource_mode: yaml` replaces

## Decisions

**A new YAML dashboard next to the existing one, not a replacement.** `home-overview` is a new dashboard (the hyphen satisfies the `url_path` rule). the existing `Overview` stays as the default and stays in storage mode, so the finance view and car card keep working with nothing moved before the deploy. the cost is that the public cards exist in both places until you trim `Overview` in the UI. replacing the default instead would mean a YAML default dashboard, which the docs don't describe, and the private cards would need a second UI dashboard created first.

**Cards are copied, with private ones filtered out.** the file is built from views 0 to 4. view 5 and the `car` grid are dropped. the result is checked with a search for `balance`, `forester`, `simplefin` and card digits before anything is committed, and the exported file stays out of the repo. converting to YAML does not change the cards.

**Entity ids are reconciled against the running system.** Prometheus on green serves sensor ids without a token, and friendly names in `modules/zigbee_receiver.nix` give light ids (domain plus the slug of the name). of the 48 non-private ids used, 17 sensors are not in the live list and a few lights could not be checked (Prometheus lists only sensors):
- the Aqara temperature sensors (`sensor.0x00158d000af394f6_*`, `…394f8_*`, `…8b04a887_*`) are waiting to rejoin and have no friendly name yet
- `sensor.0x282c02bfffea5495_power`, `…ec78bf_energy`, `…ec78bf_power`, `…ec84f8_power`: the first two are old ids of devices that now have names, the last is unnamed
- `sensor.office_office_desk_power_plug_*` is now `sensor.office_desk_power_plug_*`
- `sensor.south_garage_wall_power_plug_energy` and `sensor.iot_power_2` have no obvious live match
- `light.all_lights` and `light.office_table_lamp` could not be checked

ids with an obvious live match are rewritten, and so are ids of devices that have a friendly name in `modules/zigbee_receiver.nix` but have not rejoined yet (the id is the slug of that name, so it is already determined, for example `server room (1)` gives `sensor.server_room_1_temperature`). the rest were listed for the user, who chose to remove them: `sensor.0x282c02bfffec78bf_*` (an unnamed device), `sensor.iot_power_2`, `light.all_lights` (which also removes the `living room lights` view, whose only content was that light) and `light.office_table_lamp` (the lamp is malfunctioning; it stays in `modules/zigbee_receiver.nix`, only the dashboard references go).

**`resource_mode: yaml`.** the only registered card is `weather-radar-card`, so the switch costs nothing today, and the card's version is pinned in the repo. any card added in the UI later will need an entry in `resources`.

**Pin `weather-radar-card` from `Makin-Things/weather-radar-card`.** the installed script is v4.0.0: its sha256 and size (688276 bytes) match the v4.0.0 release asset exactly, so that is the pin (v4.1.1 is the latest). the source tag does not hold the built script, so the pin is the release's own assets (`weather-radar-card.js` and the images HACS also installs, if the installed directory has them) with `fetchurl`, collected into one directory that is mounted read-only at `www/community/weather-radar-card`. the installed copy on disk is left in place.

**No coordinates in the repo.** the exported radar card carried the exact `center_latitude` and `center_longitude` of the house, which would be public. the card's docs say both default to Home Assistant's own instance location, so they are dropped and the card centres on the home location. nothing needs `secrets.yaml`.

**Files in `homeassistant/dashboards/`, mounted read-only like the rest.** the `lovelace:` block goes in `configuration.yaml` with `resource_mode: yaml`, the one resource, and the one dashboard.

## Risks / Trade-offs

- [the card does not render because the pinned version differs from the installed one] → compare the version before pinning; the installed card is untouched on disk, so rollback is a revert
- [a card still shows unavailable] → expected for the listed ids; they depend on devices that haven't rejoined and on decisions that are yours
- [private data leaks into the repo] → the search in the tasks, and the requirement that the files hold no balance, vehicle or `simplefin` ids. the exported file is never committed
- [UI edits to `home-overview` stop working] → intended, same trade-off as the automations. the raw configuration editor shows the YAML to copy
- [`resource_mode: yaml` hides a card someone adds later in the UI] → noted in `docs/homeassistant.md`
- [`/config/dashboards` does not exist on disk, so podman creates an empty directory there on the first start] → harmless and not removed by a revert, since nothing is written into it
- [a deploy needs a restart for the new `dashboards:` key] → the deploy recreates the container, so it restarts anyway

## Migration Plan

1. build `homeassistant/dashboards/home-overview.yaml` from the export, with private cards removed and ids fixed; search it
2. read the card's installed version, pin the card, add the mounts and the `lovelace:` block
3. user: `just switch-green`; check `check_config`, open `home-overview`, Refresh, Reload resources
4. trim `Overview` in the UI if wanted

## Rollback

revert the commit and `just switch-green`. the `.storage` dashboards and `www/community` were never touched.
