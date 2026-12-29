{config, lib, secrets, ...}:

{
  sops.secrets."kavita-token" = {
    owner = "kavita";
    sopsFile = "${secrets}/services/kavita.yaml";
  };

  services.kavita = {
    enable = true;
    settings = {
      Port = config.ports.kavita;
      TokenKey = config.sops.secrets."kavita-token".path;
    };
    dataDir = "/var/lib/kavita";
  };

  users.users.kavita.extraGroups = [ "media-public" ];

  systemd.services.kavita = {
    serviceConfig = {
      StateDirectory = "kavita";
      ReadWritePaths = [ "/var/lib/kavita" ];
    };
  };
}
