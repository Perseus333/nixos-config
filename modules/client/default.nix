{ pkgs, inputs, ... }:
{
  imports = [
    ./bluetooth.nix
    ./desktop.nix
    inputs.ivanti-secure-access.nixosModules.default
    ./xkb.nix
  ];

  ivy.roles.client.enable = true;
  ivy.user.name = "perseus";

  services.ivanti-secure-access.enable = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.networkmanager.enable = true;
  time.timeZone = "Europe/London";
  services.logind.settings.Login.HandlePowerKey = "suspend";

  programs.zsh.enable = true;
  users.users.perseus = {
    uid = 1000;
    shell = pkgs.zsh;
    extraGroups = [
      "seat"
      "networkmanager"
    ];
  };

  services.boot-gc.keep = 3;

  fonts.packages = with pkgs; [
    font-awesome_4
    noto-fonts
    noto-fonts-color-emoji
  ];
}
