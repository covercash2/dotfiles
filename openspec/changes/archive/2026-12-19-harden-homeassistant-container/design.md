# Design

## Context

`modules/homeassistant.nix` runs `ghcr.io/home-assistant/home-assistant:stable` with `privileged = true`, `--network=host`, no `user` (so root), and mounts `/mnt/space/homeassistant/config` and `/run/dbus:/rundbus:ro`. the container path `/rundbus` is not where dbus clients look, so that mount has no effect. the commented-out `user` lines and the `subUidRanges` on the `homeassistant` user suggest an earlier unfinished attempt at rootless.

hardware reaches Home Assistant indirectly. Zigbee goes through `zigbee2mqtt` over MQTT, Z-Wave through the separate `zwave-js-ui` container, Matter through `matter-server`, and Thread through `otbr`. `otbr` already uses a narrow list (`NET_ADMIN`, `NET_RAW`, `IPC_LOCK`, `/dev/net/tun`) instead of `privileged`.

## Decisions

- **drop `privileged`, keep root, change nothing else first.** `privileged` grants every device and capability and disables the default seccomp and AppArmor profiles. removing it alone is the smallest step that closes most of the gap. a non-root user is a larger change (the `root`-owned files in `/config` need a `chown`), so it is a separate change.
- **add capabilities on evidence, not in advance.** start with none. if a ping-based integration fails, add `NET_RAW`. if Bluetooth is used, add `NET_ADMIN` and `NET_RAW`. the failure is visible in Home Assistant's log or integrations page, and the fix is one line.
- **fix the dbus path rather than remove the mount.** the mount is read-only and only matters if Bluetooth is used. `/run/dbus:/run/dbus:ro` is the path bluez clients read. if Bluetooth is not used, the mount is harmless.
- **no wide device passthrough.** if an integration turns out to need a device, bind that one device by path. no `/dev` mounts.

## Risks / Trade-offs

- an integration that silently depended on `privileged` fails on restart. it shows up as a permission error in the log or a "failed to set up" entry on the integrations page, and the rollback is restoring `privileged = true`.
- Bluetooth discovery may stop working if it was relying on host-wide access, since the mount was broken. that is the same as today.
- root inside the container, with host networking, is still a larger surface than a non-root user. this change narrows it without removing it.

## Rollback

restore `privileged = true` in `modules/homeassistant.nix` and run `just switch-green`.
