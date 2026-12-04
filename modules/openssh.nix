# my openssh config options

{ config, lib, pkgs, ... }:

{
  services.openssh = {
    enable = true;
    # permitRootLogin = false;
    settings = {
      PermitRootLogin = "no";
      # keys only: authorized keys come from configuration.nix
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };
}
