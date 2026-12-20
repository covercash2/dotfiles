# Tasks

## 1. Repo files

- [x] 1.1 create `homeassistant/` with `configuration.yaml`, `automations.yaml`, `scenes.yaml`, `scripts.yaml` and `pyscript/` copied from `ssh green` `~/temp/ha-export`, and grep them for anything that looks like a secret
- [x] 1.2 in `automations.yaml`, rewrite the `button panel` triggers as `trigger: mqtt` on `zigbee2mqtt/button panel/action` with payloads `1_single` and `2_single`, keeping the id, alias and actions
- [x] 1.3 in `scripts.yaml`, drop `living_room_presence`
- [x] 1.4 in `modules/zigbee_receiver.nix`, set `friendly_name = "button panel"` for `0xf4b3b1fffee7b489`

## 2. Nix

- [x] 2.1 pin `frigate` 5.15.6, `dreame_vacuum` v2.0.3 and `pyscript` 2.1.1 with `fetchFromGitHub` (tags, with hashes) in `modules/homeassistant.nix`
- [x] 2.2 add read-only mounts for the five repo files and `pyscript/`, and for each integration's `custom_components/<name>`
- [x] 2.3 `git add -N homeassistant/` so the flake sees the new files
- [x] 2.4 evaluate green: `nix eval .#nixosConfigurations.green.config.virtualisation.oci-containers.containers.homeassistant.volumes`, and check the mounts are `:ro` and the paths match `/config`

## 3. Check on green before deploy

- [x] 3.1 user: `sudo ls /mnt/space/homeassistant/config` and confirm `themes` is absent or present, and that every mount target exists
- [x] 3.2 verify the three pinned tags' `manifest.json` versions match the ones in `~/temp/ha-export/custom_components/<name>/manifest.json`

## 4. Deploy and verify

- [x] 4.1 user: `just switch-green`
- [x] 4.2 user: `sudo podman exec homeassistant python -m homeassistant --script check_config -c /config` reports no errors
- [x] 4.3 verify the container's `/config/automations.yaml` is the repo's file and is read-only, and that saving an automation in the UI is refused
- [x] 4.4 verify the scenes and scripts list, run the `lights off` scene, and verify the Frigate, Dreame Vacuum, Pyscript, MQTT, Matter, OTBR and Prometheus integrations are loaded
- [x] 4.5 verify `.storage`, `secrets.yaml` and the history are unchanged: dashboards still load and entity history is still there
- [ ] 4.6 when the panel has rejoined as `button panel`, press button 1 and 2 and verify the scenes run

## 5. Docs and record

- [x] 5.1 write `docs/homeassistant.md`: what is in the repo and what stays on disk, how to change an automation (edit, deploy, and the UI's "edit in YAML" for drafting), the failed save, how to update an integration pin, rollback. link the module and spec rather than copying them
- [x] 5.2 link it from `docs/topology.md`
- [ ] 5.3 once verified, delete `~/temp/ha-export` on green
