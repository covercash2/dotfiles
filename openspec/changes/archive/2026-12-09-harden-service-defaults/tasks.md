# Tasks

## 1. Grafana secrets

- [x] 1.1 on green, count stored secure data under the old key (`sqlite3 /var/lib/grafana/data/grafana.db "select count(*) from data_source where secure_json_data != '{}'"`) and verify the count is zero, or list what must be re-created
- [x] 1.2 add `grafana_admin_password` and `grafana_secret_key` to `secrets/green.yaml` with `rops` via `nuenv/sops.nu` (a new random key, and the current admin password), then declare both in `modules/sops.nix` owned by `grafana` with mode `0400`; verify `secrets list` shows both keys present without printing their values
- [x] 1.3 set `admin_password` and `secret_key` in `modules/green.nix` to `$__file{...}` paths of those secrets and verify the configuration builds and `grep -n 'admin_password\|secret_key' modules/green.nix` shows no literals
- [x] 1.4 after deploying, verify `systemctl is-active grafana` reports `active`, the existing password still logs in, and `curl -u admin:admin https://grafana.green.chrash.net/api/org` returns `401`

## 2. Zigbee pairing

- [x] 2.1 remove the `permit_join` line from `modules/zigbee_receiver.nix` and verify the configuration builds and `grep -n permit_join modules/zigbee_receiver.nix` prints nothing
- [x] 2.2 after deploying, verify the zigbee2mqtt frontend shows joining disabled and the journal does not log "allowing new devices to join"
- [x] 2.3 enable joining from the frontend once and verify it closes by itself when the timer ends
