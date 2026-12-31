{ ... }:

{
  ivy.hardening.services = {
    # By default all contain default settings
    aint                    = [ "stateless" "usesNspawn" ];
    # backrest              = # custom pkg, individual hardening
    caddy                   = [ "stateless" "lowPortBinding" "needsInternet" "usesNspawn" ];
    forgejo                 = [ "needsInternet" ];
    glance                  = [ "stateless" "usesNspawn" "needsInternet" ];
    immich-machine-learning = [ "usesJIT" "needsProc" "needsInternet" ];
    immich-redis            = [ "stateless" ];
    immich-server           = [ "usesJIT" "needsInternet" ];
    immich-system           = [ "usesJIT" ];
    jellyfin                = [ "usesJIT" "needsInternet" ];
    kavita                  = [ "usesJIT" "unManagedUsers" ];
    navidrome               = [ ];
    radicale                = [ ];
    redis-searx             = [ "stateless" "usesNspawn" ];
    searx-init              = [ "unManagedUsers" "needsInternet" ];
    sftpgo                  = [ "unManagedUsers" "needsLAN" ];
    syncthing               = [ "preserveGUID" "needsInternet" ];
    syncthing-init          = [ "stateless" ];
    # unbound               = [ "lowPortBinding" ];
    vaultwarden             = [ ];
    vikunja                 = [ "stateless" "usesNspawn" ];
    vulnix                  = [ "stateless" "needsInternet" "usesNspawn" ];
    # wireguard             = [ "netAdmin" ];
  };
}
