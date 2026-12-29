{ pkgs, ... }:

{
  home.packages = with pkgs; [

    # User applications
    helium
    obsidian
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
    jq
    numbat
    ps_mem
    ripgrep
    tree
    unzip
    wget
    wl-clipboard
    yubikey-manager

    # Dev packages
    nodejs
    python3
    gcc
    gnumake
    cargo

    # Keyboard Stuff
    xkbcomp
    setxkbmap
    libxkbcommon
  ];
}
