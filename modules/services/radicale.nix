{ config, secrets, ...}:

{
  sops.secrets."radicale-creds" = {
    owner = "radicale";
    sopsFile = "${secrets}/services/radicale.yaml";
  };

  services.radicale = {
    enable = true;
    settings = {
      auth = {
        type = "htpasswd";
        htpasswd_filename = config.sops.secrets."radicale-creds".path;
        htpasswd_encryption = "bcrypt";
      };
      server.hosts = [ "127.0.0.1:${toString config.ivy.ports.radicale}" ];
      storage = {
        type = "multifilesystem";
        filesystem_folder = "/var/lib/radicale";
      };
    };
  };
}
