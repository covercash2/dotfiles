# network runbook

network settings that live outside this repo. the repo can't enforce or
check them, so each entry says where it is configured and how to verify it.
see [topology.md](./topology.md) for how the pieces fit together.

## tailscale resolvers

- **configured in:** Tailscale admin console → DNS → global nameservers.
  tailnet-wide: a change affects every device.
- **expected:** two resolvers on different hosts: `100.64.163.18` (green's
  AdGuard) and `100.127.25.99` (foundry's AdGuard replica).
- **check:** `tailscale dns status` on any device lists both.
- **why:** with only green listed, green going down breaks lookups on every
  device. the replica is kept in sync by `adguardhome-sync` every 30 minutes.
  internal `*.chrash.net` names still need green; that is expected.
- **before changing it:** add the second resolver, check one device with
  `tailscale dns status` and `getent hosts github.com`, and keep the previous
  list written down to revert. a bad tailnet DNS setting once broke the
  internet for every device.

## router reservations

- **configured in:** the router's DHCP settings, outside the repo.
  green and hoss use DHCP through NetworkManager, so their addresses only
  stay put if the router reserves them.
- **expected:**

  | device | MAC | address |
  |---|---|---|
  | SLZB-MR1U radio | `80:B5:4E:97:CB:3C` | `192.168.1.165` |
  | green (`enp5s0`) | `bc:5f:f4:1a:a5:8f` | its current lease (`ip -br -4 addr` on green) |

- **check:** the router's lease table shows both as reserved, not just leased.
  the radio is addressed by its tailnet name (see below), so its reservation
  is only a fallback.
- **after a router reset:** the reservations are gone. re-add them from this
  table, then confirm
  `ssh green 'curl -s http://iot-radio.faun-truck.ts.net/ha_info'` answers.

## iot radio on the tailnet

- **configured in:** the radio's own web UI (Tailscale) and the Tailscale
  admin console. `modules/zigbee_receiver.nix`, `modules/thread.nix` and
  `nuenv/slzb.nu` use `iot-radio.faun-truck.ts.net`.
- **expected:** the radio shows as `iot-radio` in `tailscale status` with owner
  `tagged-devices` (`tag:iot`). tagged devices don't expire, so it doesn't drop
  off the tailnet and take Zigbee and Thread down with it.
- **check:** `tailscale ping iot-radio`, and
  `curl -s http://iot-radio.faun-truck.ts.net/ha_info`.
- **if it drops off:** `ssh green 'curl -s http://192.168.1.165/ha_info'`
  tells you whether the radio is up on the LAN. to fall back, put the LAN
  address back in the three files above.

## tailscale ACL

- **configured in:** Tailscale admin console → Access controls.
- **check:** the ACL's built-in tests pass in the console, and
  `tailscale status` on each host shows the peers you expect.
- **note:** foundry is internet-facing. what it may reach on the tailnet is
  its largest blast radius, so keep its access narrow.
- **how it works:** foundry carries `tag:foundry` (set under Machines → Edit
  ACL tags). tagged devices are not covered by the `autogroup:member` grant, so
  foundry gets only the second grant. it needs `tcp:443` (ingress, Loki),
  `tcp:30000` (the Foundry VTT vhost), and `udp:5354` (the AdGuard replica's
  forward to dnsmasq). rules only add access, so a new flow foundry needs must
  be added to that grant and to `tests`.
- **iot radio:** carries `tag:iot` and has no grant of its own, so it reaches
  nothing on the tailnet. green, hoss and your other devices still reach it
  through the member grant. a flow the radio needs outbound must be added as a
  grant for `tag:iot` and to `tests`.
- **undo:** removing a tag is not an undo; a tagged device can't just go back
  to being yours. to give foundry or the radio more access, add a grant for
  its tag. to make a device yours again, sign it in again as a user.

policy as saved in the console:

```jsonc
{
    // only you can put these tags on a device
    "tagOwners": {
        "tag:foundry": ["autogroup:admin"],
        "tag:iot":     ["autogroup:admin"],
    },

    "grants": [
        // every device you own reaches everything, as before. tagged devices
        // (foundry, iot) are not covered by this rule
        {"src": ["autogroup:member"], "dst": ["*"], "ip": ["*"]},

        // foundry: green's web server, the foundry vtt app, and internal dns
        {
            "src": ["tag:foundry"],
            "dst": ["100.64.163.18"],
            "ip":  ["tcp:443", "tcp:30000", "udp:5354"],
        },
    ],

    "ssh": [
        {
            "action": "check",
            "src":    ["autogroup:member"],
            "dst":    ["autogroup:self"],
            "users":  ["autogroup:nonroot", "root"],
        },
    ],

    "tests": [
        // foundry can reach what it needs on green
        {
            "src":    "tag:foundry",
            "accept": ["100.64.163.18:443", "100.64.163.18:30000"],
        },
        // and nothing else: postgres, prometheus, ssh on green, anything on hoss
        {"src": "tag:foundry", "deny": [
            "100.64.163.18:5432",
            "100.64.163.18:9090",
            "100.64.163.18:22",
            "100.74.58.55:22",
            "100.74.58.55:11434",
        ]},
        // udp needs its own test; if the editor rejects "proto", delete this line
        {"src": "tag:foundry", "proto": "udp", "accept": ["100.64.163.18:5354"]},
        // your devices keep reaching foundry (prometheus, adguard sync, ssh)
        {
            "src":    "100.64.163.18",
            "accept": ["100.127.25.99:9100", "100.127.25.99:3000", "100.127.25.99:22"],
        },
        {"src": "100.74.58.55", "accept": ["100.127.25.99:22"]},
        // the radio reaches nothing: postgres, ssh and web on green, ssh and ollama on hoss
        {"src": "tag:iot", "deny": [
            "100.64.163.18:5432",
            "100.64.163.18:22",
            "100.64.163.18:443",
            "100.74.58.55:22",
            "100.74.58.55:11434",
        ]},
        // green keeps reaching the radio: zigbee, thread, web ui
        {
            "src":    "100.64.163.18",
            "accept": ["100.93.62.11:6638", "100.93.62.11:7638", "100.93.62.11:80"],
        },
    ],
}
```

## foundry upstream resolvers

not out-of-repo, but easy to miss: foundry resolves through two public
upstreams set in `modules/foundry.nix`. check with `resolvectl status` on
foundry.
