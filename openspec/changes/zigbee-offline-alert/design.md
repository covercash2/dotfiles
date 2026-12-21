# Design

## Context

Prometheus on green scrapes Home Assistant's `sensor` domain at `/api/prometheus` (job `homeassistant`, [`modules/green.nix`](../../../modules/green.nix)). Alertmanager sends to ntfy ([`modules/alerting.nix`](../../../modules/alerting.nix)). `LowSensorBattery` already uses this path.

observed on green, read-only:

| series | what it gives |
|---|---|
| `hass_entity_available{entity}` | 156 sensor entities, `1` available, `0` unavailable |
| `hass_sensor_battery_percent` | only entities that currently have a battery value |
| `sensor.zigbee2mqtt_bridge_version` | `1` while the bridge is publishing |
| `sensor.slzb_mr1u_connection_mode` and siblings | `1` while the radio's integration reaches it |
| `sensor.<light or plug>_power` | `1` for the mains devices that have reported since the last restart, `0` for `office_table_lamp` |

no exporter exists for zigbee2mqtt or Mosquitto, and none is needed: Home Assistant already turns zigbee2mqtt's availability topics into entity availability.

the lights are not in the scrape (`include_domains: sensor`), so a light is watched through its `_power` sensor. `docs/zigbee.md` notes that power and energy sensors stay unavailable after a restart until the device next reports, which the `for` below has to cover.

availability in zigbee2mqtt is set in `modules/zigbee_receiver.nix`: `active.timeout = 1` (mains devices, which it pings) and `passive.timeout = 1` (battery devices, which only report when they wake), both in minutes, with a TODO on the passive one.

## Goals / Non-Goals

**Goals:**
- an unavailable home device reaches ntfy, including a sensor whose battery has died
- a down bridge or radio is one alert, not twenty
- no alert fires on a healthy device, which needs the timeouts fixed

**Non-Goals:**
- Zigbee link quality, routing or a mesh map (the z2m frontend has that)
- phones, laptops and the kiosk
- repairing the device: the alert says which one

## Decisions

**Alert on `hass_entity_available`, not an exporter.** the metric exists, so the change is rules and a timeout, with no new service. an MQTT exporter would add a container or module for a fact Home Assistant already holds. recommended.

**Fix the timeouts first.** with `passive.timeout = 1`, a sleeping sensor that reports hourly is `unavailable` for 59 minutes of every hour, so any alert on availability would fire constantly. set `active.timeout = 10` and `passive.timeout = 1500` (25 hours, zigbee2mqtt's own defaults) and remove the TODO. consequence: a battery device that dies is noticed after about 25 hours, not at once. that is the cost of devices that wake rarely, and `for: 1h` on the rule adds a little on top. mains devices are noticed in about 10 minutes plus the hour.

**One representative entity per device, selected by name.** the metric has one series per entity, and a device has several (`_power`, `_energy`, `_voltage`), so selecting all would send five alerts for one dead plug. each device gets the one entity that goes `unavailable` with it:
- lights and plugs: `sensor.<name>_power`
- battery sensors: the battery or main reading (`button_panel_battery`, and the Aqara temperature entities)
- Z-Wave motion sensors: `motion_sensor_battery_level` and `garage_motion_sensor_garage_motion_sensor_battery_level`, because they are the home sensors a dead battery silences

a new device needs adding to the list, same as `LowSensorBattery`. alternative: select every `sensor.*` and exclude the personal devices, finance, the car and the kiosk. rejected, because it breaks silently the other way: a new noisy sensor pages you, and the exclusion list names the private entities in a public repo.

the Aqara and presence entity names are inferred from the friendly names (`server room (1)` and so on), not read. the first task has you list them in Developer tools, States, after the rejoin.

**Thresholds.** `ZigbeeDeviceUnavailable` is `== 0` for `1h`, severity warning. an hour absorbs a restart, a power blip and the "power sensors stay unavailable until the device reports" case. `ZigbeeBridgeDown` is `== 0` for `5m`, severity critical, on `sensor.zigbee2mqtt_bridge_version` and `sensor.slzb_mr1u_connection_mode`. `HostDown` already covers Home Assistant itself being unreachable, so no rule watches for the metric disappearing.

**Inhibit device alerts when the bridge is down.** Alertmanager groups by `alertname` and `instance`, so twenty device alerts are one notification, but it would still read as twenty problems. add an `inhibit_rules` entry: `ZigbeeBridgeDown` (critical) suppresses `ZigbeeDeviceUnavailable` on the same `instance`. the devices all go unavailable with the bridge, so the one critical alert is the whole story.

**Deploy after the rejoin.** the alert is correct about devices that have not rejoined, but about 10 of 20 are still out, so deploying first sends one notification about all of them an hour later. it can go either way; recommended is to finish the rejoin first and then deploy.

## Risks / Trade-offs

- [the inferred entity names don't exist, so a device is never watched] → the first task reads them. a selector that matches no series is silent, so the task also asks Prometheus how many series the regex matches and compares it with the device count
- [a battery device is only caught after about 26 hours] → accepted; it is the sleep interval, not the rule
- [the Z-Wave sensors are unavailable now, so the alert fires on the first deploy] → correct; they are genuinely out. the hub also reads `0`, so the fix may be the hub
- [`passive.timeout = 1500` hides a device that is flapping] → out of scope; the z2m frontend shows it
- [raising the timeouts changes how fast Home Assistant marks a light unavailable, which the scenes depend on] → mains lights stay at 10 minutes, so a scene applied to a dead bulb is skipped for at most that long

## Migration Plan

1. user: after the rejoin, list the entity ids for each home device in Developer tools, States
2. edit `modules/zigbee_receiver.nix` and `modules/alerting.nix`, `promtool check rules`, build green
3. user: commit with `jj`, `just switch-green`
4. verify through Prometheus: all three rules loaded and `inactive`, and each selector matches the expected number of series
5. user: stop one mains device or the bridge briefly and confirm an ntfy alert arrives and the inhibit works, then restore

## Rollback

revert the commit and `just switch-green`. zigbee2mqtt restarts with the 1-minute timeouts and the rules disappear. no device state changes.
