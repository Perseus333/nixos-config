{ config, lib, ... }:

{
  imports = [
    ./adblock.nix
    ./caddy.nix
    ./cert-manager.nix
    ./port-map.nix
    ./ssh.nix
    ./unbound.nix
    ./wireguard.nix
  ];

  config = lib.mkMerge [

    # Keep default from 26.05
    { networking.firewall.checkReversePath = "strict"; }

    # Loaded by all:
    # - SSH
    # - Wireguard
    # - Port-map

    (lib.mkIf config.ivy.roles.server.enable {
      services.caddy.enable = lib.mkDefault true;
      services.unbound.enable = lib.mkDefault true;

      ivy.roles.server.adblock.enable = lib.mkDefault true;
      ivy.roles.server.cert-manager.enable = lib.mkDefault true;
    })
  ];
}
