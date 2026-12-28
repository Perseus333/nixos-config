{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    # Add later when properly configured
    #./wireguard.nix
    ../../modules/base
    ../../modules/client
  ];

  networking.hostName = "kazuha";
  system.stateVersion = "26.05";
}
