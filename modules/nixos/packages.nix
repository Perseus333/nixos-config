{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    vim
    git
    # Fonts for Waybar icons and text
    font-awesome_4
    noto-fonts
    noto-fonts-color-emoji
  ];

  fonts.packages = with pkgs; [
    font-awesome_4
    noto-fonts
    noto-fonts-color-emoji
  ];

  nixpkgs.config.allowUnfree = true;
}
