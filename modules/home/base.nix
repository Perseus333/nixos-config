{ pkgs, ... }:

{
  home.sessionVariables = {
    XCURSOR_SIZE = "18";
    XCURSOR_THEME = "Adwaita";
  };

  xresources.properties = {
    "Xft.dpi" = 192;
  };
}
