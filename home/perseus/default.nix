{ ... }:
{
  imports = [
    ../common.nix
    ../../modules/home/alacritty.nix
    ../../modules/home/base.nix
    ../../modules/home/foot.nix
    ../../modules/home/mako.nix
    ../../modules/home/nvim.nix
    ../../modules/home/packages.nix
    ../../modules/home/statusbar.nix
    ../../modules/home/sway.nix
    ../../modules/home/swaybg.nix
    ../../modules/home/swayidle.nix
    ../../modules/home/zsh.nix
  ];

  home.stateVersion = "26.05";
}
