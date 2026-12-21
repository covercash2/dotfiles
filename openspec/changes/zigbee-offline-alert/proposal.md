# Proposal

## Why

nothing reports a Zigbee device that has gone quiet. `LowSensorBattery` can't see it either, because a sensor whose battery has died goes `unavailable` and exports no battery series. today the only way to find out is to notice a light that doesn't respond.

what is there to work with, read from Prometheus on green:

- `hass_entity_available{entity=...}` is exported for every sensor and is `0` while the entity is `unavailable`. it already shows the button panel, the motion sensors and `sensor.0xa4c13812d9bd371a_illuminance_lux` at `0`
- `sensor.zigbee2mqtt_bridge_version` and the SLZB radio's `sensor.slzb_mr1u_*` entities are in the same metric, so a stopped bridge or an unreachable radio is visible too
- lights are not exported (the scrape is `sensor` only), but every mains light and plug has a `sensor.<name>_power` entity that goes `unavailable` with the device

one thing makes the metric unusable today: zigbee2mqtt's availability timeouts are 1 minute for both mains devices and sleeping battery devices (`modules/zigbee_receiver.nix`, with a TODO). a battery sensor that reports every hour is marked offline 59 minutes in every hour, so an alert on it would fire all day.

## What Changes

- raise the availability timeouts in `modules/zigbee_receiver.nix`: mains devices (pinged) to 10 minutes, battery devices to 25 hours (zigbee2mqtt's defaults), and drop the TODO
- add three rules to `modules/alerting.nix`, next to `LowSensorBattery`, all through the existing Alertmanager and ntfy path:
  - `ZigbeeDeviceUnavailable`: one representative entity per home device, selected by name, `hass_entity_available == 0` for 1 hour, warning
  - `ZigbeeBridgeDown`: the bridge or the radio entity unavailable for 5 minutes, critical
  - an inhibit rule in Alertmanager so a down bridge silences the per-device alerts, since every device goes unavailable with it
- document the alert and how to add a device to it in `docs/homeassistant.md`
- record the behavior in the spec

## Capabilities

### New Capabilities

### Modified Capabilities
- `homeassistant-config`: adds requirements that an unavailable home device and a down Zigbee bridge are reported

## Impact

- `modules/zigbee_receiver.nix`: zigbee2mqtt restarts on deploy. devices keep their pairing and rejoin state; only the availability bookkeeping changes
- `modules/alerting.nix`: Prometheus reloads its rules and Alertmanager restarts with the new inhibit rule
- on the first deploy, every device that has not rejoined yet is `unavailable` and will alert after an hour. that is correct, and it is also a reason to deploy after the rejoin is finished (about 10 of 20 devices are still out)
- the Z-Wave motion sensors (`motion_sensor`, `garage_motion_sensor`) are unavailable now too. they are not Zigbee, but they are home sensors that a dead battery silences, so they are included by name. the Z-Wave hub shows `0` as well, so that may be the actual cause
- out of scope: alerting on phones, laptops and the kiosk, the sleep and wake times, the Home Assistant UI, and `light.office_table_lamp` (malfunctioning, left out of Home Assistant on purpose)
- the repo is public: the rule names only the home devices, never finance, vehicle or account entities
