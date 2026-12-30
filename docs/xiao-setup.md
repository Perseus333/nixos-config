# Xiao Setup Imperative Steps

This is a guide to set up the Xiao machine, assuming that you start from the IONOS VPS panel and that you have an account and everything. It assumes a VPS with 10 GB storage and 1 GB RAM. The NixOS config declares a 1 GB `/swapfile` and enables zram swap.

Note: Steps that begin with C are to be run locally, and those with S in the server (Xiao). Root and password SSH are only used for bootstrap; the final config disables root login and only allows `non` with key-based SSH over WireGuard on port 4684.

1. C: Reinstall the image of the server (Ubuntu latest version works fine).

2. C: SSH into Xiao as root with the IONOS password for bootstrap. Then copy your SSH id because you will not be able to SSH back in after the install with a password:

```sh
ssh-copy-id root@XIAO_IP
```

3. S: Run [nixos-infect](https://github.com/elitak/nixos-infect):
```sh
curl https://raw.githubusercontent.com/elitak/nixos-infect/master/nixos-infect | NO_REBOOT=1 bash 2>&1
```

4. S: If encountering issues with out of space, unmount `/tmp`, and then run nixos-infect again:
```sh
umount -l /tmp
```

5. S: Reboot and SSH in again. You should be inside NixOS this time.

6. S: Remove the `/old-root` file that nixos-infect left behind. It just contains the files of the previous OS.

```sh
rm -r /old-root
```

7. S: Create the directory where the key will be stored.
```sh
mkdir -p /var/lib/sops-nix
```

8. C: Copy the age key and the nixos config to the machine.

```sh
rsync -aAxv DIR/key.txt root@XIAO_IP:/var/lib/sops-nix/
rsync -aAvx DIR/nixos/   root@XIAO_IP:/etc/nixos/
```

9. S: Apply the config on Xiao.
```sh
nixos-rebuild switch --flake /etc/nixos#xiao
```

10. C: After the switch, SSH is only available as `non` over WireGuard on port 4684. Ensure UDP port 1558 is open in the IONOS firewall, then connect from a WireGuard client:
```sh
ssh -p 4684 non@10.8.0.5
```

11. (TO FIX) S: If you encounter issues with the boot partition, format it manually, and then run `nixos-rebuild` again.
```sh
umount -l /boot || true
mkfs.vfat -F 32 /dev/vda15
mount /dev/vda15 /boot
```
