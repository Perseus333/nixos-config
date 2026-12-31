{ ... }:
{
  imports = [
    ../common.nix
    ../../modules/home/base.nix
    ../../modules/home/foot.nix
    ../../modules/home/mako.nix
    ../../modules/home/nvim.nix
    ../../modules/home/packages.nix
    ../../modules/home/pi.nix
    ../../modules/home/statusbar.nix
    ../../modules/home/sway.nix
    ../../modules/home/swayidle.nix
    ../../modules/home/syncthing.nix
    ../../modules/home/wofi.nix
    ../../modules/home/zsh.nix
  ];

  home.stateVersion = "26.05";

}
