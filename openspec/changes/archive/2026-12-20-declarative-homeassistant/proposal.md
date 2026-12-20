# Proposal

## Why

most of Home Assistant's configuration exists only in `/mnt/space/homeassistant/config` on green. the automations, scenes and scripts are YAML that the UI writes, so they change without a commit and can't be reviewed or rolled back. the three custom integrations are copied onto disk by hand, with no record of the versions in use. rebuilding green from the repo gives an empty Home Assistant.

the button panel automation also triggers on a registry `device_id`, which changes if the device is removed and re-added, and the Zigbee network is being rejoined now.

## What Changes

- add a `homeassistant/` directory with `configuration.yaml`, `automations.yaml`, `scenes.yaml`, `scripts.yaml` and `pyscript/`, taken from the current config
- mount those files read-only over the same paths in the container, so the repo is the source of truth and the UI cannot change them. the files on disk are left alone
- pin `frigate` (5.15.6), `dreame_vacuum` (v2.0.3) and `pyscript` (2.1.1) with `fetchFromGitHub` and mount each read-only under `custom_components`
- rewrite the button panel automation to trigger on the MQTT action topic, and give the panel's address a friendly name in `modules/zigbee_receiver.nix`
- drop the `living room presence` script, which holds only an empty `wait_for_trigger` and does nothing
- write `docs/homeassistant.md` (currently a stub): what is in the repo, what is not, how to change an automation, how to roll back

## Capabilities

### New Capabilities
- `homeassistant-config`: which parts of Home Assistant's configuration come from the repo and which stay on disk

### Modified Capabilities

## Impact

- `modules/homeassistant.nix` (new mounts; a changed mount recreates the container, so Home Assistant restarts on deploy)
- `modules/zigbee_receiver.nix` (one friendly name)
- new `homeassistant/`, rewritten `docs/homeassistant.md`, a link from `docs/topology.md`
- UI edits to automations, scenes and scripts stop working: the save fails with an error and the file is unchanged. that is intended
- out of scope: `secrets.yaml`, `.storage` (dashboards, helpers, integration entries, the entity registry) and the recorder database stay on disk and by hand, and the non-root change (`homeassistant-non-root`) is separate. nothing here needs `chown` or root-owned files changed
