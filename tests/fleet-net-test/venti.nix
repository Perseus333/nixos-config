{ config, lib, pkgs, ... }:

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

  networking.hostName = "fleet-venti";
  users.users.non = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
  ivy.roles.server.enable = true;
  ivy.roles.server.adblock.enable = false;
  ivy.roles.server.cert-manager.enable = false;

  services.unbound.enable = true;
  services.caddy.enable = true;
  services.resolved.enable = lib.mkForce false;

  networking.interfaces.eth1.ipv4.addresses = [
    { address = "203.0.113.30"; prefixLength = 24; }
  ];

  virtualisation.interfaces.eth2 = {
    vlan = 2;
    assignIP = false;
  };

  networking.interfaces.eth2.ipv4.addresses = [
    { address = "192.168.50.10"; prefixLength = 24; }
  ];

  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.8.0.1/24" ];
    mtu = 1280;
    privateKeyFile = "/run/wg-test/wg0.key";
    generatePrivateKeyFile = true;
    peers = [ ];
  };

  caddy.services = {
    "home" = config.ivy.ports.glance;
  };

  services.caddy.virtualHosts."home.perseuslynx.dev" = {
    useACMEHost = lib.mkForce null;
    extraConfig = lib.mkForce ''
      tls internal
      reverse_proxy ${config.caddy.proxyTarget}:${toString config.ivy.ports.glance}
    '';
  };

  systemd.services.fleet-backend = {
    wantedBy = [ "multi-user.target" ];
    preStart = ''
      mkdir -p /tmp/fleet-backend
      printf 'fleet-net-ok\n' > /tmp/fleet-backend/index.html
    '';
    serviceConfig = {
      ExecStart = "${pkgs.python3}/bin/python3 -m http.server ${toString config.ivy.ports.glance} --bind 127.0.0.1 --directory /tmp/fleet-backend";
      Restart = "always";
    };
  };

  virtualisation.memorySize = 1024;
}
