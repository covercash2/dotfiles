# Tasks

## 1. Pre-checks

- [ ] 1.1 search Caddy's access log on green for requests from non-tailnet source addresses and verify none are real users or devices
- [ ] 1.2 run `grep -rn '11434\|host.containers.internal' modules hermes-plugins` and verify every Ollama consumer reaches it over loopback

## 2. Close LAN ports

- [ ] 2.1 set `openFirewall = false` for AdGuard's admin UI in `modules/adguard.nix` and keep DNS port 53 open; verify with `nix eval` that 3000 is absent from green's `allowedTCPPorts` and 53 remains
- [ ] 2.2 remove `8080 8081 5580` from `modules/thread.nix` and update its comment, and verify the same `nix eval` shows them absent
- [ ] 2.3 after deploying, verify Home Assistant's Matter and Thread integrations still show connected, and that a LAN client cannot connect to green on 3000, 5580, 8080, or 8081

## 3. Tailnet-only vhosts

- [ ] 3.1 define a `tailnet_only` Caddy snippet in `modules/green.nix`, replace the inline Loki filter with `import tailnet_only`, and import it in every other vhost; verify the Caddyfile builds and `nix eval` shows the import in each vhost
- [ ] 3.2 after deploying, verify `curl -sk https://prometheus.green.chrash.net/-/healthy` succeeds from a tailnet device, a client outside the tailnet gets `403`, and `https://covercash.dev` still loads through foundry

## 4. Loopback and tailnet binds

- [ ] 4.1 set Ollama's `host` to `127.0.0.1` in `modules/hoss.nix` and verify with `ss -ltn` that 11434 is bound only to `127.0.0.1` and a Hermes request still succeeds
- [ ] 4.2 set Postgres `listen_addresses` to loopback plus green's tailnet address and add the tailscaled ordering and restart policy used in `modules/dnsmasq.nix`; verify with `ss -ltn` and a scram login from hoss
- [ ] 4.3 reboot green and verify `systemctl is-active postgresql` reports `active` without intervention

## 5. Docs

- [ ] 5.1 note in `docs/topology.md` which interfaces are tailnet-only and which ports remain open to the LAN, and verify it matches `nix eval` of the firewall
