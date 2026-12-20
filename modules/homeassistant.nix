{
  pkgs,
  ...
}:

let
  # see docs/homeassistant.md
  frigate = pkgs.fetchFromGitHub {
    owner = "blakeblackshear";
    repo = "frigate-hass-integration";
    rev = "v5.15.6";
    hash = "sha256-xh8+X4C6QCb2Y4fbo60xCX3QuXEktbopB2DbOTfzAhA=";
  };
  dreame = pkgs.fetchFromGitHub {
    owner = "Tasshack";
    repo = "dreame-vacuum";
    rev = "v2.0.3";
    hash = "sha256-CAx0vhpFybmXGERGBTGIBjzByPsX2b6WQgPBlCmpYys=";
  };
  pyscript = pkgs.fetchFromGitHub {
    owner = "custom-components";
    repo = "pyscript";
    rev = "2.1.1";
    hash = "sha256-wEcoelIEfmJzQdPyB1OZ0yvvGSv347j2oJdlRvDeF1I=";
  };

  # read-only over /config; the files on disk underneath are left alone
  repoMounts = [
    "${../homeassistant/configuration.yaml}:/config/configuration.yaml:ro"
    "${../homeassistant/automations.yaml}:/config/automations.yaml:ro"
    "${../homeassistant/scenes.yaml}:/config/scenes.yaml:ro"
    "${../homeassistant/scripts.yaml}:/config/scripts.yaml:ro"
    "${../homeassistant/pyscript}:/config/pyscript:ro"
    "${frigate}/custom_components/frigate:/config/custom_components/frigate:ro"
    "${dreame}/custom_components/dreame_vacuum:/config/custom_components/dreame_vacuum:ro"
    "${pyscript}/custom_components/pyscript:/config/custom_components/pyscript:ro"
  ];
in
{
  virtualisation.oci-containers.containers = {
    homeassistant = {
      image = "ghcr.io/home-assistant/home-assistant:stable";
      pull = "newer";

      autoStart = true;

      # user = "homeassistant";
      # login.username = "homeassistant";
      # podman.user = "homeassistant";

      extraOptions = [
        "--network=host"
        # raw socket for dhcp discovery
        "--cap-add=NET_RAW"
      ];

      volumes = [
        "/mnt/space/homeassistant/config:/config"
        # "/etc/localtime:/etc/localtime:ro"
        "/run/dbus:/run/dbus:ro"
      ] ++ repoMounts;
    };
  };

  users.users.homeassistant = {
    isSystemUser = true;
    description = "Home Assistant user";
    group = "homeassistant";
    extraGroups = [ "iot" ];
    home = "/mnt/space/homeassistant";
    createHome = true;
    # this allows systemd services for the homeassistant user to persist even after logout (needed for container runtime or other related services)
    linger = true;
    # totally flying blind. this is apparently a container security feature
    subUidRanges = [
      {
        count = 100000;
        startUid = 165536;
      }
    ];
    subGidRanges = [
      {
        count = 100000;
        startGid = 165536;
      }
    ];
  };

  users.groups.homeassistant = { };
}
