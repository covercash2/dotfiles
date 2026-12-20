# Tasks

## 1. Find what Home Assistant uses

- [x] 1.1 in Home Assistant, list the integrations in use (Settings, Devices & services) and note any that are ping-based, Bluetooth, or USB
- [x] 1.2 from the Home Assistant log (`sudo podman logs homeassistant`), note any existing `bluetooth`, `usb`, or `permission` errors, so they are not mistaken for new failures

## 2. Change the container

- [x] 2.1 in `modules/homeassistant.nix`, remove `privileged = true` and fix the mount to `/run/dbus:/run/dbus:ro`
- [x] 2.2 add `--cap-add=NET_RAW` to `extraOptions` only if 1.1 found ping-based integrations, and `--cap-add=NET_ADMIN` only if Bluetooth is used
- [x] 2.3 build green with `nix build .#nixosConfigurations.green.config.system.build.toplevel --no-link`

## 3. Deploy and verify

- [x] 3.1 deploy with `just switch-green` and restart the container
- [x] 3.2 in `sudo podman logs homeassistant`, verify there are no new `bluetooth`, `usb`, or `permission` errors compared with 1.2
- [x] 3.3 on the integrations page, verify MQTT, Matter, OpenThread Border Router, and Prometheus are loaded with no "failed to set up" entries
- [x] 3.4 check that the Zigbee lights and plugs respond from Home Assistant
- [x] 3.5 if an integration failed, add only its capability back, redeploy, and verify again

## 4. Record

- [x] 4.1 add a line to `docs/topology.md` that Home Assistant runs unprivileged, and why `otbr` keeps its own capability list
