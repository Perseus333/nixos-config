{config, lib, secrets, ...}:

{
  sops.secrets."kavita-token" = {
    owner = "kavita";
    sopsFile = "${secrets}/services/kavita.yaml";
  };

  services.kavita = {
    enable = true;
    credentials."kavita-token" = config.sops.secrets."kavita-token".path;
    settings = {
      IpAddresses = "127.0.0.1";
      Port = config.ivy.ports.kavita;
      TokenKey = "@kavita-token@";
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
