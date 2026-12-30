{ lib, pkgs, config, ... }:

{
  services.forgejo = {
    enable = true;
    database.type = "postgres";
    lfs.enable = true;
    settings = {
      server = {
        DOMAIN = "git.perseuslynx.dev";
        ROOT_URL = "https://git.perseuslynx.dev/"; 
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = config.ivy.ports.forgejo;
        DISABLE_SSH = true;
      };
      DEFAULT.APP_NAME = "Hefesto";
      service.DISABLE_REGISTRATION = true;
      session = {
        COOKIE_SECURE = true;
        # Sessions last for 1 week
        SESSION_LIFE_TIME = 86400 * 7;
      };
      actions = {
        ENABLED = true;
        DEFAULT_ACTIONS_URL = "https://code.forgejo.org";
      };
    };
  };
  systemd.services.forgejo.serviceConfig = {
    MemoryDenyWriteExecute = lib.mkForce false;
    SystemCallFilter = [ "@system-service" "@network-io" "@memlock" "~@privileged" ];
  };

  environment.systemPackages = with pkgs; [ forgejo forgejo-cli ];
}
