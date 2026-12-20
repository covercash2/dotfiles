# Tasks

## 1. Draft the policy

- [x] 1.1 copy the current policy from the admin console and verify it matches the one in `docs/network-runbook.md`
- [x] 1.2 add `"tag:iot": ["autogroup:admin"]` to `tagOwners` and no grant for the tag

## 2. Tests and apply

- [x] 2.1 add `tests` for the radio: `tag:iot` denied `100.64.163.18:5432`, `:22`, `:443`, and `100.74.58.55:22`, `:11434`; `100.64.163.18` accepted to `100.93.62.11:6638`, `:7638`, `:80`
- [x] 2.2 save the policy and verify the console reports all tests passing, with the radio still untagged so nothing changes yet
- [x] 2.3 verify `ssh green 'tailscale status'` still shows `iot-radio`

## 3. Tag the radio

- [x] 3.1 open `journalctl -fu zigbee2mqtt` and `journalctl -fu podman-otbr` on green in two sessions, and a second admin console session
- [x] 3.2 in the console, Machines, `iot-radio`, Edit ACL tags, add `tag:iot`
- [x] 3.3 verify the machine entry shows the tag and key expiry disabled

## 4. Verify

- [x] 4.1 verify zigbee2mqtt and `otbr` stay connected: `ss -tn | grep 100.93.62.11` on green shows connections on 6638 and 7638, and neither log shows a disconnect
- [x] 4.2 verify the web UI loads from a tailnet device: `curl -s http://iot-radio.faun-truck.ts.net/ha_info`
- [x] 4.3 verify in the console's access preview that `iot-radio` cannot reach green's 5432 or 22
- [x] 4.4 verify the Zigbee lights still respond from Home Assistant and Home Assistant's OpenThread Border Router integration is connected

## 5. Record

- [x] 5.1 in `docs/network-runbook.md`, update the policy block, add the radio to the tailscale ACL notes, and describe the undo as adding a grant
- [x] 5.2 in the same file, correct the foundry undo note: removing the tag is not the undo
