{ lib, pkgs, ... }:
{
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.systemd-boot.editor = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  environment.systemPackages = [ pkgs.sbctl ];
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [
    "slab_nomerge"
    "page_alloc.shuffle=1"
    "vsyscall=none"
    "vdso32=0"
    "ia32_emulation=0"
    # Do NOT enable module.sig_enforce=1 or lockdown=confidentiality
    # NixOS kernel does not embed kmodigest module certificates
    # causes all modules to be rejected at initrd
  ];
  security.lsm = [ "lockdown" ];
  boot.tmp.cleanOnBoot = true;

  boot.initrd.luks.devices.cryptroot.crypttabExtraOpts = [ "tpm2-device=auto" ];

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
