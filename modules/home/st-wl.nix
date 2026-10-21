# modules/home/st-wl.nix
{ pkgs, config, lib, ... }:

let
  # Fetch the st-wl source from GitHub
  stWlSrc = pkgs.fetchFromGitHub {
    owner = "marchaesen";
    repo = "st-wl";
    rev = "main";
    sha256 = "1wym8p4zz8af14g3nnimr3zrq8ky69xlgbxbawmcpkqhpdlylq0d";
  };

  # Bind the config file path so it's in scope for both attributes below.
  cfg = pkgs.writeText "config.def.h" (builtins.readFile ./st-wl-config.h);
  patchesDef = pkgs.writeText "patches.def.h" (builtins.readFile ./st-wl-patches.def.h);

  # Customize the st build for Wayland
  myStWl = pkgs.st.overrideAttrs (oldAttrs: {
    pname = "st-wl";
    version = "0.9.3";

    src = stWlSrc;

    # Reference the outer `cfg` binding.
    configFile = cfg;

    nativeBuildInputs = with pkgs; [
      pkg-config
      wayland-scanner
      ncurses
    ];

    buildInputs = with pkgs; [
      fontconfig
      wayland
      wayland-protocols
      wayland-scanner
      libxkbcommon
      pixman
      freetype
    ];

    preBuild = ''
      cp ${cfg} config.def.h
      cp ${patchesDef} patches.def.h

  substituteInPlace wl.c \
    --replace-fail \
    'wl.surface = wl_compositor_create_surface(wl.cmp);' \
    'wl.surface = wl_compositor_create_surface(wl.cmp);
  wl_surface_set_buffer_scale(wl.surface, 2);'
    '';

    makeFlags = [ "PREFIX=$(out)" ];
  });
in
{
  home.packages = [ myStWl ];
}
