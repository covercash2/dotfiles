{ config, ... }:
{
  # Decrypt secrets at activation time using the SSH host key.
  # The corresponding age public key is pinned in .sops.yaml.
  sops = {
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

    secrets.ca_key = {
      sopsFile = ../secrets/green.yaml;
      mode = "0400";
    };

    # Read-only GitHub deploy key for green-vault-sync.service (modules/green.nix).
    # Owned by root since that service runs as root.
    secrets.green_vault_deploy_key = {
      sopsFile = ../secrets/green.yaml;
      mode = "0400";
    };

    secrets.green_db_password = {
      sopsFile = ../secrets/green.yaml;
      owner = "green";
      group = "green";
      mode = "0400";
    };

    secrets.mqtt_password = {
      sopsFile = ../secrets/green.yaml;
      owner = "green";
      group = "green";
      mode = "0400";
    };

    secrets.homeassistant_prometheus_token = {
      sopsFile = ../secrets/green.yaml;
      owner = "prometheus";
      mode = "0400";
    };

    secrets.grafana_admin_password = {
      sopsFile = ../secrets/green.yaml;
      owner = "grafana";
      mode = "0400";
    };

    secrets.grafana_secret_key = {
      sopsFile = ../secrets/green.yaml;
      owner = "grafana";
      mode = "0400";
    };

    secrets.miniflux_admin_password = {
      sopsFile = ../secrets/green.yaml;
      owner = "miniflux";
      group = "miniflux";
      mode = "0400";
    };

    secrets.zigbee_network_key = {
      sopsFile = ../secrets/green.yaml;
    };

    templates."zigbee-network.yaml" = {
      content = ''
        network_key: ${config.sops.placeholder.zigbee_network_key}
      '';
      owner = "zigbee2mqtt";
      mode = "0400";
    };

    templates."miniflux-credentials" = {
      content = ''
        ADMIN_USERNAME=chrash
        ADMIN_PASSWORD=${config.sops.placeholder.miniflux_admin_password}
      '';
      owner = "miniflux";
      group = "miniflux";
      mode = "0400";
    };

    # Renders an EnvironmentFile that green's systemd unit reads.
    # GREEN_DB_URL overrides db_url from config.toml at runtime so that
    # the credential never appears in the Nix store.
    templates."green-env" = {
      content = ''
        GREEN_DB_URL=postgres://green:***@localhost:${builtins.toString config.services.postgresql.settings.port}/green
        GREEN_MQTT_PASSWORD=${config.sops.placeholder.mqtt_password}
      '';
      owner = "green";
      group = "green";
      mode = "0400";
    };

    templates."memory-env" = {
      content = ''
        DATABASE_URL=${config.sops.placeholder.memory_db_url}
        OLLAMA_URL=${config.sops.placeholder.memory_ollama_url}
        EMBEDDING_MODEL=${config.sops.placeholder.memory_embedding_model}
      '';
      owner = "green";
      group = "green";
      mode = "0400";
    };
  };
}
