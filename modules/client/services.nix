{ inputs, ... }:
{
  imports = [
    inputs.ivanti-secure-access.nixosModules.default
  ];

  services.ivanti-secure-access.enable = true;
  programs.yubikey-manager.enable = true;
  services.fwupd = {
    enable = true;
    daemonSettings.OnlyTrusted = false;
  };
}
