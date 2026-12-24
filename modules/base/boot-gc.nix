# Simplified from niteria/boot-gc-nix (MIT)
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.boot-gc;
in
{
  options.services.boot-gc = {
    enable = lib.mkEnableOption "delayed garbage collection of old NixOS generations";

    keep = lib.mkOption {
      type = lib.types.int;
      default = 5;
      description = "Number of most recent generations to keep.";
    };

    delay = lib.mkOption {
      type = lib.types.str;
      default = "1h";
      description = "Delay after boot before running GC.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.timers.boot-gc = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = cfg.delay;
        OnUnitActiveSec = "1d";
      };
    };

    systemd.services.boot-gc = {
      serviceConfig = {
        Type = "oneshot";
        Nice = 19;
        IOSchedulingClass = "idle";
        CPUSchedulingPolicy = "idle";
      };
      script = ''
        set -e
        ${pkgs.nix}/bin/nix-env \
          --profile /nix/var/nix/profiles/system \
          --delete-generations +${toString cfg.keep}
        ${pkgs.nix}/bin/nix-collect-garbage
      '';
    };
  };
}
