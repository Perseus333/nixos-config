# To Do
# NixOS Desktop Quests

## To Do
- [ ] Make aether join the NixOS family once venti and xiao are fixed
- [ ] Fix new window maximize borders
- [ ] Add fleet-wide VM simulation
- [ ] Replace sudo for lad
- [ ] Allocate storage from Fedora to NixOS 
- [ ] Fix /boot/loader/random-seed visible to world
- [ ] Make physical volume buttons work

## Done
- [x] Audit security of derived age key implementation by 3rd party
- [x] Other points in ~/Documents/client-attack-vectors.md
- [x] USB rubber duck guard - not worth
- [x] Firmware update
- [x] Firmware admin panel password
- [x] Consider adding TPM after lanzaboote
- [x] Add secure boot via lanzaboote
- [x] Evaluate tmp as tmpfs & nix build dir
- [x] Auto clean /tmp 
- [x] Evaluate impermanence - not worth
- [x] Enable LUKS
- [x] Migrate to btrfs
- [x] Port Obsidian folder
- [x] Install main applications
- [x] Set GTK (and QT?) themes to dark
- [x] Fix ZSH weird writing stuff
- [x] Full hyprland shortcut parity
- [x] Add proper git credentials for perseus
- [x] Make the mousepad tap work
- [x] Join with ivy nixos-config
- [x] Make mouse smaller
- [x] Add dwindle window splitting
- [x] Port Brave browser
- [x] Fix Nvim not finding C compiler
- [x] Install NerdFonts for the terminal
- [x] Auto-delete old generations & save specific ones
- [x] Fix NixOS rebuild warnings
- [x] Customize vim to everforest theme
- [x] Add a wallpaper
- [x] Make brightness buttons work
- [x] Make keyboard volume buttons work
- [x] Reverse scrollwheel direction
- [x] Fix the large package dependencies
- [x] Switch to my own keyboard layout
- [x] Reset the terminal cursor 
- [x] Add custom nixos-rebuild script 
- [x] Make the browser spawn in workspace 2
- [x] Make the first workspace be workspace 1
- [x] Make the power button just sleep (not shutdown)

## Server TODO
## To Do for V1.0

V1.0 will be the first polished (and probably public) version of this repo. 

- [ ] Bring back online
- [ ] Remove old venti host key from .sops.yaml
- [ ] Add docs for specific setups of services, particularly:
  - [ ] Forgejo
  - [ ] Backrest
  - [ ] Immich
  - [ ] Syncthing
  - [ ] SFTPGo
- [ ] Fix ytdl-sub
- [ ] Remove NixOS generation gist script
- [ ] Make services create their own dirs in their configs
- [ ] Add helpful comments in the config
- [ ] Add TPM?? (I don't dare reboot)


## Extra To Do

A list of things to do in the server
They may or may not be done
In no particular order:

- [ ] Add a README
- [ ] Make cliets connect directly to Pandora if in the same network
- [ ] Set Enodia in a separate VLAN
- [ ] Transfer FreshRSS from Aether
- [ ] Set up a podcast library
- [ ] Host my website
- [ ] Expose public services via Enodia
- [ ] Set up a toggleable ProtonVPN relay from Pandora
- [ ] Add tests before every build
- [ ] Set up Windows and Linux VMs
- [ ] Isolate services in VLANs
- [ ] Harden physical security (Disk encryption, TPM, Secureboot)
- [ ] Set up a mail server
- [ ] Set up Uptime kuma somewhere else 
- [ ] Buy a colored light and set up Home Assistant just for that
- [ ] Set up Crowdsec to protec 
- [ ] Add a monitoring service + dashboard to see most imporant telemetry 
- [ ] Make it a private Matrix server
- [ ] Host feediverse accounts/servers like Tranquil PDS
- [ ] Set up a mail server to receive (and hopefully send) mail
- [ ] And then harden it some more
- [ ] Set up OIDC with Authelia for supported services
- [ ] Comment config where useful

## Done

- [x] Port the Enodia config into NixOS (2026-04-01)
- [x] Set up ~~Booklore~~ Kavita (2026-03-24?)
- [x] Add home-manager again and set up vim (2026-03-22)
- [x] Fix annoying build issue (2026-03-22)
- [x] Transfer Navidrome from Aether (2026-03-19)
- [x] Set up Authelia/Kanidm/whatever to work properly in front of other services (2026-03-16)
- [x] Create a To Do (2026-03-15)


