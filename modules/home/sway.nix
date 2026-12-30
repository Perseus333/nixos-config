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
          "${mod}+m" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper maximize";
          "${mod}+Shift+m" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper maximize hidebar";

          "${mod}+p" =
            ''exec grim -g "$(slurp)" - | tee ~/Pictures/Screenshots/Screenshot_$(date +%Y%m%d-%H%M%S).png | wl-copy'';
          "${mod}+Shift+p" =
            "exec grim - | tee ~/Pictures/Screenshots/Screenshot_$(date +%Y%m%d-%H%M%S).png | wl-copy";

          "${mod}+Shift+w" = "exec brightnessctl s 2%-";
          "${mod}+Shift+f" = "exec brightnessctl s 2%+";

          "${mod}+Ctrl+Right" = "workspace next";
          "${mod}+Ctrl+Left" = "workspace prev";

          "${mod}+Right" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper cycle next";
          "${mod}+Left" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper cycle prev";
          "Alt+Tab" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper cycle next";

          "${mod}+Shift+Left" = "resize grow left 30 px";
          "${mod}+Shift+Right" = "resize grow right 30 px";
          "${mod}+Shift+Up" = "resize grow up 30 px";
          "${mod}+Shift+Down" = "resize grow down 30 px";

          "${mod}+Alt+Left" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper move left";
          "${mod}+Alt+Right" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper move right";
          "${mod}+Alt+Up" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper move up";
          "${mod}+Alt+Down" = "exec ${config.home.homeDirectory}/.local/bin/sway-helper move down";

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
        { command = "${config.home.homeDirectory}/.local/bin/sway-helper daemon"; }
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

  home.file.".local/bin/sway-helper" = {
    source = pkgs.writers.writePython3 "sway-helper" {
      libraries = [ pkgs.python3Packages.i3ipc ];
      flakeIgnore = [ "E501" "W503" ];
    } (builtins.readFile ../../scripts/sway-helper.py);
    executable = true;
  };

  wayland.windowManager.sway.extraConfig = ''
    smart_borders on
    for_window [app_id="^helium$"] focus
    for_window [class="^Helium$"] focus
    for_window [app_id="^obsidian$"] focus
    for_window [class="^obsidian$"] focus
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
