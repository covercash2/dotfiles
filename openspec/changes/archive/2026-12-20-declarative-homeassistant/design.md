# Design

## Context

Home Assistant runs as a container ([`modules/homeassistant.nix`](../../../modules/homeassistant.nix)) with `/mnt/space/homeassistant/config` mounted at `/config`. the export of that directory is on green at `~/temp/ha-export`. it holds `configuration.yaml` (496 B), 5 automations, 4 scenes (snapshots of light states, 13.8 kB), 3 scripts, a `pyscript` directory and three custom integrations (36 MB). no `!secret` references and nothing that looks like a credential. `secrets.yaml`, `.storage` and the recorder database are not exported and stay out of scope.

`automations.yaml` and `scenes.yaml` are root-owned; the container runs as root today. a separate later change makes it non-root, and this one must neither depend on nor block it.

## Goals / Non-Goals

**Goals:**
- the YAML config and the three integrations are in the repo and deployed from it
- a UI edit cannot silently diverge from the repo
- rollback is one revert

**Non-Goals:**
- `.storage` (dashboards, helpers, entity registry, integration entries), `secrets.yaml` and the recorder database
- the non-root change, and any `chown`
- cleaning up the scenes' captured light state

## Decisions

**Mount files read-only over the config directory, not copy them in.** each repo file is bind-mounted from the Nix store over the same path in `/config`, with `:ro`. the file on disk underneath is untouched, so removing the mount restores exactly what ran before, with no backup step. copying files in instead (an `ExecStartPre`, or `tmpfiles`) writes into the config directory as root, would need rework for the non-root change, and lets a UI edit overwrite the copy until the next deploy overwrites it back, so edits vanish without a trace. a read-only mount makes the UI fail loudly instead.

**Directories, not single files, for `pyscript` and the integrations.** `pyscript` and each of `custom_components/<name>` are mounted whole. the empty mount points already exist on disk, so nothing needs creating.

**Integrations from `fetchFromGitHub`, the way [`modules/hermes.nix`](../../../modules/hermes.nix) pins its plugin.** `blakeblackshear/frigate-hass-integration` (5.15.6), `Tasshack/dreame-vacuum` (v2.0.3) and `custom-components/pyscript` (2.1.1), each by tag with a `hash`, and only the `custom_components/<name>` subdirectory is mounted. read-only means Home Assistant cannot write `__pycache__` there; Python falls back to compiling in memory, which only costs start-up time.

**Repo layout.** `homeassistant/` at the top level holds the five files and `pyscript/`, so the module reads them with a relative path. new files need `git add -N` before a flake build sees them.

**The button panel goes through MQTT.** the automation has two triggers with `device_id: 2269d4fe…`, a Home Assistant registry id that changes when the device is removed and re-added. zigbee2mqtt publishes the press to `zigbee2mqtt/<friendly name>/action` with payload `1_single` or `2_single`, so the triggers become `trigger: mqtt` on that topic. the panel's address (`0xf4b3b1fffee7b489`) has no friendly name yet, so this change names it `button panel` in `modules/zigbee_receiver.nix`. the automation fires once the panel rejoins under that name. the automation's id and `alias` stay.

**Drop `living room presence`.** its only step is `wait_for_trigger: []`, so it does nothing. dropping it leaves a stale entry in the entity registry, which can be removed from the UI. restoring it is a revert.

**Keep ids.** automation, scene and script ids are copied as-is, so entity ids, dashboards and the scenes the automations call keep resolving.

**`pyscript/`** holds the two files as exported. `ultron.py` (421 B) is the stock pyscript example; `hello_world.py` is empty. they are mounted as they are and may be removed later.

## Risks / Trade-offs

- [an edit made in the UI is lost or refused] → intended. the way to change an automation is to edit the repo and deploy, which docs/homeassistant.md explains. editing in the UI then copying out is still possible: the UI's "edit in YAML" view shows the text to paste
- [a bad config takes Home Assistant down on restart] → run Home Assistant's config check inside the container before relying on a deploy, and keep the revert one step. the previous files are on disk, untouched
- [mounting over a path that does not exist makes podman create it] → only paths that exist in the export are mounted; the task list checks each on green first
- [a changed mount recreates the container] → Home Assistant restarts on every deploy that changes a file, as it already does for image or flag changes. lights keep working because the radios live in other containers
- [`themes` is referenced by `configuration.yaml` but was not exported] → leave the `frontend` block as is; it works today, and the directory is not in the repo. checked on green at apply time
- [the Prometheus scrape uses a bearer token though `prometheus: requires_auth: false` is set] → left alone, not part of this change

## Migration Plan

1. add the repo files and the module mounts, build green, review the diff
2. user: `just switch-green`. Home Assistant restarts
3. verify with the UI and `podman exec homeassistant python -m homeassistant --script check_config -c /config`

## Rollback

revert the commit and `just switch-green`. the files under `/mnt/space/homeassistant/config` were never touched, so the previous configuration is read again. `~/temp/ha-export` on green is a second copy and can be deleted once the deploy is verified.
