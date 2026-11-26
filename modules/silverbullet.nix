{ config, ... }:

{
  services = {
    silverbullet = {
      enable = true;
      listenPort = 3000;
    };

    green = {
      routes = {
        silverbullet = {
          url = "silverbullet.green.chrash.net";
        };
      };
    };

    caddy = {
      virtualHosts = {
        ${config.services.green.routes.silverbullet.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.silverbullet.listenPort}
          '';
        };
      };
    };

  };
}
