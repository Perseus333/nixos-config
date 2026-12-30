{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    nerd-fonts.ubuntu-mono
    ubuntu-classic
  ];
}
