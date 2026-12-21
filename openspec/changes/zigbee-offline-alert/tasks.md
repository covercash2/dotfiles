# Tasks

## 1. Check the current state

- [ ] 1.1 user: after the rejoin, in Developer tools, States, list one entity id per home device: the Aqara sensors (server room, bedroom temp, office temp), the button panel, the living room presence sensor, the power plugs, and confirm the light `_power` ids
- [x] 1.2 read `modules/alerting.nix` and `modules/zigbee_receiver.nix` as they stand, and note the `homelab` rule group and the Alertmanager `route` the new rules join

## 2. Availability timeouts

- [x] 2.1 `modules/zigbee_receiver.nix`: set `availability.active.timeout = 10` and `availability.passive.timeout = 1500`, and remove the TODO
- [x] 2.2 check the other places that read availability (`devices` entries with `availability = true`) still make sense with the new defaults

## 3. Alert rules

- [x] 3.1 `modules/alerting.nix`: add `ZigbeeDeviceUnavailable` on `hass_entity_available{entity=~"…"} == 0`, one entity per device from 1.1, `for: 1h`, severity warning, annotation naming `{{ $labels.entity }}`
- [x] 3.2 add `ZigbeeBridgeDown` on `sensor.zigbee2mqtt_bridge_version` and `sensor.slzb_mr1u_connection_mode`, `for: 5m`, severity critical
- [x] 3.3 add an Alertmanager `inhibit_rules` entry: `ZigbeeBridgeDown` suppresses `ZigbeeDeviceUnavailable` with the same `instance`
- [x] 3.4 check the rules with `promtool check rules`, `nix eval` green's `services.prometheus.rules` and `services.prometheus.alertmanager.configuration`, and `nix build` green

## 4. Docs

- [x] 4.1 `docs/homeassistant.md`: add the two alerts next to `sensor batteries`, say what they cover and what they miss, and how to add a device to the list. link to the module, don't copy the names
- [x] 4.2 `docs/zigbee.md`: note the availability timeouts and why they are not 1 minute. keep it short

## 5. Verify

- [x] 5.1 `git add -N` any new file, then `nix eval` green's drvPath
- [ ] 5.2 user: commit with `jj` and run `just switch-green`
- [ ] 5.3 query Prometheus on green through `ssh green`: the three rules are loaded, `inactive` or `firing` as expected, and `count(hass_entity_available{entity=~"<selector>"})` equals the number of devices listed
- [ ] 5.4 user: stop one mains device (unplug a lamp) or `sudo systemctl stop zigbee2mqtt` briefly, confirm the matching ntfy alert and that stopping the bridge sends only the critical one, then restore
- [ ] 5.5 user: watch for a battery sensor going `unavailable` between reports over a day, which would mean the timeout is still too short
