{ pkgs, config, lib, ... }:

{
  imports = [
    ../../modules/home/alacritty.nix
    ../../modules/home/base.nix
    ../../modules/home/cursor.nix
    ../../modules/home/packages.nix
    ../../modules/home/statusbar.nix
    ../../modules/home/sway.nix
    ../../modules/home/swaybg.nix
    ../../modules/home/foot.nix
    ../../modules/home/zsh.nix
    ../../modules/home/git.nix
    ../../modules/home/swayidle.nix
    ../../modules/home/nvim.nix
  ];

  home.stateVersion = "26.05";
  home.username = "perseus";
  home.homeDirectory = "/home/perseus";
}
