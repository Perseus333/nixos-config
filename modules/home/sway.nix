{
  pkgs,
  config,
  lib,
  ...
}:

{
  home.packages = [ pkgs.autotiling-rs ];

  wayland.windowManager.sway = {
    enable = true;
    xwayland = true;

    # Necessary to enable custom keyboard layout
    checkConfig = false;

    config = {
      modifier = "Mod4"; # Super Key
      terminal = "foot";

      window.border = 2;
      window.titlebar = false;

      colors = {
        background = "#2d353b";
        focused = {
          border = "#a7c080";
          background = "#2d353b";
          text = "#d3c6aa";
          indicator = "#a7c080";
          childBorder = "#a7c080";
        };
        focusedInactive = {
          border = "#3d484d";
          background = "#2d353b";
          text = "#d3c6aa";
          indicator = "#3d484d";
          childBorder = "#3d484d";
        };
        unfocused = {
          border = "#3d484d";
          background = "#2d353b";
          text = "#859289";
          indicator = "#3d484d";
          childBorder = "#3d484d";
        };
        urgent = {
          border = "#e67e80";
          background = "#2d353b";
          text = "#d3c6aa";
          indicator = "#e67e80";
          childBorder = "#e67e80";
        };
        placeholder = {
          border = "#2d353b";
          background = "#2d353b";
          text = "#d3c6aa";
          indicator = "#2d353b";
          childBorder = "#2d353b";
        };
      };

      keybindings =
        let
          mod = config.wayland.windowManager.sway.config.modifier;
        in
        lib.mkOptionDefault {
          "${mod}+n" = "exec foot";
          "${mod}+e" = "exec ${pkgs.wofi}/bin/wofi --show drun";
          "${mod}+i" = "exec ${pkgs.helium}/bin/helium";

          "${mod}+w" = "kill";
          "${mod}+m" = "exec ${config.home.homeDirectory}/.local/bin/sway-maximize";
          "${mod}+Shift+m" = "exec ${config.home.homeDirectory}/.local/bin/sway-maximize hidebar";

          "${mod}+p" =
            ''exec grim -g "$(slurp)" - | tee ~/Pictures/Screenshots/Screenshot_$(date +%Y%m%d-%H%M%S).png | wl-copy'';
          "${mod}+Shift+p" =
            "exec grim - | tee ~/Pictures/Screenshots/Screenshot_$(date +%Y%m%d-%H%M%S).png | wl-copy";

          "${mod}+Shift+w" = "exec brightnessctl s 2%-";
          "${mod}+Shift+f" = "exec brightnessctl s 2%+";

          "${mod}+Ctrl+Right" = "workspace next";
          "${mod}+Ctrl+Left" = "workspace prev";

          "${mod}+Right" = "exec ${config.home.homeDirectory}/.local/bin/cyclon next";
          "${mod}+Left" = "exec ${config.home.homeDirectory}/.local/bin/cyclon prev";
          "Alt+Tab" = "exec ${config.home.homeDirectory}/.local/bin/cyclon next";

          "${mod}+Shift+Left" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile resize left";
          "${mod}+Shift+Right" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile resize right";
          "${mod}+Shift+Up" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile resize up";
          "${mod}+Shift+Down" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile resize down";

          "${mod}+Alt+Left" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile move left";
          "${mod}+Alt+Right" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile move right";
          "${mod}+Alt+Up" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile move up";
          "${mod}+Alt+Down" = "exec ${config.home.homeDirectory}/.local/bin/sway-tile move down";

          "XF86AudioRaiseVolume" = "exec ${pkgs.wireplumber}/bin/wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%+";
          "XF86AudioLowerVolume" = "exec ${pkgs.wireplumber}/bin/wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-";
          "XF86AudioMute" = "exec ${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          "XF86AudioMicMute" = "exec ${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";

          # Brightness (repeat enabled)
          "XF86MonBrightnessUp" = "exec ${pkgs.brightnessctl}/bin/brightnessctl s 2%+";
          "XF86MonBrightnessDown" = "exec ${pkgs.brightnessctl}/bin/brightnessctl s 2%-";
        };

      input = {
        "type:keyboard" = {
          xkb_layout = "es-cm,us";
          xkb_options = "grp:win_space_toggle";
        };

        "1118:2479:Microsoft_Surface_045E:09AF_Touchpad" = {
          natural_scroll = "enabled";
          tap = "enabled";
        };
      };

      output = {
        "*" = {
          bg = "#2d353b solid_color";
        };
      };

      seat = {
        "seat0" = {
          xcursor_theme = "Adwaita 18";
        };
      };

      startup = [
        # Hyprland Dwindle-like autotiling
        { command = "autotiling-rs"; }
        { command = "${config.home.homeDirectory}/.local/bin/smart-borders"; }
        { command = "${config.home.homeDirectory}/.local/bin/sway-follow-window"; }
        { command = "${config.home.homeDirectory}/.local/bin/sway-maximize watch"; }
      ];

      defaultWorkspace = "workspace number 1";
      assigns = {
        "2" = [
          { app_id = "^helium$"; }
          { class = "^Helium$"; }
        ];
        "4" = [
          { app_id = "^obsidian$"; }
          { class = "^obsidian$"; }
        ];
      };
    };
  };

  home.file."Pictures/Screenshots/.keep".text = "";

  home.file.".local/bin/cyclon" = {
    source = ../../scripts/cyclon.sh;
    executable = true;
  };

  home.file.".local/bin/smart-borders" = {
    source = ../../scripts/smart-borders.sh;
    executable = true;
  };

  home.file.".local/bin/sway-follow-window" = {
    source = ../../scripts/sway-follow-window.sh;
    executable = true;
  };

  home.file.".local/bin/sway-tile" = {
    source = ../../scripts/sway-tile.sh;
    executable = true;
  };

  home.file.".local/bin/sway-maximize" = {
    source = ../../scripts/sway-maximize.sh;
    executable = true;
  };

  wayland.windowManager.sway.extraConfig = ''
    bindgesture swipe:3:left workspace next
    bindgesture swipe:3:right workspace prev
  '';

  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 18;
    gtk.enable = true;
    x11.enable = true;
  };

  gtk.enable = true;
  gtk.colorScheme = "dark";

  qt.enable = true;
  qt.platformTheme.name = "gtk3";

  xdg.configFile."xkb/symbols/es-cm".source = ../client/xkb/es-cm;
}
