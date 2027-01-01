# my server config

{ pkgs, config, lib, ... }:

{
  # disable intel integrated graphics kernel module
  boot.kernelParams = [ "module_blacklist=i915" ];

  networking = {
    hostName = "green";
    # enp5s0 gets its address over DHCP from NetworkManager (modules/desktop.nix)
    nameservers = [ "127.0.0.1" ];
  };

  nix.settings.max-jobs = lib.mkForce 1;

  hardware.nvidia-container-toolkit = {
    enable = true;
    device-name-strategy = "type-index";
  };

  programs.nixos-cli = {
    enable = true;
    settings = {
      use_nvd = true;
    };
  };

  services = {

    mkcert-shared = {
      enable = true;
      domain = "*.green.chrash.net";
      rootCACert = ../certs/ca.pem;
      rootCAKey = config.sops.secrets.ca_key.path;
    };

    tailscale = {
      permitCertUid = "caddy";
    };

    green = {
      enable = true;

      port = 47336;
      caPath = config.services.mkcert-shared.caPath;

      routes = {
        prometheus = {
          url = "prometheus.green.chrash.net";
          description = "Prometheus metrics UI";
        };
        ultron = {
          url = "ultron.green.chrash.net";
          description = "Main route for Ultron bot";
        };
        adguard = {
          url = "adguard.green.chrash.net";
          description = "AdGuard DNS route";
        };
        grafana = {
          url = "grafana.green.chrash.net";
          description = "Grafana monitoring dashboard";
        };
        homeassistant = {
          url = "homeassistant.green.chrash.net";
          description = "Home Assistant route";
        };
        frigate = {
          url = "frigate.green.chrash.net";
          description = "Frigate for NVR and AI detection";
        };
        foundry = {
          url = "foundry.green.chrash.net";
          description = "Foundry Virtual Tabletop route";
        };
        zwave = {
          url = "zwave.green.chrash.net";
          description = "Z-Wave JS controls";
        };
        zigbee = {
          url = "zigbee.green.chrash.net";
          description = "Zigbee2MQTT frontend and network map";
        };
        dev = {
          url = "dev.green.chrash.net";
          description = "Development server";
        };
        miniflux = {
          url = "miniflux.green.chrash.net";
          description = "Miniflux RSS reader";
        };
        authentik = {
          url = "authentik.green.chrash.net";
          description = "Authentik identity provider";
        };
        alertmanager = {
          url = "alertmanager.green.chrash.net";
          description = "Prometheus Alertmanager";
        };
        loki = {
          url = "loki.green.chrash.net";
          description = "Loki log ingest and query API";
        };
      };

      auth = {
        rpId = "chrash.net";
        rpOrigin = "https://home.green.chrash.net";
        # Plaintext dbUrl intentionally omitted — injected at runtime via
        # EnvironmentFile (GREEN_DB_URL) rendered by sops-nix from secrets/green.yaml.
        dbUrl = "";
        dbUrlFile = config.sops.templates."green-env".path;
        adminUsers = [ "chrash" ];
        ntfyUrl = "https://ntfy.green.chrash.net/green-recovery";
      };

      # Shared Obsidian vault: notes tagged `recipe` show up under /recipes,
      # notes tagged `blog` under /blog, everything else under /notes.
      vaultPath = "/var/lib/green/vault";
      recipeVaultPath = "/var/lib/green/vault";
      blogVaultPath = "/var/lib/green/vault";
      # aboutPath unset until real about-me content exists — set to
      # /var/lib/green/about.md once written.

      mqtt = {
        host = "localhost";
        port = 1883;
        username = "green";
        clientId = "green";
        integrations = [
          { pattern = "zigbee2mqtt/{device}/**"; }
          { pattern = "homeassistant/*/{device}/**"; name = "Home Assistant"; }
          { pattern = "frigate/{device}/**"; name = "Frigate"; }
          { pattern = "zwavejs/*/{device}/**"; name = "Z-Wave"; }
        ];
      };
    };

    # reverse proxy
    caddy = {
      enable = true;

      # shared by every vhost on green: only the tailnet and this host
      extraConfig = ''
        (tailnet_only) {
          @outside not remote_ip 100.64.0.0/10 fd7a:115c:a1e0::/48 127.0.0.1 ::1
          respond @outside 403
        }
      '';

      virtualHosts = {
        "home.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.green.port}
          '';
        };

        "green.faun-truck.ts.net" = {
          extraConfig = ''
            route {
              import tailnet_only
              handle_path /healthcheck {
                respond "OK"
              }
              handle_path /ca {
                # content-type / content-disposition are already set by the
                # green backend's /api/ca handler — don't duplicate them here.
                rewrite * /api/ca
                reverse_proxy localhost:${toString config.services.green.port}
              }
            }
          '';
        };

        "dev.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:10000
          '';
        };

        ${config.services.green.routes.foundry.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:30000
          '';
        };

        ${config.services.green.routes.adguard.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.adguardhome.port}
          '';
        };

        ${config.services.green.routes.homeassistant.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:8123
          '';
        };

        ${config.services.green.routes.ultron.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.ultron.port} {
              health_uri /healthcheck
            }
          '';
        };

        ${config.services.green.routes.frigate.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:8971
          '';
        };

        ${config.services.green.routes.grafana.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.grafana.settings.server.http_port}
          '';
        };

        ${config.services.green.routes.prometheus.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.prometheus.port}
          '';
        };

        ${config.services.green.routes.alertmanager.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${toString config.services.prometheus.alertmanager.port}
          '';
        };

        # Loki has no auth, so only the tailnet and this host may reach it
        ${config.services.green.routes.loki.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy 127.0.0.1:${toString config.services.loki.configuration.server.http_listen_port}
          '';
        };

        ${config.services.green.routes.zwave.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:${config.services.zwave-js-ui.settings.PORT}
          '';
        };

        ${config.services.green.routes.zigbee.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy ${config.services.zigbee2mqtt.settings.frontend.host}:${toString config.services.zigbee2mqtt.settings.frontend.port}
          '';
        };

        ${config.services.green.routes.miniflux.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:8585
          '';
        };

        ${config.services.green.routes.authentik.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy 127.0.0.1:9000
          '';
        };

        "ntfy.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            import tailnet_only
            reverse_proxy localhost:8083
          '';
        };
      };
    };

    miniflux = {
      enable = true;
      adminCredentialsFile = config.sops.templates."miniflux-credentials".path;
      config = {
        LISTEN_ADDR = "localhost:8585";
        BASE_URL = "https://${config.services.green.routes.miniflux.url}";
        CREATE_ADMIN = 1;
      };
    };

    # media hosting
    jellyfin = {
      enable = true;
      openFirewall = true;
      cacheDir = "/mnt/media/jellyfin/cache";
      configDir = "/mnt/media/jellyfin/config";
      dataDir = "/mnt/media/jellyfin/data";
      logDir = "/mnt/media/jellyfin/logs";
    };

    grafana = {
      enable = true;
      settings = {
        server = {
          http_addr = "0.0.0.0";
          http_port = 9876;
        };
        security = {
          admin_user = "admin";
          admin_password = "$__file{${config.sops.secrets.grafana_admin_password.path}}";
          secret_key = "$__file{${config.sops.secrets.grafana_secret_key.path}}";
        };
      };
      provision = {
        enable = true;
        datasources.settings = {
          apiVersion = 1;
          datasources = [
            {
              name = "Prometheus";
              type = "prometheus";
              url = "http://localhost:${toString config.services.prometheus.port}";
              isDefault = true;
              jsonData.timeInterval = "5s";
            }
            {
              name = "Loki";
              type = "loki";
              url = "http://127.0.0.1:${toString config.services.loki.configuration.server.http_listen_port}";
            }
          ];
        };
        dashboards.settings = {
          apiVersion = 1;
          providers = [
            {
              name = "default";
              type = "file";
              disableDeletion = true;
              updateIntervalSeconds = 10;
              options.path = ./grafana/dashboards;
            }
          ];
        };
      };
    };
    # logs
    log-shipper = {
      enable = true;
      lokiUrl = "http://127.0.0.1:${toString config.services.loki.configuration.server.http_listen_port}";
    };
    loki = {
      enable = true;
      configuration = {
        auth_enabled = false;
        server = {
          # reached through Caddy (loki.green.chrash.net), not directly
          http_listen_address = "127.0.0.1";
          http_listen_port = 3100;
          grpc_listen_address = "127.0.0.1";
          grpc_listen_port = 9096;
        };
        common = {
          instance_addr = "127.0.0.1";
          path_prefix = "/var/lib/loki";
          replication_factor = 1;
          ring.kvstore.store = "inmemory";
          storage.filesystem = {
            chunks_directory = "/var/lib/loki/chunks";
            rules_directory = "/var/lib/loki/rules";
          };
        };
        schema_config.configs = [
          {
            from = "2024-01-01";
            store = "tsdb";
            object_store = "filesystem";
            schema = "v13";
            index = {
              prefix = "index_";
              period = "24h";
            };
          }
        ];
        compactor = {
          working_directory = "/var/lib/loki/compactor";
          retention_enabled = true;
          delete_request_store = "filesystem";
        };
        limits_config = {
          retention_period = "720h";
          # keep the label set to what the shipper sends
          discover_service_name = [ ];
          discover_log_levels = false;
          shard_streams.enabled = false;
          per_stream_rate_limit = "3MB";
          per_stream_rate_limit_burst = "10MB";
        };
        analytics.reporting_enabled = false;
      };
    };
    # metrics
    prometheus = {
      enable = true;
      checkConfig = "syntax-only"; # bearer_token_file path doesn't exist in the Nix build sandbox
      scrapeConfigs = [
        {
          job_name = "prometheus";
          scrape_interval = "5s";
          static_configs = [
            { targets = [ "localhost:9090" ]; }
          ];
        }
        {
          job_name = "homeassistant";
          metrics_path = "/api/prometheus";
          bearer_token_file = config.sops.secrets.homeassistant_prometheus_token.path;
          static_configs = [
            { targets = [ "localhost:8123" ]; }
          ];
        }
        {
          job_name = "green_system";
          static_configs = [
            { targets = [ "localhost:9100" ]; }
          ];
        }
        {
          job_name = "hoss_system";
          static_configs = [
            { targets = [ "hoss:9100" ]; }
          ];
        }
        {
          job_name = "foundry_system";
          static_configs = [
            { targets = [ "foundry.chrash.net:9100" ]; }
          ];
        }
      ];
    };
  };

  services.node-exporter-tailnet.openTailnetFirewall = false;

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [
      30000 # foundry VTT
      8123 # home assistant
      8971 # frigate
      443
      80
      (config.services.ultron.port)
    ];
  };

  fileSystems = {
    # extra space
    # old home folder, extra files, miscellaneous space
    "/mnt/space" = {
      device = "/dev/disk/by-label/Space";
      fsType = "ext4";
    };
    # media: movies, some other miscellaneous files
    "/mnt/media" = {
      device = "/dev/disk/by-label/media";
      fsType = "ext4";
    };
    # games: fast (SATA SSD) storage for games etc
    "/mnt/games" = {
      device = "/dev/disk/by-label/games";
      fsType = "btrfs";
    };
  };

  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      # create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;

      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
  };

  environment.systemPackages = with pkgs; [
    bat-extras.batman
    ssh-to-age
    btrfs-progs
    claude-code
    dive
    ffmpeg
    jc # parse CLI output to JSON or YAML

    mkcert # create certificates and a local CA
    nss # for certutils
    openssl
    # pgcli # broken: cli-helpers 2.10.0 test failure (upstream nixpkgs issue)
    podman-tui
    podman-compose
    rops # version controllable secrets management
    wol # wake on LAN tool
    zenith-nvidia # system monitor with Nvidia support

    # Python tools
    pyright
    python314
    python3Packages.black
    python3Packages.pip
    python3Packages.python
    ruff

    # Javascript
    nodejs_24
  ];

  users = {
    groups = {
      iot.gid = 992;
      miniflux = {};
    };
    users.miniflux = {
      isSystemUser = true;
      group = "miniflux";
    };
  };
  security.sudo.extraRules = [
    {
      users = [ "chrash" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/systemctl stop foundryvtt";
          options = [ "NOPASSWD" ];
        }
        {
          command = "/run/current-system/sw/bin/systemctl start foundryvtt";
          options = [ "NOPASSWD" ];
        }
      ];
    }
    {
      users = [ "chrash" ];
      runAs = "foundry";
      commands = [
        {
          command = "/run/current-system/sw/bin/node";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  users.users.chrash = {
    extraGroups = [
      "iot"
      "podman"
      "homeassistant"
    ];
    packages = with pkgs; [
      bmaptool # flash ISO images
      gnumake
      lazysql
      minica # mini certificate authority for generating certs for my services
      pv # pipe viewer, progress bar for pipes
      rainfrog # database view TUI
      rustup
    ];
  };
}
