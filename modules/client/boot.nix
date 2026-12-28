{ pkgs, ... }:
{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.tmp.cleanOnBoot = true;

  boot.initrd.kernelModules = [
    "pinctrl_tigerlake"
    "intel_lpss_pci"
    "8250_dw"
    "surface_aggregator"
    "surface_aggregator_registry"
    "surface_aggregator_hub"
    "surface_hid_core"
    "surface_hid"
  ];

  services.boot-gc.keep = 3;

  swapDevices = [
    {
      device = "/swapfile";
      size = 2048;
    }
  ];
}
