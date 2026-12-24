{ config, lib, ... }:
let
  roles = config.ivy.roles;
in
{
  options.ivy.roles = {
    server = {
      enable = lib.mkEnableOption "home server role. Hosts services and is not exposed to the internet.";

      adblock = {
        enable = lib.mkEnableOption "SteveP blacklist (full) into Unbound's blocklist.";
      };

      cert-manager = {
        enable = lib.mkEnableOption "automated Let's Encrypt SSL certificates with acme-dns";
      };
    };

    relay = {
      enable = lib.mkEnableOption "Public relay role. Forwards traffic to the server.";
    };

    client.enable = lib.mkEnableOption "personal workstation role";
  };

  config.assertions = [
    {
      assertion =
        lib.count lib.id [
          roles.server.enable
          roles.relay.enable
          roles.client.enable
        ] <= 1;
      message = "A host's role can only be one of: server, relay or client";
    }
  ];
}
