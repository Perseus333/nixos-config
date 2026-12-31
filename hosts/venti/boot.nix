{ config, lib, pkgs, ... }:

{
  boot = {
    initrd.luks.devices.cryptsystem.crypttabExtraOpts = [ "tpm2-device=auto" ];
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    initrd = {
      network.enable = true;
      # To always have SSH access even when the system is borked
      # Main resource: https://wiki.nixos.org/wiki/Remote_disk_unlocking
      network.ssh = {
        enable = true;
        port = config.ivy.ports.initrd-ssh;
        authorizedKeys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPL8XZ7KIhJ7SacYc0efJ+FQyCklHRBFLFhKDR7BPpU2 perseus@kazuha"
          "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIO0nWPCSX+E6Ze1tyHUZABf4gkfTjcxs5fXuqy6EfoYkAAAABHNzaDo= perseus@kazuha"
          "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPdXXZV1q964neYidTdL/fdyPuIhYzn353qe/G2BP4GvAAAABHNzaDo= perseus@kazuha"
        ];
        hostKeys = [
          "/persist/etc/initrd/ssh/initrd_ed25519_key"
        ];
        extraConfig = ''
          PerSourcePenalties crash:3h invaliduser:5m authfail:5m max:15m overflow:deny-all
          PerSourcePenaltyExemptList 127.0.0.1/32,::1/128,10.8.0.0/24,192.168.0.0/16
        '';
      };
      availableKernelModules = [
        "r8169" # Ethernet driver
      ];

      systemd.network = {
        enable = true;
        networks."eno1" = {
          matchConfig.Name = "eno1";
          networkConfig.DHCP = "ipv4";
        };
      };

      # Adapted from: https://elis.nu/blog/2026/04/nixos-zfs-remote-unlock-over-ssh/
      systemd.services.luks-ssh-unlock-setup = {
        description = "Prepare root .profile for LUKS passphrase via SSH";
        wantedBy    = [ "initrd.target" ];
        before      = [ "cryptsetup.target" ];
        unitConfig.DefaultDependencies = false;
        serviceConfig.Type = "oneshot";
        script = ''
          mkdir -p /var/empty
          printf '%s\n' "systemd-tty-ask-password-agent --watch" > /var/empty/.profile
        '';
      };
    };
  };
}
