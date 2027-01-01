{ config, lib, pkgs, ... }:

let
  secretValue = name:
    if name == "searx-env" then "SEARX_SECRET=test"
    else if name == "vaultwarden-env" then "VAULTWARDEN_TEST=1"
    else if name == "radicale-creds" then ""
    else "test";
in
{
  imports = [
    ../../modules/base/hardening-profiles.nix
    ../../modules/base/roles.nix
    ../../modules/base/users.nix
    ../../modules/networking/adblock.nix
    ../../modules/networking/caddy.nix
    ../../modules/networking/port-map.nix
    ../../modules/networking/unbound.nix
    ../../modules/networking/wireless.nix
    ../../modules/services
    ../../hosts/venti/hardening-assignments.nix
  ];

  options.sops.secrets = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ config, ... }: {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
          default = config._module.args.name;
        };
        sopsFile = lib.mkOption {
          type = lib.types.anything;
          default = "";
        };
        sopsFileHash = lib.mkOption {
          type = lib.types.str;
          default = "";
        };
        key = lib.mkOption {
          type = lib.types.str;
          default = "";
        };
        path = lib.mkOption {
          type = lib.types.str;
          default =
            if config.neededForUsers then
              "/run/secrets-for-users/${config.name}"
            else
              "/run/secrets/${config.name}";
        };
        format = lib.mkOption {
          type = lib.types.str;
          default = "yaml";
        };
        mode = lib.mkOption {
          type = lib.types.str;
          default = "0400";
        };
        owner = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
        };
        group = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
        };
        uid = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = 0;
        };
        gid = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = 0;
        };
        neededForUsers = lib.mkOption {
          type = lib.types.bool;
          default = false;
        };
        restartUnits = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
        reloadUnits = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
      };
    }));
    default = { };
  };

  options.sops.placeholder = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
  };

  options.sops.templates = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ config, ... }: {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
          default = config._module.args.name;
        };
        content = lib.mkOption {
          type = lib.types.str;
          default = "";
        };
        path = lib.mkOption {
          type = lib.types.str;
          default = "/run/secrets/rendered/${config.name}";
        };
        restartUnits = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
        reloadUnits = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
      };
    }));
    default = { };
  };

  config = {
    sops.placeholder = lib.genAttrs [
      "wifi-ssid-1" "wifi-psk-1"
      "wifi-ssid-2" "wifi-psk-2"
      "wifi-ssid-3" "wifi-psk-3"
    ] (_: "test");

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    nixpkgs.config.allowUnfree = true;
    networking.hostName = "venti-vm";
    system.stateVersion = "25.05";

    ivy.roles.server.enable = true;
    ivy.roles.server.adblock.enable = true;
    services.unbound.enable = true;
    services.caddy.enable = true;
    services.resolved.enable = lib.mkForce false;

    virtualisation = {
      memorySize = 4096;
      cores = 2;
      graphics = false;
      diskImage = null;
    };
    services.getty.autologinUser = lib.mkForce "root";

    users.users.non.hashedPasswordFile = lib.mkForce null;
    users.users.non.hashedPassword = lib.mkForce "!";
    users.groups.video = { };
    users.groups.render = { };

    virtualisation.fileSystems."/mnt/backup" = {
      device = "tmpfs";
      fsType = "tmpfs";
      options = [ "defaults" "size=64M" ];
    };

    virtualisation.fileSystems."/var/lib/jellyfin" = {
      device = "tmpfs";
      fsType = "tmpfs";
      options = [ "defaults" "size=3G" ];
    };

    virtualisation.fileSystems."/var/cache/jellyfin" = {
      device = "tmpfs";
      fsType = "tmpfs";
      options = [ "defaults" "size=3G" ];
    };

    networking.localCommands = ''
      ip addr add 10.8.0.1/32 dev lo 2>/dev/null || true
    '';

    systemd.tmpfiles.rules = [
      "d /var/lib/vaultwarden 0700 vaultwarden vaultwarden - -"
      "f /var/lib/vaultwarden/vm-test-backup 0600 vaultwarden vaultwarden - test-backup"
      "d /var/lib/radicale 0700 radicale radicale - -"
    ];

    systemd.services.vulnix.path = lib.mkForce [
      (pkgs.writeShellScriptBin "nix" ''
        if [[ "$1" == "eval" ]]; then
          if [[ "$*" == *"--json"* ]]; then
            echo '[]'
          else
            echo '/nix/store/fake.drv'
          fi
        elif [[ "$1" == "path-info" ]]; then
          echo '{}'
        fi
      '')
    ];

    system.activationScripts.ventiVmSecrets.text = lib.concatStringsSep "\n" (
      [ ''
        install -d -m 0755 /run/secrets /run/secrets-for-users
      '' ]
      ++ lib.mapAttrsToList (name: secret: ''
        printf '%s\n' ${lib.escapeShellArg (secretValue name)} > ${lib.escapeShellArg secret.path}
        chmod 0444 ${lib.escapeShellArg secret.path}
      '') config.sops.secrets
    );
  };
}
