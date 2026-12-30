{ config, lib, pkgs, ... }:

{
  assertions = [
    {
      assertion = config.ivy.ports.jellyfin == 8096;
      message = "Jellyfin's implicit HTTP port is 8096; keep config.ivy.ports.jellyfin in sync.";
    }
  ];

  services.jellyfin = {
    enable = true;
  };

  users.users.jellyfin.extraGroups =[ "media-public" ];

  environment.systemPackages = [
    pkgs.jellyfin
    pkgs.jellyfin-web
    pkgs.jellyfin-ffmpeg
  ];

  systemd.services.jellyfin.serviceConfig = {
    PrivateDevices      = false;
    DeviceAllow         = [ "/dev/dri rw" ];
    SupplementaryGroups = [ "video" "render" ];

    ReadWritePaths = [
      "/var/lib/jellyfin"
      "/var/cache/jellyfin"
      "/srv/media"
    ];

    MemoryDenyWriteExecute = false;
  };
}
