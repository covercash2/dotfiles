# node exporter for Prometheus on green; port 9100 opens on tailscale0 only
{ config, lib, ... }:

let
  cfg = config.services.node-exporter-tailnet;
in
{
  options.services.node-exporter-tailnet.openTailnetFirewall = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "open the exporter port on tailscale0 (off where Prometheus scrapes over loopback)";
  };

  config = {
    services.prometheus.exporters.node = {
      enable = true;
      port = 9100;
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts =
      lib.mkIf cfg.openTailnetFirewall [ config.services.prometheus.exporters.node.port ];
  };
}
