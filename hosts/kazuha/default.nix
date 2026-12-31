{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./wireguard.nix
    ../../modules/base
    ../../modules/client
    ../../modules/networking/wireless.nix
  ];

  networking.hostName = "kazuha";
  system.stateVersion = "26.05";
}
