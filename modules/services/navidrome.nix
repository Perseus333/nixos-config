{config, lib, pkgs, ...}:

{
  services.navidrome = {
    enable = true;
    settings = {
      MusicFolder = "/srv/media/harmonics";
      Port = config.ports.navidrome;
    };
  };

  users.users.navidrome.extraGroups = [ "media-public" ];
}
