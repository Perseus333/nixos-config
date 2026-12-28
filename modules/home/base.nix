{ pkgs, ... }:

{
  home.file.".local/bin/update-ivy-docs" = {
    source = ../../scripts/update-ivy-docs.sh;
    executable = true;
  };

  home.sessionVariables = {
    XCURSOR_SIZE = "18";
    XCURSOR_THEME = "Adwaita";
  };

  xresources.properties = {
    "Xft.dpi" = 192;
  };
}
