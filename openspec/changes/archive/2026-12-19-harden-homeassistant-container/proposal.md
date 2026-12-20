# Proposal

## Why

the Home Assistant container on green runs `privileged = true`, on the host network, as root. a compromise inside it is effectively root on green, which holds the sops-decrypted secrets, Postgres, and the CA key. Home Assistant runs third-party code (`custom_components`, `pyscript`) and talks to the internet, so that is not a theoretical risk. `privileged` appears to have been copied from the upstream example command: Zigbee, Z-Wave, Matter, and Thread each run in their own container or behind the network, so Home Assistant itself should need no device access.

## What Changes

- drop `privileged = true` from the Home Assistant container in `modules/homeassistant.nix`
- fix the dbus mount typo, `/run/dbus:/rundbus:ro`, to `/run/dbus:/run/dbus:ro`
- add back only the capabilities that something is shown to need (`NET_RAW` for ping-based integrations; `NET_ADMIN` and `NET_RAW` only if Bluetooth is used)
- keep running as root: a non-root user, and moving automations, scenes, and config into the repo, are separate later changes

## Capabilities

### New Capabilities
- `container-privileges`: which containers on green may run with elevated privileges, and what each is allowed instead

### Modified Capabilities

## Impact

- `modules/homeassistant.nix` (container options and mounts)
- Home Assistant restarts on deploy; a missing capability shows up as an integration error, not data loss
- no change to the other containers (`otbr`, `matter-server`, `zwave-js-ui`)
