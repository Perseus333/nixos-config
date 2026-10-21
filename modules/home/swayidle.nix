{ pkgs, ... }:

let
  lock = "${pkgs.swaylock}/bin/swaylock -fF";
  display = status: "${pkgs.sway}/bin/swaymsg 'output * power ${status}'";
  brightness = "${pkgs.brightnessctl}/bin/brightnessctl";
in
{
  programs.swaylock = {
    enable = true;
    settings = {
      color = "2d353b";
      inside-color = "343f44";
      line-color = "475258";

      text-color = "d3c6aa";
      key-hl-color = "a7c080";
      bs-hl-color = "e67e80";

      ring-ver-color = "d3c6aa"; 
      ring-color = "d3c6aa";
      separator-color = "475258";

      inside-ver-color = "dbbc7f";
      inside-wrong-color = "e67e80";
      inside-clear-color = "343f44";
      text-clear-color = "d3c6aa";
   };
 };

  services.swayidle = {
    enable = true;
    systemdTarget = "graphical-session.target";

    timeouts = [
      {
	timeout = 300;
	command = "${brightness} --save && ${brightness} s 10%";
	resumeCommand = "${brightness} --restore";
      }
      { timeout = 360; command = "${pkgs.systemd}/bin/systemctl suspend"; }
    ];

    events = [
      { event = "before-sleep"; command = "${display "off"} && ${lock}"; }
      { event = "after-resume"; command = "${display "on"} && ${brightness} --restore"; }
      { event = "lock";         command = "${display "off"} && ${lock}"; }
      { event = "unlock";       command = "${display "on"} && ${brightness} --restore"; }
    ];
  };
}
