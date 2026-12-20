{
  lib,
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
  # release assets, not the source tag: the built script is not in the repo.
  # copied, not linked, so the mount holds real files
  radarCard =
    let
      version = "v4.0.0";
      assets = {
        "weather-radar-card.js" = "sha256-vCr/Nl9TjLqFc4bPcg0jP5E5TcQkafytpP+sLEWQ/A4=";
        "weather-radar-card-maplibre.js" = "sha256-74lEScSN3iZ4O7cVC4MNcJ5HoIG4Xat2FT6Ls7L+WhY=";
        "home-circle-dark.svg" = "sha256-cFKNbyE1toRxXEdsShdX0fy/A3wnCa1FceU1HQK19fc=";
        "home-circle-light.svg" = "sha256-KYBhiI0/LvqUGIjVN/Ws7XwNrNgTcaj9dVpyzUU5J24=";
        "pause.png" = "sha256-8i3RXMX40FNAjUqTNPZ+tuSGPPls+bn6kJ+o0N6llac=";
        "play.png" = "sha256-L7iF8SL12GTsfPFxJPfileTA5SbNB7QwVY3paqZ9SPY=";
        "radar-colour-bar-dwd.png" = "sha256-TF3E8TkXyn0/cpfdqoro1NxwIqPsj5vUbCs/0wyJFok=";
        "radar-colour-bar-nws.png" = "sha256-B/r4t8UpvRPhFRJwWqZ43DxoRREuGZoFwjwOsmOKGbg=";
        "radar-colour-bar-universalblue.png" = "sha256-5Q+xncXD/i0ZJkRzxBgwyPV38yA0vzSpKcO0tXlmNik=";
        "recenter.png" = "sha256-oiioRHcQoRQwkzb5utVVJg+Ochfrf0kmqjVuQ60Gcgs=";
        "skip-back.png" = "sha256-oFo5V6tLWifU/lIyZydphBhzyKbjpFm15t05qLWzMrU=";
        "skip-next.png" = "sha256-zq0vfPAIOvEKP7vSDVM/lWPGn1y4b5anwokGbMaHhdE=";
      };
      asset =
        name: hash:
        pkgs.fetchurl {
          url = "https://github.com/Makin-Things/weather-radar-card/releases/download/${version}/${name}";
          inherit hash;
        };
    in
    pkgs.runCommand "weather-radar-card-${version}" { } ''
      mkdir $out
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: hash: "cp ${asset name hash} $out/${name}") assets)}
    '';

  # read-only over /config; the files on disk underneath are left alone
  repoMounts = [
    "${../homeassistant/configuration.yaml}:/config/configuration.yaml:ro"
    "${../homeassistant/automations.yaml}:/config/automations.yaml:ro"
    "${../homeassistant/scenes.yaml}:/config/scenes.yaml:ro"
    "${../homeassistant/scripts.yaml}:/config/scripts.yaml:ro"
    "${../homeassistant/pyscript}:/config/pyscript:ro"
    "${../homeassistant/dashboards}:/config/dashboards:ro"
    "${radarCard}:/config/www/community/weather-radar-card:ro"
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
