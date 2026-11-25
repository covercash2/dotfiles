# Tasks

## 1. Pre-checks

- [x] 1.1 check that `services.loki` and `services.vector` exist in the pinned nixpkgs (`nix eval .#nixosConfigurations.green.options.services.loki.enable`) and that the command succeeds
- [x] 1.2 check free space on green's root volume and `/mnt/space` (`df -h`) and pick the Loki data dir; record the choice in design.md Open Questions
- [x] 1.3 on one host, confirm container stdout reaches the journal (`journalctl -u podman-node_exporter.service -n 5` shows output) and note the result in design.md

## 2. Loki on green

- [x] 2.1 add `services.loki` (the NixOS module, not an `oci-containers` entry) to `modules/green.nix` (single binary, filesystem storage, TSDB v13, compactor retention 720h, gRPC on localhost) and verify `nix build .#nixosConfigurations.green.config.system.build.toplevel` succeeds
- [x] 2.2 open port 3100 on `tailscale0` only via `networking.firewall.interfaces` and verify with `nix eval` that the global `allowedTCPPorts` does not include 3100
- [x] 2.3 add the Loki datasource to the Grafana provisioning block, keeping Prometheus as `isDefault`, and verify the build succeeds

## 3. Shipper module

- [x] 3.1 create `modules/log-shipper.nix` with options `lokiUrl` and `bufferMaxBytes`, a `journald` source, a transform that sets labels `host`, `unit`, `level` and leaves other fields in the body, and a Loki sink with a bounded disk buffer; verify it builds for all three hosts
- [x] 3.2 add `MemoryMax` and low batch limits to the Vector unit and verify with `systemctl show vector -p MemoryMax` after deploy
- [x] 3.3 enable the module on green pointing at `http://localhost:3100` and verify journal lines appear in Grafana Explore (`{host="green"}`)

## 4. Rollout

- [ ] 4.1 enable the module on foundry with `http://green.faun-truck.ts.net:3100` and verify `{host="foundry"}` returns lines from a `podman-*` unit
- [x] 4.2 enable on hoss and verify `{host="hoss"}` returns lines, and that CPU and memory on hoss (Grafana node dashboard) stay within normal range for 24 hours
- [ ] 4.3 verify outage behavior: stop `loki.service` for five minutes, restart it, and check that logs from that window arrive from foundry and hoss
- [x] 4.4 verify network scope: from a non-Tailscale LAN host, `curl http://<green-lan-ip>:3100/ready` fails
- [x] 4.5 after seven days, check Loki disk use with `du -sh` on the data dir and verify it is on track for the 30-day retention within the chosen volume

## 5. Docs

- [x] 5.1 add Loki and Vector to the monitoring diagram in `docs/topology.md` and verify the Mermaid block renders
- [x] 5.2 add a short LogQL cheat sheet (host/unit filters, `| json`) and a note that the journal's contents, including any secrets, are retained for 30 days, in `docs/` and verify the example queries run in Grafana Explore
