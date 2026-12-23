{ pkgs, ... }:

{
  home.packages = with pkgs; [

    # User applications
    brave
    obsidian

    # WM packages
    wofi
    mako
    grim
    slurp

    # CLI utilities
    wl-clipboard
    tree
    fastfetch
    ps_mem
    yazi
    numbat

    # Keyboard Stuff
    xkbcomp
    setxkbmap
    libxkbcommon

    # Fonts
    nerd-fonts.ubuntu-mono
    nerd-fonts.jetbrains-mono

    # Dependencies
    noto-fonts
    noto-fonts-color-emoji
    jq
  ];
}
