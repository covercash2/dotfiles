# Tasks

## 1. Check the current state

- [x] 1.1 user: in Developer tools, States, filter `scene.` and list the entity ids; confirm `scene.dim_lights` and `scene.dim_living_room` exist and see what the old `full lights` and `lights off` entities are called
- [x] 1.2 read `homeassistant/scenes.yaml` and `automations.yaml` as they now stand, and list every `scene.*` entity the automations call

## 2. Scenes

- [x] 2.1 rewrite `homeassistant/scenes.yaml` by hand: `shut it down` (new id), `full lights` (new id), `dim lights` and `dim living room` (existing ids), with only light ids, state and brightness. no entry is `unavailable`. lights: the three tree lights, kitchen, bedroom, office shelf, couch, and the two garage lights; `shut it down` also turns `remote.imax` and `media_player.imax` off
- [x] 2.2 check each scene's entities against the real light ids, and `light.office_table_lamp` is absent

## 3. Automations

- [x] 3.1 `not home` runs `scene.shut_it_down`, 20 s
- [x] 3.2 `getting home` runs `scene.full_lights`, 30 s, with a condition that `sun.sun` is `below_horizon`
- [x] 3.3 `go to sleep` (22:00) runs `scene.shut_it_down`, 60 s; `wake up` (05:14) runs `scene.full_lights`, 60 s
- [x] 3.4 `button panel`: replace `scene.living_room_lanterns` with `scene.full_lights` and `scene.lights_off` with `scene.shut_it_down`
- [x] 3.5 search `homeassistant/` for `living_room_lanterns` scene calls, `lights_off` and `dim_lights` and confirm nothing still calls a retired scene

## 4. Battery alert

- [x] 4.1 add `LowSensorBattery` to `modules/alerting.nix` on `hass_sensor_battery_percent{entity=~"…"}` for the six home sensor names, `< 20` for 30 m, severity warning
- [x] 4.2 `nix eval` green's `services.prometheus.rules`, and `nix build` green to catch a YAML mistake in the rule string

## 5. Verify

- [x] 5.1 `git add -N` any new file, then `nix eval` green's drvPath
- [x] 5.2 user: commit with `jj` and run `just switch-green`
- [x] 5.3 user: `sudo podman exec homeassistant python -m homeassistant --script check_config -c /config` prints no errors
- [x] 5.4 user: in Developer tools, Actions, run `scene.turn_on` for `scene.shut_it_down`, then `scene.full_lights`, then `scene.dim_lights`, and check the lights respond and the log has no errors
- [x] 5.5 user: in Developer tools, Actions, run `automation.trigger` for `not home`, `go to sleep`, `wake up` and `getting home` (with the sun below and above the horizon if possible, or check the condition in the automation's trace) and check the traces
- [x] 5.6 user: press button 1 and button 2 on the panel
- [x] 5.7 verify the alert rule is loaded: `ssh green 'http get http://localhost:9090/api/v1/rules'` lists `LowSensorBattery`
- [x] 5.8 user: remove the unused `full lights` (old) and `lights off` scene entities in the UI

## 6. Docs

- [x] 6.1 `docs/homeassistant.md`: list the scenes and what each automation does, how to add a sensor to the battery alert, and what to test after changing a scene
- [x] 6.2 note the unconfirmed sleep and wake times in the doc
