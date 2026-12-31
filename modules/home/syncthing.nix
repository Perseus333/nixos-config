{ osConfig, ... }:

{
  services.syncthing = {
    enable = true;

    overrideDevices = true;
    overrideFolders = true;

    guiAddress = "127.0.0.1:${toString osConfig.ivy.ports.syncthing}";

    settings = {
      options = {
        natEnabled = false;
        urAccepted = -1;
        listenAddresses = [
          "tcp://0.0.0.0:${toString osConfig.ivy.ports.syncthing-transfer}"
          "quic://0.0.0.0:${toString osConfig.ivy.ports.syncthing-transfer}"
        ];
      };

      devices = {
        "venti" = {
          id = "PIBRJHY-IB5RALG-IK7PYKZ-YN3LFYA-BAMKRUN-MPICGNG-OCPGEEX-R6DTYAF";
          addresses = [
            "tcp://10.8.0.1:${toString osConfig.ivy.ports.syncthing-transfer}"
          ];
        };
      };

      folders = {
        "hot-storage" = {
          path = "/home/perseus";
          type = "sendonly";
          devices = [ "venti" ];
          ignorePatterns = [
            "!/Perseus"
            "!/Perseus/**"
            "!/Documents"
            "!/Documents/**"
            "!/Downloads"
            "!/Downloads/**"
            "!/Videos"
            "!/Videos/**"
            "!/.pi"
            "!/.pi/**"
            "!/nixos"
            "!/nixos/**"
            "**"
          ];
        };
        "ltp-screenshots" = {
          path = "/home/perseus/Pictures/Screenshots";
          type = "sendonly";
          devices = [ "venti" ];
        };
      };
    };
  };
}
