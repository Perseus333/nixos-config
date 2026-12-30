{ config, lib, pkgs, ... }:

{
  networking.useDHCP = false;
  networking.firewall.checkReversePath = "strict";

  virtualisation = {
    vlans = lib.mkForce [ ];
    interfaces.eth1 = {
      vlan = 1;
      assignIP = false;
    };
    graphics = false;
    diskImage = null;
    cores = 1;
  };

  environment.systemPackages = with pkgs; [
    bind.dnsutils
    curl
    iproute2
    netcat-openbsd
    nftables
    openssh
    wireguard-tools
  ];

  system.stateVersion = "25.05";
}
