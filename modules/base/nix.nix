{
  config,
  lib,
  pkgs,
  ...
}:

{
  # This should not have to be an option in 26.05
  nix.settings.experimental-features = [
    "flakes"
    "nix-command"
  ];
  # Removes redundant files in the nix store
  nix.optimise.automatic = true;
  # Allow unfree packages because several of the ones I run suddenly are
  nixpkgs.config.allowUnfree = true;

  services.boot-gc = {
    enable = true;
    keep = lib.mkDefault 5;
  };

  environment.sessionVariables = {
    SOPS_AGE_KEY_FILE = "/var/lib/sops-nix/key.txt";
  };
}
