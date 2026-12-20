# Design

## Context

the automations are in `homeassistant/automations.yaml` and the scenes in `homeassistant/scenes.yaml`, both mounted read-only ([`modules/homeassistant.nix`](../../../modules/homeassistant.nix)). what each runs today:

| automation | trigger | scene |
|---|---|---|
| `not home` | person `home` to `not_home` | `scene.dim_lights`, 20 s |
| `getting home` | person `not_home` to `home` | `scene.living_room_lanterns`, 30 s |
| `go to sleep` | daily 22:00 | `scene.dim_lights`, 60 s |
| `wake up` | daily 05:14 | `scene.living_room_lanterns`, 60 s |
| `button panel` | MQTT action `1_single` / `2_single` | `dim_living_room`, `living_room_lanterns` or `lights_off` |

the scenes are UI snapshots. `dim lights` holds `unavailable` for five lights. `lights off` leaves most lights on at 10% and the garage lights on at full. `scene.living_room_lanterns` is the entity id of the scene named `full lights`; the name `full lights` would give `scene.full_lights`, so that id comes from Home Assistant's registry in `.storage`.

the lights, from the friendly names in [`modules/zigbee_receiver.nix`](../../../modules/zigbee_receiver.nix): `light.tree_light_left`, `_center`, `_right`, `light.kitchen_light`, `light.bedroom_lamp`, `light.office_shelf_lamp`, `light.couch_lamp`, and `light.garage_garage_light_east` and `_west` (not Zigbee). `light.office_table_lamp` is left out on purpose.

Prometheus on green scrapes Home Assistant's sensor domain, and Alertmanager sends to ntfy ([`modules/alerting.nix`](../../../modules/alerting.nix)).

## Goals / Non-Goals

**Goals:**
- each scene does what its name says
- the automations do what the user described, and fail visibly when something is missing
- a low battery in a home sensor reaches ntfy

**Non-Goals:**
- the sleep and wake times (22:00 and 05:14 are kept; the user hasn't confirmed them)
- a Zigbee-offline alert, vacuum automations, motion lights, car or lock automations
- the Home Assistant UI

## Decisions

**Scenes written by hand.** each scene lists lights with `state` and `brightness` and nothing else: no colour, no capability attributes. a scene has an explicit `id`. the file shrinks from 13.8 kB to a few dozen lines, and a scene can no longer capture `unavailable`.

**Entity ids come from names, so names and ids must agree.** Home Assistant derives a YAML scene's entity id from its `name` the first time the `id` is seen, and keeps it afterwards, in `.storage`. so:
- `dim lights` and `dim living room` keep their ids and names, so their registry entries still match (`scene.dim_lights`, `scene.dim_living_room`)
- `full lights` gets a new `id`, so its entity becomes `scene.full_lights` from the name, and the automations call that instead of `scene.living_room_lanterns`
- `shut it down` is new (`scene.shut_it_down`), and the old `lights off` is removed
- the old `full lights` and `lights off` registry entries become unused and show as unavailable in the UI until removed. nothing refers to them. the old `lights off` entity is displayed as "shut it down" (a name set in the UI), the same as the new scene, so the two look alike until the old one is removed

the current entity ids for the two kept scenes are inferred from their names, not read, so a first task has you list them in Developer tools, States.

**`shut it down` includes the garage lights.** it turns off every light listed above and `remote.imax` and `media_player.imax`. alternatives were leaving the garage on, or off only for the living area. recommended: shut it down, so the scene means what it says and nobody has to remember an exception. the garage lights come back through `full lights` on an arrival after dark.

**Leaving turns the lights off.** `not home` runs `shut it down`. recommended because nobody is home. the alternative is dimming as it does today, which the user can pick instead.

**Arriving only after dark.** `getting home` gets a state condition on `sun.sun` being `below_horizon`. in daylight it does nothing, which also keeps the garage lights out of the daytime case. alternative: run a dimmer scene in daylight. not needed.

**Night and morning.** `go to sleep` runs `shut it down` with a 60 s transition, so it fades out. `wake up` runs `full lights` with a 60 s transition, so it fades in. one thing to know: `full lights` includes the bedroom lamp and both garage lights at about full brightness at 05:14. a separate `morning` scene limited to the living area would avoid that. recommended as a follow-up if the garage or bedroom coming on is unwanted, and not added now, since the user asked for the fade, not a different scene.

**The button panel.** button 1 keeps its two scenes (`dim_living_room`, `full lights`). button 2 runs `shut it down` when the lanterns are on, as before, and `full lights` when they are off. the old `scene.lights_off` is replaced by `scene.shut_it_down`.

**Low battery as a Prometheus rule, not a Home Assistant automation.** Prometheus already scrapes Home Assistant and Alertmanager already sends to ntfy, so a rule in `modules/alerting.nix` needs no notification service set up inside Home Assistant (none is declared in the repo). the metric is `hass_sensor_battery_percent{entity=...}`. it covers every battery Home Assistant knows: the phone, the iPad and the MacBook export it too. the rule therefore selects the home sensors by name (`motion_sensor`, `garage_motion_sensor`, `button_panel`, `server_room_1`, `bedroom_temp_0`, `office_temp_2`), `< 20` for 30 minutes, warning severity. a new sensor needs its name added to the rule.

## Risks / Trade-offs

- [a battery that dies makes its sensor `unavailable`, and an unavailable sensor exports nothing, so the alert never fires] → known gap. it is the Zigbee-offline alert's job, which is out of scope here
- [`scene.dim_lights` / `scene.dim_living_room` are not what the names imply] → the first task reads the ids, and a mismatch is fixed in the file before deploy
- [the old scene entities remain as unavailable entries] → harmless; remove them in the UI after the deploy
- [no automation test] → the verification is by hand from Developer tools, see the task list. nothing here can be checked without Home Assistant's API, which this session has no token for
- [the sun condition hides an arrival that matters] → it only affects arrivals in daylight. the sun entity is part of `default_config`

## Migration Plan

1. user: list `scene.*` entity ids, to confirm the two kept scenes
2. write `scenes.yaml`, update `automations.yaml`, add the alert rule, build green
3. user: commit with `jj`, `just switch-green`, run `check_config`
4. user: verify from Developer tools: turn each scene on, trigger each automation, check the Home Assistant log
5. user: remove the two orphaned scene entities in the UI

## Rollback

revert the commit and `just switch-green`. the files on disk were never touched, so Home Assistant reads the old scenes and automations again. remove the new alert by reverting `modules/alerting.nix`.
