# Proposal

## Why

the leave, arrive, night and morning automations exist, but the scenes behind them don't do what their names say:

- `dim lights` was saved while the Zigbee network was down, so it holds `unavailable` for the tree lights, the bedroom lamp and the couch lamp. running it only dims the office shelf lamp and turns the garage lights off. both "leaving" and "go to sleep" run it
- `lights off` leaves the tree, kitchen, bedroom and couch lights on at 10% and turns the garage lights on at full. nothing turns the lights off
- `getting home` fades everything to full at any hour, 3 am included
- `scenes.yaml` is 13.8 kB of UI snapshots with colour attributes nobody needs, and one scene's entity id (`scene.living_room_lanterns` for the scene named `full lights`) exists only in Home Assistant's registry in `.storage`. if the registry were lost, the automations would break without an error

batteries in the motion and temperature sensors are unwatched.

## What Changes

- rewrite the scenes by hand in `scenes.yaml`: only lights, state and brightness, each with an explicit `id`, named so the entity id Home Assistant derives is the one the automations call
- add a real `shut it down` scene (every light off, `remote.imax` and `media_player.imax` off) and retire the misnamed `lights off`
- `not home` runs `shut it down`, `go to sleep` (22:00, unchanged) runs `shut it down` with a 60 s fade, `wake up` (05:14, unchanged) fades in `full lights` over 60 s
- `getting home` only runs when the sun is below the horizon
- the button panel's second button runs `shut it down` instead of the old `lights off`
- add a `LowSensorBattery` alert to `modules/alerting.nix`, selecting the home sensors by name, so it reaches ntfy through the existing Alertmanager path
- record the new behavior in the spec and `docs/homeassistant.md`

## Capabilities

### New Capabilities

### Modified Capabilities
- `homeassistant-config`: adds requirements for the lighting scenes, the leave, arrive, night and morning behavior, and the battery alert

## Impact

- `homeassistant/scenes.yaml`, `homeassistant/automations.yaml`, `modules/alerting.nix`, `docs/homeassistant.md`
- Home Assistant restarts on deploy, since the mounted files change. green's Prometheus config reloads
- two scenes in Home Assistant's registry (the old `full lights` and `lights off` entities) become unused and show as unavailable until you remove them in the UI. nothing refers to them
- the sleep and wake times (22:00, 05:14) are taken from the existing automations and have not been confirmed by the user
- out of scope: a Zigbee-offline alert, vacuum automations, motion lights, anything about the car or locks, and `light.office_table_lamp` (malfunctioning; it stays out of Home Assistant's config)
