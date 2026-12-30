{ pkgs, config, lib, ... }:

let
  # A minimal status generator that speaks i3bar's JSON protocol.
  # Reads volume from pipewire (wpctl), battery from sysfs, date from `date`.
  statusScript = pkgs.writeShellScript "sway-status" ''
    echo '{"version":1}'
    echo '['
    while true; do
      vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null \
            | awk '{printf "%d", $2 * 100}')
      bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)
      bat=''${bat:-?}
      date=$(date '+%a %d %b %H:%M')
      echo "[{\"name\":\"volume\",\"full_text\":\"$vol\"},{\"name\":\"battery\",\"full_text\":\"''${bat}%\"},{\"name\":\"clock\",\"full_text\":\"$date\"}],"
      sleep 5
    done
  '';
in
{
  # i3status-rust block removed entirely.

  wayland.windowManager.sway.config.bars = [
    {
      position = "bottom";
      statusCommand = "${statusScript}";
      fonts = {
        names = [ "UbuntuMono Nerd Font" ];
        size = 10.0;
      };

      colors = {
        background = "#2b3339";
        statusline = "#d3c6aa";
        separator  = "#5c6a72";

        focusedWorkspace = {
          background = "#3a454a";
          border     = "#3a454a";
          text       = "#d3c6aa";
        };
        activeWorkspace = {
          background = "#2b3339";
          border     = "#2b3339";
          text       = "#d3c6aa";
        };
        inactiveWorkspace = {
          background = "#2b3339";
          border     = "#2b3339";
          text       = "#859289";
        };
        urgentWorkspace = {
          background = "#e67e80";
          border     = "#e67e80";
          text       = "#2b3339";
        };
        bindingMode = {
          background = "#2b3339";
          border     = "#2b3339";
          text       = "#d3c6aa";
        };
      };
    }
  ];
}
