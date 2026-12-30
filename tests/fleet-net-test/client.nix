{ lib, ... }:

{
  imports = [
    ./common.nix
  ];

  networking.hostName = "fleet-client";

  networking.interfaces.eth1.ipv4.addresses = [
    { address = "203.0.113.20"; prefixLength = 24; }
  ];

  virtualisation.interfaces.eth2 = {
    vlan = 2;
    assignIP = false;
  };

  networking.interfaces.eth2.ipv4.addresses = [
    { address = "192.168.50.20"; prefixLength = 24; }
  ];

  networking.wireguard.interfaces.wg-int = {
    ips = [ "10.8.0.2/32" ];
    mtu = 1280;
    privateKeyFile = "/run/wg-test/wg-int.key";
    generatePrivateKeyFile = true;
    peers = [ ];
  };

  virtualisation.memorySize = 512;
}
