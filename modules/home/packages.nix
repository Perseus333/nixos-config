{ pkgs, ... }:

{
  home.packages = with pkgs; [

    # User applications
    helium
    obsidian
    pi-coding-agent
    kicad
    openrocket
    libreoffice
    gparted
    nautilus

    # File readers
    mpv
    swayimg
    zathura

    # WM packages
    mako
    grim
    slurp

    # CLI utilities
    fastfetch
    numbat
    ps_mem
    ripgrep
    tree
    unzip
    wget
    wl-clipboard

    # Dev packages
    nodejs
    python3
    gcc
    gnumake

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
