{ config, lib, ... }:
let
  # green user only exists when services.green.enable is true
  # (modules/hoss-green.nix). fall back to root otherwise — see
  # docs/troubleshooting.md ("every nix build fails...") for why this matters.
  greenOwner = if config.services.green.enable then "green" else "root";
in
{
  sops = {
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

    secrets.ca_key = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # Copy of green's green_db_password, stored in hoss's own secrets file
    # (encrypted only for hoss's key, per the one-file-per-host/single-
    # recipient model in nuenv/sops.nu). Keep it in sync manually if the
    # password ever rotates:
    #   secrets get green_db_password            # run on green
    #   secrets add green_db_password --host hoss # run on hoss
    secrets.green_db_password = {
      sopsFile = ../secrets/hoss.yaml;
      owner = greenOwner;
      group = greenOwner;
      mode = "0400";
    };

    # EnvironmentFile for a green instance on hoss. only meaningful once
    # services.green.enable is true (modules/hoss-green.nix).
    templates."green-env" = {
      content = ''
        GREEN_DB_URL=postgres://green:${config.sops.placeholder.green_db_password}@green.faun-truck.ts.net:5432/green
      '';
      owner = greenOwner;
      group = greenOwner;
      mode = "0400";
    };

    secrets.discord_bot_token = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    secrets.discord_allowed_user = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # consumed by modules/hermes.nix via services.hermes-agent.environmentFiles.
    templates."hermes-discord-env" = {
      content = ''
        DISCORD_BOT_TOKEN=${config.sops.placeholder.discord_bot_token}
        DISCORD_ALLOWED_USERS=${config.sops.placeholder.discord_allowed_user}
      '';
      mode = "0400";
    };

    secrets.hass_token = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # consumed by modules/hermes.nix; activates hermes-agent's homeassistant
    # toolset. green's HA instance, reached over the shared homelab CA
    # (see modules/green.nix for the reverse-proxied route).
    templates."hermes-hass-env" = {
      content = ''
        HASS_TOKEN=${config.sops.placeholder.hass_token}
        HASS_URL=https://homeassistant.green.chrash.net
      '';
      mode = "0400";
    };

    secrets.gh_token = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # consumed by modules/hermes.nix; scoped PAT for gh, not chrash's own.
    templates."hermes-gh-env" = {
      content = ''
        GH_TOKEN=${config.sops.placeholder.gh_token}
      '';
      mode = "0400";
    };

    secrets.wiki_git_token = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # consumed by modules/hermes.nix.
    templates."hermes-wiki-env" = {
      content = ''
        WIKI_GIT_TOKEN=${config.sops.placeholder.wiki_git_token}
      '';
      mode = "0400";
    };

    # token.json from a gmail.readonly InstalledAppFlow, run on a machine
    # with a browser (never on hoss, which is headless). Owned by hermes
    # directly: unlike the other secrets above, the Gmail tool opens this
    # file itself at runtime rather than reading an env var, so hermes needs
    # real read access, not just systemd.
    secrets.gmail_oauth_token = {
      sopsFile = ../secrets/hoss.yaml;
      owner = "hermes";
      group = "hermes";
      mode = "0400";
    };

    # consumed by modules/hermes.nix; points a Gmail tool at the token above.
    templates."hermes-gmail-env" = {
      content = ''
        GMAIL_TOKEN_PATH=${config.sops.secrets.gmail_oauth_token.path}
      '';
      mode = "0400";
    };

    # Copy of green's obsidian_local_rest_api_key (modules/sops.nix), same
    # mirrored-secret pattern as green_db_password above. Consumed directly
    # by modules/hermes.nix's mcpServers.obsidian-vault — not a template,
    # since config.sops.placeholder works from any secret declared on this
    # host. Keep in sync manually if it ever rotates:
    #   secrets get obsidian_local_rest_api_key            # run on green
    #   secrets add obsidian_local_rest_api_key --host hoss # run on hoss
    secrets.obsidian_local_rest_api_key = {
      sopsFile = ../secrets/hoss.yaml;
      mode = "0400";
    };

    # consumed by modules/hermes.nix; hermes itself resolves the ${VAR} in
    # mcpServers.obsidian-vault's header against this at runtime.
    templates."hermes-obsidian-env" = {
      content = ''
        OBSIDIAN_REST_API_KEY=${config.sops.placeholder.obsidian_local_rest_api_key}
      '';
      mode = "0400";
    };
  };
}
