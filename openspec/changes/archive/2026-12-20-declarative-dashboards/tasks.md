# Tasks

## 1. Build the public dashboard

- [x] 1.1 from `ssh green` `~/temp/ha-export/storage/lovelace.lovelace`, build `homeassistant/dashboards/home-overview.yaml` with views 0 to 4, minus the `car` grid, with the view layout unchanged; keep the export out of the repo
- [x] 1.2 read the live sensor ids from `http://localhost:8123/api/prometheus` on green, and rewrite ids with an obvious live match (`office_office_desk_power_plug_*` to `office_desk_power_plug_*`, IEEE ids that now have friendly names)
- [x] 1.3 list the ids with no live match (the Aqara sensors, `iot_power_2`, `south_garage_wall_power_plug_energy`, `light.all_lights`, `light.office_table_lamp`, any unnamed IEEE sensors) and show them to the user; leave them as they are until the user decides
- [x] 1.4 search the file for `balance`, `forester`, `simplefin`, `fidelity`, `capital_one`, `citibank`, `apple_card`, `merrill`, `signature_bank`, `tire`, `odometer` and the card digits, and confirm nothing is found

## 2. Card pin and Nix

- [x] 2.1 user: read the installed card's version: `sudo head -c 400 /mnt/space/homeassistant/config/www/community/weather-radar-card/weather-radar-card.js` and `sudo ls /mnt/space/homeassistant/config/www/community/weather-radar-card`, and paste the output
- [x] 2.2 pin the card's release assets from `Makin-Things/weather-radar-card` at the matching tag with `fetchurl` (the script, and the images if the installed directory has them), collected into one directory, with hashes from `nix-prefetch-url`
- [x] 2.3 mount the pinned card directory read-only at `/config/www/community/weather-radar-card`, and the dashboard file read-only under `/config/dashboards/`
- [x] 2.4 add to `homeassistant/configuration.yaml` a `lovelace:` block with `resource_mode: yaml`, the `weather-radar-card` resource, and the `home-overview` dashboard (`mode: yaml`, `filename`, `title`, `icon`)
- [x] 2.5 `git add -N homeassistant/dashboards`, then `nix eval` of green's `homeassistant` volumes and `drvPath`, and check the mounts are `:ro`

## 3. Deploy and verify

- [x] 3.1 user: commit with `jj` and run `just switch-green`
- [x] 3.2 user: `sudo podman exec homeassistant python -m homeassistant --script check_config -c /config` prints no errors
- [x] 3.3 verify `Overview` and `Map` are still in the sidebar and the finance and car cards are as before
- [x] 3.4 verify `home-overview` is in the sidebar, open it, use the three-dot menu Refresh, and check the radar card renders and no card shows an id that was supposed to be fixed
- [x] 3.5 decide with the user what to do about each unresolved id from 1.3, and update the file

## 4. Docs and record

- [x] 4.1 add to `docs/homeassistant.md`: how to add a dashboard, what `resource_mode: yaml` implies for custom cards, that private cards go in a UI-managed dashboard and never in the repo, and rollback; link the module and spec
- [ ] 4.2 once verified, delete `~/temp/ha-export/storage` on green, since it has the finance view in it
