{ config, secrets, ... }:
let
  file = "${secrets}/hosts/kazuha.yaml";
in
{
  sops.secrets.wg-kazuha-private-key.sopsFile = file;
  sops.secrets.wg-kazuha-venti-psk.sopsFile = file;

  networking.wg-quick.interfaces.wg-int = {
    # Do not autostart until it's fully working
    autostart = false;
    address = [ "10.8.0.2/32" ];
    dns = [ "10.8.0.1" ];
    mtu = 1280;
    privateKeyFile = config.sops.secrets.wg-kazuha-private-key.path;
    peers = [
      {
        publicKey = "wCP4CrBEY/3DUj1z8oR+eduX4QpEgP9BvTna2aoOcHs=";
        presharedKeyFile = config.sops.secrets.wg-kazuha-venti-psk.path;
        allowedIPs = [ "10.8.0.0/24" ];
        endpoint = "87.106.83.12:${toString config.ivy.ports.wireguard}";
        persistentKeepalive = 25;
      }
    ];
  };
}
