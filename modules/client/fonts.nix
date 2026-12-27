{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    font-awesome_4
    nerd-fonts.jetbrains-mono
    nerd-fonts.ubuntu-mono
    noto-fonts
    noto-fonts-color-emoji
  ];
}
