{ ... }:
{
  imports = [
    ./boot.nix
    ./caddy-conf.nix
    ./disko.nix
    ./hardening-assignments.nix
    ./impermanence.nix
    ./hardware.nix
    ./wireguard.nix
    ../../modules/base
    ../../modules/networking
    ../../modules/networking/wireless.nix
    ../../modules/services
  ];

  ivy = {
    # Server role assigns firewall zones & networking modules
    roles.server.enable = true;
    zfs.enable = true;
  };

  # Host identification
  networking = {
    hostName = "venti";
    hostId = "e281e2d1";
    wireless.enable = true;
  };

  # Simple security logs
  services.journald.settings.Journal.SystemMaxUse = "500M";

  system.stateVersion = "25.05";
}
