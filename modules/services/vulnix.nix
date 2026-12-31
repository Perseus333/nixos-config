{ config, pkgs, secrets, ... }:

let
  report = pkgs.writers.writePython3 "vulnix-report" {
    flakeIgnore = [ "E501" "W503" ];
  } (builtins.readFile ../../scripts/vulnix-report.py);
in
{
  sops.secrets."vulnix-discord-webhook" = {
    sopsFile = "${secrets}/services/vulnix.yaml";
  };

  systemd.services.vulnix = {
    description = "Scan NixOS hosts for High and Critical vulnerabilities";
    requires = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [
      config.nix.package
      pkgs.vulnix
    ];
    environment = {
      HOME = "/var/lib/vulnix";
      XDG_CACHE_HOME = "/var/lib/vulnix/.cache";
    };
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "vulnix";
      LoadCredential = "discord-webhook:${config.sops.secrets."vulnix-discord-webhook".path}";
      ExecStart = "${report}/bin/vulnix-report";
    };
  };

  systemd.timers.vulnix = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "15min";
      OnUnitActiveSec = "1d";
      Persistent = true;
    };
  };
}
