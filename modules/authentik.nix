{ config, lib, pkgs, ... }:

let
  cfg = config.services.authentik;
  image = "ghcr.io/goauthentik/server:${cfg.version}";
  network = [ "--network=authentik" ];
  template = name: config.sops.templates.${name}.path;
in
{
  options.services.authentik = {
    enable = lib.mkEnableOption "Authentik identity provider";

    version = lib.mkOption {
      type = lib.types.str;
      description = "Authentik image tag. Has no default so the pin is a choice.";
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/authentik";
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets = {
      authentik_secret_key.sopsFile = ../secrets/green.yaml;
      authentik_db_password.sopsFile = ../secrets/green.yaml;
      authentik_redis_password.sopsFile = ../secrets/green.yaml;
    };

    sops.templates = {
      "authentik-db-env".content = ''
        POSTGRES_USER=authentik
        POSTGRES_DB=authentik
        POSTGRES_PASSWORD=${config.sops.placeholder.authentik_db_password}
      '';
      "authentik-redis-env".content = ''
        REDIS_PASSWORD=${config.sops.placeholder.authentik_redis_password}
      '';
      "authentik-server-env".content = ''
        AUTHENTIK_SECRET_KEY=${config.sops.placeholder.authentik_secret_key}
        AUTHENTIK_POSTGRESQL__HOST=authentik-db
        AUTHENTIK_POSTGRESQL__USER=authentik
        AUTHENTIK_POSTGRESQL__NAME=authentik
        AUTHENTIK_POSTGRESQL__PASSWORD=${config.sops.placeholder.authentik_db_password}
        AUTHENTIK_REDIS__HOST=authentik-redis
        AUTHENTIK_REDIS__PASSWORD=${config.sops.placeholder.authentik_redis_password}
      '';
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0755 root root -"
      "d ${cfg.dataDir}/postgres 0700 root root -"
      "d ${cfg.dataDir}/redis 0755 root root -"
      "d ${cfg.dataDir}/media 0750 1000 1000 -"
      "d ${cfg.dataDir}/certs 0750 1000 1000 -"
    ];

    # containers reach each other by name only on a user-defined network
    systemd.services = {
      authentik-network = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.runtimeShell} -c '${pkgs.podman}/bin/podman network exists authentik || ${pkgs.podman}/bin/podman network create authentik'";
        };
      };
    } // lib.genAttrs
      (map (n: "podman-${n}") [ "authentik-db" "authentik-redis" "authentik-server" "authentik-worker" ])
      (_: {
        after = [ "authentik-network.service" ];
        requires = [ "authentik-network.service" ];
      });

    virtualisation.oci-containers.containers = {
      authentik-db = {
        image = "postgres:16-alpine";
        environmentFiles = [ (template "authentik-db-env") ];
        volumes = [ "${cfg.dataDir}/postgres:/var/lib/postgresql/data" ];
        extraOptions = network;
      };

      authentik-redis = {
        image = "redis:7-alpine";
        cmd = [ "sh" "-c" ''exec redis-server --requirepass "$REDIS_PASSWORD"'' ];
        environmentFiles = [ (template "authentik-redis-env") ];
        volumes = [ "${cfg.dataDir}/redis:/data" ];
        extraOptions = network;
      };

      authentik-server = {
        inherit image;
        cmd = [ "server" ];
        environmentFiles = [ (template "authentik-server-env") ];
        ports = [ "127.0.0.1:9000:9000" ];
        volumes = [
          "${cfg.dataDir}/media:/media"
          "${cfg.dataDir}/certs:/certs"
        ];
        dependsOn = [ "authentik-db" "authentik-redis" ];
        extraOptions = network;
      };

      authentik-worker = {
        inherit image;
        cmd = [ "worker" ];
        environmentFiles = [ (template "authentik-server-env") ];
        volumes = [
          "${cfg.dataDir}/media:/media"
          "${cfg.dataDir}/certs:/certs"
        ];
        dependsOn = [ "authentik-db" "authentik-redis" ];
        extraOptions = network;
      };
    };
  };
}
