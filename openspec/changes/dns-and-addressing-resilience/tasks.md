# Tasks

## 1. foundry upstreams

- [ ] 1.1 change `DNS = "8.8.8.8"` in `modules/foundry.nix` to a list with `1.1.1.1` added, and verify `nix eval` of foundry's `systemd.network.networks."10-ens3".networkConfig.DNS` shows both
- [ ] 1.2 after deploying, run `resolvectl status` on foundry and verify two DNS servers are listed and `getent hosts github.com` succeeds

## 2. Tailnet resolver redundancy

- [ ] 2.1 in the Tailscale admin console, add `100.127.25.99` (foundry's AdGuard) as a second global nameserver after confirming the blast radius; verify `tailscale dns status` on hoss lists both resolvers
- [ ] 2.2 stop AdGuard on green for one minute and verify `getent hosts github.com` still succeeds on hoss, then restart it and verify DNS is normal

## 3. Fixed addresses

- [ ] 3.1 in the router, reserve addresses by MAC for the SLZB-MR1U radio (`192.168.1.165`, MAC `80:B5:4E:97:CB:3C`) and for green; verify the router's lease table shows both as reserved
- [ ] 3.2 resolve the TODO beside `radioAddress` in `modules/thread.nix` to say the address is reserved on the router, and verify the comment matches the router table
- [ ] 3.3 restart the radio and verify `ssh green 'curl -s http://192.168.1.165/ha_info'` still answers at the same address and zigbee2mqtt reconnects

## 4. Docs

- [ ] 4.1 correct `docs/topology.md` and `memory/project_topology.md` to the current `192.168.1.0/24` network and verify `grep -rn '192\.168\.2\.' docs memory` prints nothing
- [ ] 4.2 write `docs/network-runbook.md` listing the Tailscale resolver list, the router reservations, and the Tailscale ACL, and verify each item names where it is configured and how to check it
