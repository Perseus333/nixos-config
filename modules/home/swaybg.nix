{ config, pkgs, ... }:

{
  home.packages = [ pkgs.swaybg ];

  systemd.user.services.swaybg = {
    Unit = {
      Description = "Wallpaper daemon for Wayland";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = "${pkgs.swaybg}/bin/swaybg --image ${config.home.homeDirectory}/wall/racecar.png --mode fill";
      Restart = "on-failure";
    };
  };
}
