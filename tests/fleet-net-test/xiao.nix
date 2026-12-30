{ config, lib, ... }:

{
  imports = [
    ./common.nix
    ../../modules/base/roles.nix
    ../../modules/networking/port-map.nix
    ../../modules/networking/wireguard.nix
    ../../modules/networking/caddy.nix
    ../../modules/networking/unbound.nix
    ../../modules/networking/ssh.nix
  ];

  networking.hostName = "fleet-xiao";
  users.users.non = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
  ivy.roles.relay.enable = true;

  networking.interfaces.eth1.ipv4.addresses = [
    { address = "203.0.113.10"; prefixLength = 24; }
  ];

  ivy.firewall-zones.relay.externalInterface = "eth1";
  ivy.firewall-zones.zones.publicPorts = [
    { port = 8443; proto = "tcp"; targetPort = config.ivy.ports.https; }
  ];

  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.8.0.5/24" ];
    mtu = 1280;
    privateKeyFile = "/run/wg-test/wg0.key";
    generatePrivateKeyFile = true;
    peers = [ ];
  };

  virtualisation.memorySize = 512;
}
