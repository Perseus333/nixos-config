{
  config,
  lib,
  pkgs,
  inputs,
  secrets,
  ...
}:

{
  imports = [
    ./hardening-assignments.nix
    ./hardware.nix
    ./wireguard.nix
    ../../modules/base
    ../../modules/networking
  ];

  # This configures most stuff
  ivy.roles.relay.enable = true;

  # Host identification
  networking = {
    hostName = "xiao";
    hostId = "238579e0";
  };

  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.grub = {
    enable = true;
    device = "nodev";
    efiSupport = true;
    efiInstallAsRemovable = true;
  };
  boot.loader.efi.efiSysMountPoint = "/boot";
  boot.initrd.systemd.enable = true;

  system.stateVersion = "25.05";
}
