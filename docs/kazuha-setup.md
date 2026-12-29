# Kazuha Imperative Steps

This guide covers the steps outside of the NixOS config needed for kazuha's storage security, Secure Boot, firmware updates, TPM and cleanup. It assumes the Surface Pro 9 hardware and disks defined in `hosts/kazuha/disko.nix`. Apply config changes with `switch-nixos`.

## Contents

- [LUKS](#luks)
- [SOPS and user password](#sops-and-user-password)
- [Secure Boot (lanzaboote)](#secure-boot-lanzaboote)
- [Firmware updates](#firmware-updates)
- [TPM2 and PIN](#tpm2-and-pin)
- [WireGuard (optional)](#wireguard-optional)
- [Cleanup and UEFI](#cleanup-and-uefi)
- [Verification](#verification)

## LUKS

The root disk is a LUKS2 container named `cryptroot` on `/dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c`. `/boot` is a separate unencrypted ESP and the swapfile lives on the encrypted root.

Fresh install only (destroys the configured LUKS and `/boot` partitions):

```sh
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- --mode destroy,format,mount --flake .#kazuha
sudo nixos-install --flake .#kazuha --no-root-passwd
```

Keep the LUKS passphrase keyslot; never remove it. Verify the header and keyslots with:

```sh
sudo cryptsetup luksDump /dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c
```

`/boot` permissions and bootloader editing are declarative in `hosts/kazuha/disko.nix` and `modules/client/boot.nix`. Check them with:

```sh
findmnt /boot                       # fmask=0077,dmask=0077
sudo cat /boot/loader/loader.conf   # editor false
```

Keep a recovery USB and the LUKS passphrase offline.

## SOPS and user password

Kazuha decrypts secrets with `/var/lib/sops-nix/key.txt`; keep it backed up offline. The user password hash is `perseus-kazuha-pwd-hash` in `secrets/hosts/kazuha.yaml`, and `users.mutableUsers = false`, so `passwd` changes do not persist. To change the password, edit that secret and run `switch-nixos`. See `docs/managing-secrets.md` for key handling.

```sh
sudo ls -l /var/lib/sops-nix/key.txt
```

## Secure Boot (lanzaboote)

Lanzaboote is enabled for kazuha only, with keys in `/var/lib/sbctl`. The config also sets systemd-boot `editor = false` and disables systemd-boot in favour of lanzaboote.

1. In Surface UEFI, leave Secure Boot **disabled** (Setup Mode). Keep **Secure Core disabled**: on Surface Pro 9 enabling it makes every NixOS generation boot-loop. Do not select "Microsoft & 3rd Party CA" in UEFI; that provisions Microsoft's default keys and rejects lanzaboote UKIs.

2. Apply the config:

```sh
switch-nixos
```

3. Create keys only if `/var/lib/sbctl/keys` is missing, then enroll them:

```sh
sudo sbctl create-keys
sudo sbctl enroll-keys --ignore-immutable --microsoft
sudo reboot
```

4. Verify after reboot:

```sh
sudo bootctl status   # Secure Boot: enabled (user)
sudo sbctl status     # Secure Boot: Enabled, Setup Mode: Disabled
sudo sbctl verify
```

`--microsoft` is required for option ROMs and firmware components; it also means Microsoft-signed boot media remains trusted. Unsigned leftover entries (old Fedora files, systemd-boot fallback) are expected to fail verification until cleaned up. If a firmware update clears the keys, re-run `sudo sbctl enroll-keys --ignore-immutable --microsoft`; the keys remain in `/var/lib/sbctl`. The keys live on the encrypted root; if lost, create new keys and re-enroll.

## Firmware updates

`modules/client/services.nix` enables fwupd with `OnlyTrusted = false`. This is required because linux-surface repacks are unsigned; the firmware capsule itself is still verified by UEFI. Lanzaboote signs the fwupd EFI helper automatically.

1. Apply the config and verify the services:

```sh
switch-nixos
sudo systemctl status fwupd fwupd-efi --no-pager
```

2. Download the **Surface Pro 9 with Intel Processor Drivers and Firmware** MSI from the [Microsoft Download Center](https://www.microsoft.com/en-us/download/details.aspx?id=104680) into `~/Downloads`. Record the current version:

```sh
cat /sys/class/dmi/id/bios_version
cat /sys/class/dmi/id/bios_date
```

3. Repack the MSI:

```sh
mkdir -p ~/dev/surface-fw && cd ~/dev/surface-fw
git clone https://github.com/linux-surface/surface-uefi-firmware
cd surface-uefi-firmware
nix shell nixpkgs#msitools nixpkgs#gcab nixpkgs#dos2unix -c \
  ./repack.sh ~/Downloads/SurfacePro9_Win11_*.msi -o fwupdates
```

`repack.sh` currently misses `SurfaceUEFI` because newer INFs use `Firmware0_Install,UEFI\RES_{...}` instead of `Firmware_Install,UEFI`. Build the UEFI cab manually for the GUID present on this machine, `f914f92a-9061-4f1a-95a5-edccd5ce0e09`:

```sh
mkdir -p /tmp/surface-msi /tmp/surfaceuefi-cab
nix shell nixpkgs#msitools -c msiextract -C /tmp/surface-msi ~/Downloads/SurfacePro9_Win11_*.msi
cd /tmp/surfaceuefi-cab
cp /tmp/surface-msi/SurfaceUpdate/surfaceuefi/SurfaceUEFI_*_0.bin firmware.bin
cat > firmware.metainfo.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<component type="firmware">
  <id>com.surfacelinux.firmware.f914f92a-9061-4f1a-95a5-edccd5ce0e09</id>
  <provides>
    <firmware type="flashed">f914f92a-9061-4f1a-95a5-edccd5ce0e09</firmware>
  </provides>
  <name>Surface Firmware</name>
  <summary>Surface UEFI</summary>
  <categories>
    <category>X-System</category>
  </categories>
  <custom>
    <value key="LVFS::UpdateProtocol">org.uefi.capsule</value>
  </custom>
  <metadata_license>CC0-1.0</metadata_license>
  <project_license>proprietary</project_license>
  <developer_name>Microsoft</developer_name>
  <releases>
    <release version="402680463.0" timestamp="1792627200"/>
  </releases>
</component>
EOF
fwupdtool build-cabinet /tmp/surfaceuefi.cab firmware.bin firmware.metainfo.xml
```

The release version is the decimal value of `FirmwareVersion` from `SurfaceUEFI.inf` with `.0` appended: for `0x18006A8F`, that is `402680463.0`. Using the dotted filename version (`24.106.143`) is rejected as older than the ESRT minimum version. The second GUID in the INF (`dedf8f7f-...`) is not present on this Surface Pro 9.

4. Connect AC power and install the cab, then reboot immediately:

```sh
sudo fwupdmgr install --allow-older --allow-reinstall --no-reboot-check --force /tmp/surfaceuefi.cab
sudo reboot
```

Do not interrupt the firmware update screen. Verify afterwards:

```sh
cat /sys/class/dmi/id/bios_version
cat /sys/class/dmi/id/bios_date
fwupdmgr get-devices | grep -A12 "System Firmware"
sudo sbctl status
```

Only install cabs repacked from the official Microsoft MSI; `OnlyTrusted = false` applies globally to fwupd. Other component cabs are optional and should be installed one at a time.

## TPM2 and PIN

`modules/client/boot.nix` sets:

```nix
boot.initrd.luks.devices.cryptroot.crypttabExtraOpts = [ "tpm2-device=auto" ];
```

Use TPM2 with a PIN bound to PCR 7, and keep the LUKS passphrase keyslot. Do not use TPM-only automatic unlock: Microsoft keys are enrolled in db, Secure Core is disabled and USB boot is possible, so a Microsoft-signed OS or USB booted under the same Secure Boot policy could unseal a PIN-less token. A PIN forces TPM anti-hammering.

1. Enroll the TPM token while the passphrase still unlocks:

```sh
sudo systemd-cryptenroll \
  --tpm2-device=auto \
  --tpm2-pcrs=7 \
  --tpm2-with-pin=yes \
  /dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c
```

Enter the existing LUKS passphrase, then choose and confirm the TPM PIN.

2. Confirm the passphrase keyslot and TPM token both exist:

```sh
sudo cryptsetup luksDump /dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c
```

3. Apply the initrd config and reboot:

```sh
switch-nixos
sudo reboot
```

At boot, enter the TPM PIN. If it fails, systemd falls back to the LUKS passphrase prompt; confirm the passphrase still unlocks.

4. After a firmware update or Secure Boot key change, re-enroll the TPM token:

```sh
sudo systemd-cryptenroll --wipe-slot=tpm2 \
  --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes \
  /dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c
```

## WireGuard (optional)

WireGuard is currently disabled: `./wireguard.nix` is commented out in `hosts/kazuha/default.nix`, and `networking.wg-quick.interfaces.wg-int.autostart = false`. To enable it:

1. Ensure `wg-kazuha-private-key` and `wg-kazuha-venti-psk` exist in `secrets/hosts/kazuha.yaml`.
2. Uncomment `./wireguard.nix` in `hosts/kazuha/default.nix`.
3. Apply the config with `switch-nixos`.
4. Start it with `sudo systemctl start wg-quick-wg-int`, or set `autostart = true` and rebuild.

## Cleanup and UEFI

Set the Surface UEFI admin password in the Security page after firmware updates and keep it recoverable.

Remove Fedora leftovers. Microsoft keys remain in db, so the old Microsoft-signed Fedora shim is still trusted and can boot under the same Secure Boot policy:

```sh
sudo efibootmgr -v
sudo efibootmgr -b 0004 -B   # confirm the Fedora entry ID first
sudo rm -rf /boot/EFI/fedora /boot/EFI/grub.cfg
sudo wipefs -a /dev/nvme0n1p3   # Fedora btrfs; destructive
```

Confirm `nvme0n1p2` (1G ext4) is unused before wiping it. Old `/boot/loader/entries/*.conf` Type #1 entries are unsigned leftovers; the default UKI is signed. Do not delete `/boot/EFI/nixos` files blindly, because the thin UKIs reference the current kernel and initrd there.

## Verification

```sh
findmnt /boot
sudo cat /boot/loader/loader.conf
sudo bootctl status
sudo sbctl status
sudo sbctl verify
sudo cryptsetup luksDump /dev/disk/by-partuuid/43a681ba-703e-4d1c-96fe-9cffbdfebc7c
fwupdmgr get-devices | grep -A12 "System Firmware"
```
