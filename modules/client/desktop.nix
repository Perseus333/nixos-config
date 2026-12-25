{ pkgs, ... }:

{
  services.xserver.enable = true;

  programs.sway.enable = true;
  programs.chromium.enable = true;

  # Audio (recommended for Waybar's pulseaudio module)
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  services.displayManager.ly = {
    enable = true;
  };

  hardware.graphics.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-wlr
      pkgs.xdg-desktop-portal-gtk
    ];
    config.common.default = "wlr";
  };

  # Disable speechd - from graphical env
  services.speechd.enable = false;
}
