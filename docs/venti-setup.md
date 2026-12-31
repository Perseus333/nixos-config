# Venti Imperative Steps

This guide covers recovery and initial setup of Venti. The hardware is assumed to be the same (Beelink EQR5), as well as the disks. If that is not the case, figure out first how to modify the config to make it compatible with the new machine/disks.

Before starting, you need two things:

1. The age key registered in `.sops.yaml`. It is stored in the `venti-self` Restic repository at `var/lib/sops-nix/key.txt` and lives on Venti at `/persist/var/lib/sops-nix/key.txt`. Its public key must be listed in `.sops.yaml`; otherwise it needs to be re-derived, which is outside the scope of this guide.

2. The backup disk: a separate ext4 disk labeled `backup`, normally mounted at `/mnt/backup`. It contains the `venti-self`, `media-venti`, and `hot-storage` Restic repositories. If the disk is missing, recover it from the off-site HDD first.

Never switch from a `~/nixos` checkout restored from the backup. It may be old or dirty. Always copy or clone the current repo and switch from that.

## Preparing the System

If the machine cannot boot, boot a NixOS minimal USB image:

1. Flash a USB stick with > 8 GB of storage with a NixOS minimal image and connect it to the server (powered off). Ventoy and similar tools probably will not work; write the image directly.

2. On the Beelink EQR5, spam F7 during boot, select the USB stick as the highest boot option, save, and reboot.

3. After booting, get network access. If you do not have an Ethernet cable, connect to WiFi (replace `wlp5s0` with the interface shown by `ip link`):

```sh
wpa_passphrase "SSID" "PASSWORD" | sudo tee /etc/wpa_supplicant.conf
sudo wpa_supplicant -B -i wlp5s0 -c /etc/wpa_supplicant.conf
sudo dhcpcd
```

4. Enable SSH and find the IP address:

```sh
sudo passwd nixos
sudo systemctl enable --now sshd
ip addr
```

If the host key changed, remove the old entry:

```sh
ssh-keygen -f ~/.ssh/known_hosts -R "SSH_ADDRESS"
```

5. From here you can work over SSH in the live environment. Identify the disks:

```sh
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS
```

The main disk is the NVMe containing the `cryptsystem` LUKS container and the `rpool` ZFS pool. The ESP is mounted at `/boot`. The backup disk is the separate ext4 disk labeled `backup`; it is not managed by `disko` (`disk.backup` in `hosts/venti/disko.nix` is commented out).

Choose one path:

- [Recovering the main partition](#recovering-the-main-partition) if the LUKS passphrase still works.
- [Fresh install and restore from backup](#fresh-install-and-restore-from-backup) if you are wiping the main disk.

## Recovering the main partition

This path preserves the existing main disk. If the LUKS passphrase does not work, skip to the fresh install section.

1. Identify the main partition from `lsblk`. It is usually `nvme0n1p2`:

```sh
sudo cryptsetup luksOpen /dev/MAIN_PARTITION cryptsystem
```

2. Import and mount the ZFS pool:

```sh
sudo zpool import -R /mnt rpool
sudo zfs mount -a
```

3. Mount the ESP and check the result:

```sh
sudo mkdir -p /mnt/boot
sudo mount -o fmask=0077,dmask=0077 /dev/disk/by-id/nvme-CT1000P3PSSD8_25154F4155D1-part1 /mnt/boot
findmnt -R /mnt
zfs list
```

You can now modify the system and apply the config.

## Recovering the backup partition

The backups are split into Restic repositories encrypted with their own passwords. You need the passwords for the repositories you restore.

1. Mount the backup disk and confirm the repositories:

```sh
sudo mkdir -p /mnt-bak
sudo mount /dev/disk/by-label/backup /mnt-bak
sudo ls -la /mnt-bak
```

You should see:

```text
hot-storage
media-venti
venti-self
```

| Repository | Use |
|---|---|
| `hot-storage` | Lightweight files from the workstation (`/srv/files`) |
| `media-venti` | `/srv/media` backup |
| `venti-self` | Persistent state, configs, databases, `/home`, `/var/lib`, etc. |

2. Get `restic` into a root shell (run the remaining commands from that root shell, without `sudo`):

```sh
sudo nix shell nixpkgs#restic -c bash
```

3. Verify the repositories **before** wiping anything. This prompts for each repository password:

```sh
for repo in venti-self media-venti hot-storage; do
  echo "=== $repo ==="
  restic -r /mnt-bak/$repo snapshots --latest 2
  restic -r /mnt-bak/$repo stats
  restic -r /mnt-bak/$repo check --read-data-subset=1%
done
```

4. Confirm the backupped age key exists (do not print its contents):

```sh
restic -r /mnt-bak/venti-self ls latest /var/lib/sops-nix
```

Stop if any repository fails to open/check or is missing recent snapshots.

## Fresh install and restore from backup

This path destroys the main disk and restores data from the backup disk. The backup disk is not touched.

### 1. Put the current flake on the live system

Copy the current repo from your workstation to the live system, or clone it if the remote is reachable. Do not use a `nixos` checkout restored from backup. For example, from kazuha:

```sh
tar -C ~/nixos --exclude=.git -cf - . |
  ssh nixos@<LIVE_IP> 'mkdir -p /tmp/nixos && tar -C /tmp/nixos -xf -'
```

Then on the live system:

```sh
cd /tmp/nixos
```

### 2. Format and mount the main disk

`hosts/venti/disko.nix` targets only the main NVMe by its ID. `disko` will prompt twice for the **new** LUKS passphrase.

```sh
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- \
  --mode destroy,format,mount --flake .#venti
```

The backup disk must stay mounted at `/mnt-bak`.

### 3. Verify the new mounts

```sh
findmnt -R /mnt
```

`/mnt/home`, `/mnt/srv`, `/mnt/persist`, `/mnt/nix`, and `/mnt/boot` must be mounted separately. Do not restore data if `/mnt/home`, `/mnt/srv`, or `/mnt/persist` is not its own mount.

### 4. Restore the data

Each restore uses `--verify`, which checks the restored file contents against the snapshot.

From the root shell where `restic` is available:

```sh
restic -r /mnt-bak/venti-self restore latest --target /mnt \
  --include /home --include /srv/bak --include /root --verify

restic -r /mnt-bak/venti-self restore latest --target /mnt/persist \
  --include /var/lib --include /var/log \
  --include /etc/ssh \
  --include /etc/initrd \
  --include /etc/NetworkManager/system-connections \
  --include /etc/machine-id --verify

restic -r /mnt-bak/media-venti restore latest --target /mnt --verify
restic -r /mnt-bak/hot-storage restore latest --target /mnt --verify
```

Restore mapping:

| Backup path | New system path |
|---|---|
| `/srv/media` | `/mnt/srv/media` |
| `/srv/files` | `/mnt/srv/files` |
| `/home` | `/mnt/home` |
| `/srv/bak` | `/mnt/srv/bak` |
| `/root` | `/mnt/root` (ephemeral; move anything important before reboot) |
| `/var/lib` | `/mnt/persist/var/lib` |
| `/var/log` | `/mnt/persist/var/log` |
| `/etc/ssh`, `/etc/initrd`, `/etc/NetworkManager/system-connections`, `/etc/machine-id` | `/mnt/persist/etc/...` |

If the backup predates `/etc/initrd` being persisted, that include restores nothing; the initrd key is generated in a later step.

### 5. Restore and check the age key

`/mnt/persist/var/lib/sops-nix/key.txt` must exist, be non-empty, and match a venti recipient in `.sops.yaml`:

```sh
stat -c '%a %U:%G %s %n' /mnt/persist/var/lib/sops-nix/key.txt
```

Expected: `400 root:root`, non-zero size. Fix permissions if needed:

```sh
chown root:root /mnt/persist/var/lib/sops-nix/key.txt
chmod 400 /mnt/persist/var/lib/sops-nix/key.txt
chmod 700 /mnt/persist/var/lib/sops-nix
```

To check the public recipient without printing the private key:

```sh
nix shell nixpkgs#age -c age-keygen -y /mnt/persist/var/lib/sops-nix/key.txt
```

It must match one of the venti recipients in `.sops.yaml`.

### 6. Verify the restored data

```sh
ls -la /mnt/persist/var/lib/sops-nix /mnt/persist/etc/ssh \
  /mnt/persist/etc/NetworkManager/system-connections
ls -la /mnt/srv/media /mnt/srv/files /mnt/home
du -sh /mnt/srv/media /mnt/srv/files /mnt/home /mnt/srv/bak /mnt/persist/var/lib
```

`/mnt/root` is on the ephemeral root dataset and is wiped on boot. Move anything important from `/mnt/root` to `/mnt/persist`, `/mnt/srv/files`, or `/mnt/home` now.

### 7. Generate missing SSH keys

Restoring `/etc/ssh` and `/etc/initrd` normally provides the host keys. Generate the initrd key (and host key if missing):

```sh
srcdir=/mnt/persist
mkdir -p $srcdir/etc/initrd/ssh $srcdir/etc/ssh

[ -f $srcdir/etc/initrd/ssh/initrd_ed25519_key ] || \
  ssh-keygen -t ed25519 -f $srcdir/etc/initrd/ssh/initrd_ed25519_key -N ""

[ -f $srcdir/etc/ssh/ssh_host_ed25519_key ] || \
  ssh-keygen -t ed25519 -f $srcdir/etc/ssh/ssh_host_ed25519_key -N ""
```

### 8. Install NixOS

```sh
sudo nixos-install --flake .#venti --no-root-passwd
```

The activation step must finish without `setupSecrets`/`setupSecretsForUsers` failures. Missing `/etc/ssh/ssh_host_*` warnings during the chroot are harmless because `/etc/ssh` comes from `/persist/etc/ssh` on boot; `setupSecrets` failures are not harmless.

### 9. Clean up and reboot

```sh
sync
swapoff -a || true
umount /mnt-bak || true
umount -R /mnt
zpool export rpool
poweroff
```

Remove the live USB before booting.

## TPM2 auto-unlock

Venti uses TPM2-only auto-unlock for the main LUKS disk. No PIN is enrolled and no PIN should ever be requested. The passphrase keyslot and initrd SSH unlock remain as recovery paths.

1. Confirm a TPM 2.0 device is available (enable AMD fTPM in BIOS if it is missing):

```sh
sudo systemd-cryptenroll --tpm2-device=list
```

2. Enroll the TPM keyslot while the LUKS passphrase still works:

```sh
sudo systemd-cryptenroll \
  --tpm2-device=auto \
  --tpm2-pcrs=7 \
  --tpm2-with-pin=no \
  /dev/disk/by-partlabel/disk-system-luks-system
```

3. Confirm both the passphrase keyslot and the TPM token exist:

```sh
sudo cryptsetup luksDump /dev/disk/by-partlabel/disk-system-luks-system
```

4. Apply the config with `switch-nixos` and reboot. If TPM unseal succeeds, the disk unlocks without SSH or a passphrase.

PCR 7 reflects the Secure Boot/firmware policy. If a firmware update, BIOS setting change, TPM clear, or other policy change makes unseal fail, the boot falls back to the LUKS passphrase prompt (still no PIN). After unlocking, re-enroll the TPM token:

```sh
sudo systemd-cryptenroll \
  --wipe-slot=tpm2 \
  --tpm2-device=auto \
  --tpm2-pcrs=7 \
  --tpm2-with-pin=no \
  /dev/disk/by-partlabel/disk-system-luks-system
```

Do not remove the passphrase keyslot or the initrd SSH access.

## Post-boot verification

Unlock with the new LUKS passphrase (or use initrd SSH on port 2222 over wired Ethernet), then check:

```sh
findmnt /mnt/backup
ls -la /srv/media /srv/files /home /persist/var/lib/sops-nix
du -sh /srv/media /srv/files /home /persist/var/lib
systemctl --failed
dig +short @::1 home.perseuslynx.dev
```

After boot, replace any restored `~/nixos` checkout with a fresh copy/clone before running `switch-nixos`; the restored repo may be stale.

If the ACME certificate expired while Venti was down, run:

```sh
sudo systemctl start acme-order-renew-perseuslynx.dev.service
sudo journalctl -u acme-order-renew-perseuslynx.dev.service -f
```

and verify with `curl -sSI https://home.perseuslynx.dev | head`.
