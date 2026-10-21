{ pkgs, ... }:

let
  lock = "${pkgs.swaylock}/bin/swaylock -fF";
  display = status: "${pkgs.sway}/bin/swaymsg 'output * power ${status}'";
in
{
  programs.swaylock.enable = true;

  services.swayidle = {
    enable = true;
    systemdTarget = "graphical-session.target";

    timeouts = [
      { timeout = 300; command = "${pkgs.brightnessctl}/bin/brightnessctl s 10%"; }
      { timeout = 360; command = lock; }
      { timeout = 420; command = display "off"; resumeCommand = display "on"; }
      { timeout = 900; command = "${pkgs.systemd}/bin/systemctl suspend"; }
    ];

    events = [
      { event = "before-sleep"; command = "${display "off"} && ${lock}"; }
      { event = "after-resume"; command = display "on"; }
      { event = "lock";        command = "${display "off"} && ${lock}"; }
      { event = "unlock";      command = display "on"; }
    ];
  };
}
