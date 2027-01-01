{ config, lib, pkgs, ... }:

let
  cfg = config.services.memory-bridge;

  pythonEnv = pkgs.python3.withPackages (ps: with ps; [
    fastapi
    uvicorn
    httpx
    psycopg
    pydantic
  ]);

  src = lib.cleanSource ../projects/agent-memory;
in
{
  options.services.memory-bridge = {
    enable = lib.mkEnableOption "Hermes Memory Bridge service";

    dbUser = lib.mkOption {
      type = lib.types.str;
      default = "memory";
    };

    dbName = lib.mkOption {
      type = lib.types.str;
      default = "memory";
    };

    ollamaUrl = lib.mkOption {
      type = lib.types.str;
      default = "http://localhost:11434";
      description = "Ollama base URL, without a path.";
    };

    embeddingModel = lib.mkOption {
      type = lib.types.str;
      default = "nomic-embed-text";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8765;
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets.memory_db_password.sopsFile = ../secrets/green.yaml;

    sops.templates."memory-env".content = ''
      DATABASE_URL=postgresql://${cfg.dbUser}:${config.sops.placeholder.memory_db_password}@localhost:${toString config.services.postgresql.settings.port}/${cfg.dbName}
    '';

    systemd.services.memory-bridge = {
      description = "Hermes Memory Bridge";
      after = [ "network.target" "postgresql.service" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        HOST = "127.0.0.1";
        PORT = toString cfg.port;
        OLLAMA_URL = cfg.ollamaUrl;
        EMBEDDING_MODEL = cfg.embeddingModel;
      };

      serviceConfig = {
        ExecStart = "${pythonEnv}/bin/python ${src}/src/bridge.py";
        EnvironmentFile = config.sops.templates."memory-env".path;
        Restart = "on-failure";
        DynamicUser = true;
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        RestrictAddressFamilies = [ "AF_INET" "AF_INET6" "AF_UNIX" ];
      };
    };
  };
}
