{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./wireguard.nix
    ../../modules/base
    ../../modules/client
  ];

  networking.hostName = "kazuha";
  system.stateVersion = "26.05";
}
