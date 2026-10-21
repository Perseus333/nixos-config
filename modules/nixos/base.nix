{ config, lib, pkgs, ... }:

{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  programs.zsh.enable = true;
  users.users.perseus.shell = pkgs.zsh;

  # Tripple ensure that Vim is the default editor
  programs.vim = {
    enable = true;
    defaultEditor = true;
  };

  environment.variables = {
    EDITOR     = "vim";
    VISUAL     = "vim";
    GIT_EDITOR = "vim";
  };

  programs.git = {
    enable = true;
    config.core.editor = "vim";
  };

  services.logind.settings.Login = {
    HandlePowerKey = "suspend";
  };

  networking.networkmanager.enable = true;
  /*
  systemd.network.enable = true;
  networking.wireless.iwd.enable = true;

  systemd.network.networks."10-wireless" = {
    matchConfig.Name = "wlp0s20f3";
    networkConfig.DHCP = "yes";
  };

  services.resolved.enable = true;
  environment.etc."resolv.conf".source = "/run/systemd/resolve/stub-resolv.conf";
  */

  time.timeZone = "Europe/Amsterdam";

  # Uncomment if you need internationalisation settings
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true;
  # };
}
