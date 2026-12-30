{ config, pkgs, ... }:

{
  services.vikunja = {
    enable = true;
    address = "127.0.0.1";
    port = config.ivy.ports.vikunja;
    frontendScheme = "https";
    frontendHostname = "todo.perseuslynx.dev";
 };
}
