# my server config

{ pkgs, config, lib, ... }:

{
  # disable intel integrated graphics kernel module
  boot.kernelParams = [ "module_blacklist=i915" ];

  networking = {
    hostName = "green";
    interfaces.enp5s0 = {
      useDHCP = true;
    };
    nameservers = [ "127.0.0.1" ];
    defaultGateway = "192.168.1.1";
  };

  nix.settings.max-jobs = lib.mkForce 1;

  # green's vaultPath/recipeVaultPath/blogVaultPath all point here. Content is
  # pulled from a private git repo on a timer rather than relying on a live
  # Obsidian instance or a bind-mounted local path — green shouldn't depend on
  # a desktop session existing anywhere. Edits are pushed from wherever the
  # vault is actually edited (e.g. the Obsidian Git plugin); this just pulls.
  #
  # Same repo as obsidian-headless (modules/obsidian-headless.nix) — this
  # just reads it with its own read-only deploy key, rather than sharing
  # obsidian-headless's read-write one.
  systemd.services.green-vault-sync =
    let
      # Pin github.com's published host keys instead of StrictHostKeyChecking=
      # accept-new: this is a root-run oneshot service with no $HOME, so
      # accept-new's "trust it and remember it in ~/.ssh/known_hosts" has
      # nowhere reliable to persist to and fails with "Host key verification
      # failed" every run. A static, declarative known_hosts file needs no
      # runtime write and verifies strictly from the first connection.
      # Keys fetched via `ssh-keyscan github.com` — see GitHub's published
      # fingerprints: https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints
      githubKnownHosts = pkgs.writeText "github-known-hosts" ''
        github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
        github.com ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=
        github.com ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk=
      '';
    in
    {
      description = "Pull the notes vault from its git remote";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      # `environment` (an attrset) renders a properly quoted `Environment=`
      # line. The previous serviceConfig.Environment = [ "VAR=value with
      # spaces" ] form doesn't quote the value — systemd's Environment=
      # splits on whitespace to find multiple assignments, so it silently
      # truncated GIT_SSH_COMMAND at the first space (down to just "ssh",
      # dropping every -o flag). That's why this kept failing with "Host key
      # verification failed" even though the full command worked fine when
      # run manually: plain `ssh` with no StrictHostKeyChecking override
      # falls back to the interactive default, which refuses outright with
      # no TTY.
      environment.GIT_SSH_COMMAND = "${pkgs.openssh}/bin/ssh -i ${config.sops.secrets.green_vault_deploy_key.path} -o IdentitiesOnly=yes -o UserKnownHostsFile=${githubKnownHosts} -o StrictHostKeyChecking=yes";

      serviceConfig = {
        Type = "oneshot";
        # Runs as root: needs to restart green.service on a change, and the
        # vault directory is chowned to green at the end of each run anyway.
        ExecStart = pkgs.writeShellScript "green-vault-sync" ''
          set -euo pipefail
          vault=/var/lib/green/vault
          # Scoped to exactly $vault (not a blanket safe.directory=*): this
          # service runs as root, and the directory ends up owned by `green`
          # (chown below), so git's post-CVE-2022-24765 ownership check sees
          # a root process touching a non-root-owned repo and refuses unless
          # told this exact path is expected.
          git="${pkgs.git}/bin/git -c safe.directory=$vault"

          if [ -d "$vault/.git" ]; then
            before=$($git -C "$vault" rev-parse HEAD)
            $git -C "$vault" pull --ff-only
          else
            before=""
            $git clone --depth 1 git@github.com:covercash2/obsidian-vault.git "$vault"
          fi
          after=$($git -C "$vault" rev-parse HEAD)

          chown -R green:green "$vault"

          if [ "$before" != "$after" ]; then
            systemctl restart green.service
          fi
        '';
      };
    };

  systemd.timers.green-vault-sync = {
    description = "Periodically pull the notes vault";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "1h";
      Persistent = true;
    };
  };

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

    tailscale.permitCertUid = "caddy";

    # headless Obsidian + Dataview + Local REST API/MCP for Hermes — see
    # modules/obsidian-headless.nix. Separate from the plain bind-mounted
    # vault above: this one needs the real Obsidian plugin runtime for
    # Dataview, and writes back to the vault repo, so it keeps its own
    # synced clone under a dedicated user rather than touching chrash's vault.
    obsidian-headless = {
      enable = true;
      repoUrl = "git@github.com:covercash2/obsidian-vault.git";
      deployKeyFile = config.sops.secrets.obsidian_vault_deploy_key.path;
      localRestApiDataJsonFile = config.sops.templates."obsidian-local-rest-api-data.json".path;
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
        alertmanager = {
          url = "alertmanager.green.chrash.net";
          description = "Prometheus Alertmanager";
        };
        obsidian = {
          url = "obsidian.green.chrash.net";
          description = "Obsidian Local REST API (for hermes-agent on hoss)";
        };
#        silverbullet = {
#          url = "silverbullet.green.chrash.net";
#          description = "SilverBullet wiki";
#        };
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

      virtualHosts = {
        "home.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.green.port}
          '';
        };

        "green.faun-truck.ts.net" = {
          extraConfig = ''
            handle_path /healthcheck {
              respond "OK"
            }
            handle_path /ca {
              # content-type / content-disposition are already set by the
              # green backend's /api/ca handler — don't duplicate them here.
              rewrite * /api/ca
              reverse_proxy localhost:${toString config.services.green.port}
            }
          '';
        };

        "dev.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:10000
          '';
        };

        ${config.services.green.routes.foundry.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:30000
          '';
        };

        ${config.services.green.routes.adguard.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.adguardhome.port}
          '';
        };

        ${config.services.green.routes.homeassistant.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:8123
          '';
        };

        ${config.services.green.routes.ultron.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.ultron.port} {
              health_uri /healthcheck
            }
          '';
        };

        ${config.services.green.routes.frigate.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:8971
          '';
        };

        ${config.services.green.routes.grafana.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.grafana.settings.server.http_port}
          '';
        };

        ${config.services.green.routes.prometheus.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.prometheus.port}
          '';
        };

        ${config.services.green.routes.alertmanager.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${toString config.services.prometheus.alertmanager.port}
          '';
        };

        # Obsidian Local REST API plugin — "Non-encrypted (HTTP) Server"
        # enabled, binds 127.0.0.1:27123 by default (same host as Caddy).
        # Its own HTTPS listener (27124, self-signed, loopback-named) stays
        # unused; this is the only route in.
        ${config.services.green.routes.obsidian.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:27123
          '';
        };

#        ${config.services.green.routes.silverbullet.url} = {
#          extraConfig = ''
#            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
#            reverse_proxy localhost:${toString config.services.silverbullet.listenPort}
#          '';
#        };

        ${config.services.green.routes.zwave.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:${config.services.zwave-js-ui.settings.PORT}
          '';
        };

        ${config.services.green.routes.zigbee.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy ${config.services.zigbee2mqtt.settings.frontend.host}:${toString config.services.zigbee2mqtt.settings.frontend.port}
          '';
        };

        ${config.services.green.routes.miniflux.url} = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
            reverse_proxy localhost:8585
          '';
        };

        "ntfy.green.chrash.net" = {
          extraConfig = ''
            tls ${config.services.mkcert-shared.certPath} ${config.services.mkcert-shared.keyPath}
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
          admin_password = "admin";
          secret_key = "change_this_secret_key_for_production";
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
    oci-containers.containers = {
      # prometheus exporter for system info
      node_exporter = {
        image = "quay.io/prometheus/node-exporter:latest";
        volumes = [ "/:/host:ro,rslave" ];
        pull = "newer";
        extraOptions = [
          "--network=host"
          "--pid=host"
        ];
        cmd = [ "--path.rootfs=/host" ];
      };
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
