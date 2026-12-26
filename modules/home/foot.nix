{ pkgs, ... }:

{
  programs.foot = {
    enable = true;
    server.enable = false; # No daemon; each window is a fresh process.

    settings = {
      main = {
        # 20 pt is roughly the visual size of your old st-wl setup at 2x scale.
        font = "UbuntuMono Nerd Font:size=9";
        dpi-aware = "yes"; # Reads scale from Sway; sharp text on HiDPI.
        pad = "10x10";
        resize-by-cells = "no";
      };

      cursor = {
        style = "underline";
        underline-thickness = "3px";
        blink = "yes";
      };

      colors-dark = {
        # Everforest Dark Medium palette.
        # Mapped from the canonical Everforest source.
        # Reference: https://github.com/sainnhe/everforest/blob/master/palette.md
        background = "2d353b"; # bg0
        foreground = "d3c6aa"; # fg

        # Normal (regular) ANSI colors 0-7
        regular0 = "3d484d"; # bg2 (black)
        regular1 = "e67e80"; # red
        regular2 = "a7c080"; # green
        regular3 = "dbbc7f"; # yellow
        regular4 = "7fbbb3"; # blue
        regular5 = "d699b6"; # magenta
        regular6 = "83c092"; # cyan
        regular7 = "d3c6aa"; # fg (white)

        # Bright ANSI colors 8-15
        bright0 = "475258"; # bg3 (bright black)
        bright1 = "e67e80"; # bright red
        bright2 = "a7c080"; # bright green
        bright3 = "dbbc7f"; # bright yellow
        bright4 = "7fbbb3"; # bright blue
        bright5 = "d699b6"; # bright magenta
        bright6 = "83c092"; # bright cyan
        bright7 = "d3c6aa"; # bright white

        # Selection and cursor colors
        selection-foreground = "2d353b";
        selection-background = "a7c080";
        cursor = "2d353b d3c6aa";
      };
    };
  };
}
