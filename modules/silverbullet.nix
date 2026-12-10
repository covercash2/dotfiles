{ config, pkgs, ... }:

{
  services = {
    silverbullet = {
      enable = true;
      listenPort = 3001;
    };

    green = {
      routes = {
        silverbullet = {
          url = "silverbullet.green.chrash.net";
          description = "SilverBullet wiki";
        };
      };
    };

    caddy = {
      virtualHosts = {
        ${config.services.green.routes.silverbullet.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy 127.0.0.1:${toString config.services.silverbullet.listenPort}
          '';
        };
      };
    };

  };

  # the unit doesn't read the user profile, so tools must be on its own PATH
  systemd.services.silverbullet.path = with pkgs; [ git openssh ];
}
