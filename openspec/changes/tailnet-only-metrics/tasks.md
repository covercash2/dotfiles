# Tasks

## 1. Native exporter

- [ ] 1.1 create `modules/node-exporter.nix` enabling `services.prometheus.exporters.node` on port 9100 and opening that port on `tailscale0`, import it for green, hoss, and foundry in `flake.nix`, and verify all three configurations build
- [ ] 1.2 delete the `node_exporter` container from `modules/green.nix`, `modules/hoss.nix`, and `modules/foundry.nix` and verify `nix eval` shows no `node_exporter` entry in each host's `oci-containers.containers`
- [ ] 1.3 remove `9100` from the global `allowedTCPPorts` in `modules/hoss.nix` and `modules/foundry.nix` and verify with `nix eval` that 9100 appears only under `interfaces.tailscale0`

## 2. foundry

- [ ] 2.1 disable podman and `virtualisation.containers` in `modules/foundry.nix` and verify the configuration builds and `virtualisation.podman.enable` evaluates to `false`

## 3. Verify after deploy

- [ ] 3.1 run `up{job=~".*_system"}` in Prometheus and verify green, hoss, and foundry all report `1`
- [ ] 3.2 open the Grafana node dashboard and verify CPU, memory, disk, and network panels show data for all three hosts after the switch
- [ ] 3.3 from a machine outside the tailnet, run `curl -m 5 http://45.55.44.173:9100/metrics` and verify it fails; from a LAN machine without Tailscale, verify hoss's LAN address on 9100 also fails
