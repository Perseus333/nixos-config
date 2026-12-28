{ ... }:

{
  disko.devices = {
    disk.nixos = {
      type = "disk";
      device = "/dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c";
      content = {
        type = "luks";
        name = "cryptroot";

        extraFormatArgs = [
          "--type"
          "luks2"
          "--pbkdf"
          "argon2id"
          "--label"
          "cryptroot"
        ];

        settings = {
          allowDiscards = true;
          bypassWorkqueues = true;
        };

        content = {
          type = "btrfs";
          extraArgs = [
            "-f"
            "-L"
            "nixos"
          ];
          subvolumes = {
            "@root" = {
              mountpoint = "/";
              mountOptions = [
                "compress=zstd"
                "noatime"
              ];
            };
            "@home" = {
              mountpoint = "/home";
              mountOptions = [
                "compress=zstd"
                "noatime"
              ];
            };
            "@nix" = {
              mountpoint = "/nix";
              mountOptions = [
                "compress=zstd"
                "noatime"
              ];
            };
            "@persist" = {
              mountpoint = "/persist";
              mountOptions = [
                "compress=zstd"
                "noatime"
              ];
            };
          };
        };
      };
    };

    disk.boot = {
      type = "disk";
      device = "/dev/disk/by-partuuid/8ee68ef0-ac6b-4851-9cbd-be5ba35c8755";
      destroy = false;
      content = {
        type = "filesystem";
        format = "vfat";
        mountpoint = "/boot";
        mountOptions = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
    };
  };

  fileSystems."/persist".neededForBoot = true;
}
