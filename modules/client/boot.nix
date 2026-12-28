{ pkgs, ... }:
{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  services.boot-gc.keep = 3;

  swapDevices = [
    {
      device = "/swapfile";
      size = 2048;
    }
  ];
}
