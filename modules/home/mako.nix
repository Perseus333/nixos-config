{ pkgs, ... }:

{
  services.mako.enable = true;

  wayland.windowManager.sway.config.startup = [
    { command = "${pkgs.mako}/bin/mako"; }
  ];
}
