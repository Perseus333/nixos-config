{ inputs, ... }:
{
  imports = [
    inputs.ivanti-secure-access.nixosModules.default
  ];

  services.ivanti-secure-access.enable = true;
  services.fwupd = {
    enable = true;
    daemonSettings.OnlyTrusted = false;
  };
}
