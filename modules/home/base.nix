{ pkgs, ... }:

{
  home.sessionVariables = {
    XCURSOR_SIZE = "24";
    XCURSOR_THEME = "Adwaita";
  };

  xresources.properties = {
    "Xft.dpi" = 192;
  };
}
