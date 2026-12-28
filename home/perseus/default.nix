{ config, lib, ... }:
{
  imports = [
    ../common.nix
    ../../modules/home/base.nix
    ../../modules/home/foot.nix
    ../../modules/home/mako.nix
    ../../modules/home/nvim.nix
    ../../modules/home/packages.nix
    ../../modules/home/statusbar.nix
    ../../modules/home/sway.nix
    ../../modules/home/swayidle.nix
    ../../modules/home/wofi.nix
    ../../modules/home/zsh.nix
  ];

  home.stateVersion = "26.05";

  programs.git.signing.key = lib.mkForce "${config.home.homeDirectory}/.ssh/id_yubikey_3755.pub";
}
