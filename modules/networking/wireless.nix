{ config, lib, secrets, ... }:

let
  wifiSecretsFile = "${secrets}/shared/wifi-pwds.yaml";
  secretNames = [
    "wifi-ssid-1" "wifi-psk-1"
    "wifi-ssid-2" "wifi-psk-2"
    "wifi-ssid-3" "wifi-psk-3"
  ];
  wifiProfile = n: {
    connection = {
      id = "network${toString n}";
      type = "wifi";
      autoconnect = true;
      permissions = "";
    };
    wifi = {
      mode = "infrastructure";
      ssid = "$WIFI_SSID_${toString n}";
    };
    wifi-security = {
      key-mgmt = "wpa-psk";
      psk = "$WIFI_PSK_${toString n}";
    };
    ipv4.method = "auto";
    ipv6.method = "auto";
  };
in
{
  sops.secrets = lib.genAttrs secretNames (name: {
    sopsFile = wifiSecretsFile;
  });

  sops.templates."wireless-nm-env" = {
    content = ''
      WIFI_SSID_1=${config.sops.placeholder.wifi-ssid-1}
      WIFI_PSK_1=${config.sops.placeholder.wifi-psk-1}
      WIFI_SSID_2=${config.sops.placeholder.wifi-ssid-2}
      WIFI_PSK_2=${config.sops.placeholder.wifi-psk-2}
      WIFI_SSID_3=${config.sops.placeholder.wifi-ssid-3}
      WIFI_PSK_3=${config.sops.placeholder.wifi-psk-3}
    '';
    restartUnits = [ "NetworkManager-ensure-profiles.service" ];
  };

  networking.networkmanager = {
    enable = true;
    ensureProfiles = {
      environmentFiles = [ config.sops.templates."wireless-nm-env".path ];
      profiles = {
        network1 = wifiProfile 1;
        network2 = wifiProfile 2;
        network3 = wifiProfile 3;
      };
    };
  };

  # required by syncthing
  boot.kernel.sysctl = {
    "net.core.rmem_max" = 7340032;
  };
}
