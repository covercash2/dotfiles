{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.services.authentik;
in {
  options.services.authentik = {
    enable = mkEnableOption "Authentik identity provider";

    secretKey = mkOption {
      type = types.str;
      description = "Name of the sops secret for AUTHENTIK_SECRET_KEY";
    };
    postgresPassword = mkOption {
      type = types.str;
      description = "Name of the sops secret for Postgres password";
    };
    redisPassword = mkOption {
      type = types.str;
      description = "Name of the sops secret for Redis password";
    };

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/authentik";
      description = "Base directory for Authentik data";
    };
  };

  config = mkIf cfg.enable {
    sops.templates."authentik-db-env" = {
      content = ''
        POSTGRES_USER=authentik
        POSTGRES_DB=authentik
        POSTGRES_PASSWORD=${config.sops.secrets.${cfg.postgresPassword}.text}
      '';
    };

    sops.templates."authentik-redis-conf" = {
      content = ''
        requirepass ${config.sops.secrets.${cfg.redisPassword}.text}
      '';
    };

    sops.templates."authentik-server-env" = {
      content = ''
        AUTHENTIK_SECRET_KEY=${config.sops.secrets.${cfg.secretKey}.text}
        AUTHENTIK_POSTGRESQL__HOST=authentik-db
        AUTHENTIK_POSTGRESQL__USER=authentik
        AUTHENTIK_POSTGRESQL__NAME=authentik
        AUTHENTIK_POSTGRESQL__PASSWORD=${config.sops.secrets.${cfg.postgresPassword}.text}
        AUTHENTIK_REDIS__HOST=authentik-redis
        AUTHENTIK_REDIS__PASSWORD=${config.sops.secrets.${cfg.redisPassword}.text}
      '';
    };

    virtualisation.oci-containers.containers = {
      authentik-db = {
        image = "postgres:16-alpine";
        environmentFiles = [ "/run/secrets/authentik-db-env" ];
        volumes = [ "${cfg.dataDir}/postgres:/var/lib/postgresql/data" ];
      };

      authentik-redis = {
        image = "redis:7-alpine";
        command = [ "redis-server" "/etc/redis/redis.conf" ];
        volumes = [
          "${cfg.dataDir}/redis:/data"
          "/run/secrets/authentik-redis-conf:/etc/redis/redis.conf:ro"
        ];
      };

      authentik-server = {
        image = "ghcr.io/goauthentik/server:latest";
        environmentFiles = [ "/run/secrets/authentik-server-env" ];
        ports = [ "9000:9000" ];
        volumes = [
          "${cfg.dataDir}/media:/media"
          "${cfg.dataDir}/certs:/certs"
        ];
        dependsOn = [ "authentik-db" "authentik-redis" ];
      };

      authentik-worker = {
        image = "ghcr.io/goauthentik/server:latest";
        command = [ "/bin/bash" "-c" "ak worker" ];
        environmentFiles = [ "/run/secrets/authentik-server-env" ];
        volumes = [
          "${cfg.dataDir}/media:/media"
          "${cfg.dataDir}/certs:/certs"
        ];
        dependsOn = [ "authentik-db" "authentik-redis" ];
      };
    };
  };
}
