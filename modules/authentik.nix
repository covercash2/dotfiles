# Authentik identity provider, see docs/authentik.md.
# The service module comes from the authentik-nix flake (flake.nix).
{ config, ... }:

{
  sops.secrets = {
    authentik_secret_key.sopsFile = ../secrets/green.yaml;
    authentik_bootstrap_password.sopsFile = ../secrets/green.yaml;
  };

  sops.templates."authentik-env".content = ''
    AUTHENTIK_SECRET_KEY=${config.sops.placeholder.authentik_secret_key}
    AUTHENTIK_BOOTSTRAP_PASSWORD=${config.sops.placeholder.authentik_bootstrap_password}
  '';

  services.authentik = {
    enable = true;
    environmentFile = config.sops.templates."authentik-env".path;

    # everything binds loopback; Caddy is the only way in (modules/green.nix)
    settings = {
      # required since 2026.x: the server refuses to start without it
      web.base_url = "https://${config.services.green.routes.authentik.url}";
      listen = {
        http = [ "127.0.0.1:9000" ];
        https = [ "127.0.0.1:9443" ];
        metrics = [ "127.0.0.1:9300" ];
        debug = "127.0.0.1:9900";
        debug_py = "127.0.0.1:9901";
        trusted_proxy_cidrs = [ "127.0.0.1/32" "::1/128" ];
      };
    };
  };
}
