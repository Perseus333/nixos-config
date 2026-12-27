{ inputs, ... }:
{
  imports = [
    inputs.ivanti-secure-access.nixosModules.default
  ];

  services.ivanti-secure-access.enable = true;
}
