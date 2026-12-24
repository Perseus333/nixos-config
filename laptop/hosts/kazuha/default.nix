{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/base.nix
    ../../modules/nixos/bluetooth.nix
    ../../modules/nixos/desktop.nix
    ../../modules/nixos/nix.nix
    ../../modules/nixos/packages.nix
    ../../modules/nixos/users.nix
    ../../modules/nixos/xkb.nix
  ];

  networking.hostName = "kazuha";
  system.stateVersion = "26.05";
}
