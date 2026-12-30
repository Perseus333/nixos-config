{ config, secrets, ... }:
let
  file = "${secrets}/hosts/kazuha.yaml";
in
{
  sops.secrets.wg-kazuha-private-key.sopsFile = file;
  sops.secrets.wg-kazuha-xiao-psk.sopsFile = file;

  networking.resolvconf = {
    extraConfig = ''
      key_order='lo lo[0-9]* wg-int'
      inclusive_keys=wg-int
    '';
    extraOptions = [
      "timeout:1"
      "attempts:1"
    ];
  };

  networking.wg-quick.interfaces.wg-int = {
    autostart = true;
    address = [ "10.8.0.2/32" ];
    dns = [ "10.8.0.1" ];
    mtu = 1280;
    privateKeyFile = config.sops.secrets.wg-kazuha-private-key.path;
    peers = [
      {
        publicKey = "6Sf+v5/ZpUFXK4BKaz5GrxafGe3V2VXkSPpAKs1seC8=";
        presharedKeyFile = config.sops.secrets.wg-kazuha-xiao-psk.path;
        allowedIPs = [ "10.8.0.0/24" ];
        endpoint = "87.106.83.12:${toString config.ivy.ports.wireguard}";
        persistentKeepalive = 25;
      }
    ];
  };
}
