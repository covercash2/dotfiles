# Home Assistant

green runs Home Assistant as a container, see
[`modules/homeassistant.nix`](../modules/homeassistant.nix). the radios live in
other containers, see [zigbee.md](./zigbee.md) and
[matter-thread.md](./matter-thread.md).

## what is in the repo

the automations, scenes, scripts, `configuration.yaml` and `pyscript/` are in
[`homeassistant/`](../homeassistant), mounted read-only over the same paths in
the container. the three custom integrations are pinned in the module and
mounted the same way. the rules are in
[`openspec/specs/homeassistant-config`](../openspec/specs/homeassistant-config/spec.md).

## what is not

`secrets.yaml`, `.storage` (helpers, the entity registry, integration entries,
and the UI-managed dashboards) and the recorder database stay in
`/mnt/space/homeassistant/config` and are managed in the UI or by hand.

## dashboards

`home-overview` is a YAML dashboard in
[`homeassistant/dashboards/`](../homeassistant/dashboards), registered in
`configuration.yaml` under `lovelace:`. the UI-managed `Overview` and `Map`
dashboards keep working next to it.

- **editing:** change the file and deploy, then open the dashboard's three-dot
  menu and choose Refresh. a browser reload does not always pick the change up.
- **adding one:** add a file in `homeassistant/dashboards/` and an entry under
  `lovelace.dashboards` in `configuration.yaml`. the key needs a hyphen.
- **private cards stay out of the repo.** the repo is public. cards that show
  balances, the vehicle, location or other personal data belong in a UI-managed
  dashboard. leave coordinates out too: the radar card defaults to the home
  location.
- **custom cards:** `lovelace.resource_mode` is `yaml`, so a card added from the
  UI's resource list is ignored. pin it in the module and list it under
  `lovelace.resources`. the radar card is pinned from its release assets in
  [`modules/homeassistant.nix`](../modules/homeassistant.nix). after changing a
  resource, use Reload resources in the dashboard menu.

## changing an automation, scene or script

edit the file in `homeassistant/`, run `just switch-green`, and Home Assistant
restarts with the change. saving one from the UI fails on purpose, with an
unspecific `500` error. to draft in the UI, build it there, copy the text from
"edit in YAML", and paste it into the repo.

new files need `git add -N` before a flake build sees them.

## updating an integration

change the `rev` in the module to the new tag and set `hash = lib.fakeHash`.
the first build prints the real hash. check the version in the new tag's
`manifest.json` before deploying.

## checking a config

```nu
sudo podman exec homeassistant python -m homeassistant --script check_config -c /config
```

## rolling back

revert the commit and run `just switch-green`. the files under
`/mnt/space/homeassistant/config` are never written by the mounts, so Home
Assistant reads the ones that were there before.

## the button panel

its automation triggers on `zigbee2mqtt/button panel/action`, so it keeps
working after a rejoin as long as the friendly name in
[`modules/zigbee_receiver.nix`](../modules/zigbee_receiver.nix) is `button panel`.
