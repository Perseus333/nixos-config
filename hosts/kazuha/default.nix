{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base
    ../../modules/client
  ];

  networking.hostName = "kazuha";
  system.stateVersion = "26.05";
}
