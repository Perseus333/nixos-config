# Managing Secrets

You should never include secrets in plain text in the repository, EVER. This configuration uses sops-nix to allow for encrypting secrets inside the config.

The secrets are encrypted with age keys derived from YubiKeys, a passphrase, and the public parameters in `age-keys.json`. See `docs/derived-age-keys.md` for the derivation scheme, key handling, and migration procedure.

Do not use SSH keys for SOPS. The old SSH-host-key-derived scheme is retired.

## Managing keys

The private and public age keys are derived and stored with `scripts/derive-age-key.py`. Keep the derived key files backed up offline in `~/Documents/keychain` (root-only, mode `0600`). The runtime key is essential for unlocking a host; losing it may prevent regaining access, so take care when changing or deleting it.

On kazuha the runtime key is `/var/lib/sops-nix/key.txt` (`0400 root:root`, directory `0700 root:root`). Venti uses `/persist/var/lib/sops-nix/key.txt`; xiao uses `/var/lib/sops-nix/key.txt`. Keep a universal `global` emergency key outside the hosts.

It is highly recommended to keep the `global` key backed up offline, split with Shamir's secret sharing if possible, and never installed on a host. Prefer deriving keys from hardware keys to prevent theft.

## Creating new secrets

When creating new secrets place them according to the established structure, and apply the least privilege principle, meaning that if a host doesn't need access to a secret, then it shouldn't get it.

```
secrets/
├── hosts
├── users
├── services
└── shared
```

Secrets which are host-specific, particularly their private keys, should be placed in the appropriate `secrets/hosts/HOST.yaml`. That file should only be accessible with the age keys for that host plus the global keys.

If a user has specific secrets, such as their password hash, then it should be placed in `secrets/users/USER.yaml`. In this case, provided that the user is distributed across several machines, list all age keys necessary.

Any secrets pertaining to a single service should be inside services in `secrets/services/SERVICE.yaml`. Some services may require `.env` files, just remember to specify that with the `format` option. Access should be managed for the entire `secrets/services/` directory under the age keys of hosts with the `server` role.

If a secret needs to be shared across multiple hosts, or users, then that file should be placed under `secrets/shared` and the necessary age keys should be specified.

Add the recipients to the matching `creation_rules` in `.sops.yaml`.

## Updating keys

To re-wrap existing files with the recipients currently in `.sops.yaml`:

```sh
find secrets/ -type f \( -name "*.yaml" -o -name "*.yml" -o -name "*.json" -o -name "*.env" \) -exec sops updatekeys -y {} \;
```

If a key is not accessible with the default key, specify it explicitly:

```sh
SOPS_AGE_KEY_FILE=<path-to-age-key.txt> sops updatekeys -y SECRETS_FILE.yaml
```

If you're trying to replace a host key, run the command with the `global` key:

```sh
SOPS_AGE_KEY_FILE=<global-key.txt> find secrets/ -type f \( -name "*.yaml" -o -name "*.yml" -o -name "*.json" -o -name "*.env" \) -exec sops updatekeys -y {} \;
```

After changing recipients, verify the new key decrypts and the old key is refused. If an old key may have been exposed, also run `sops rotate -i` to replace the data keys, then rotate the actual secret values.

## Checking keys

To print the public recipient of a private age key:

```sh
age-keygen -y /PATH/PRIVATE/AGE/KEY.txt
```

The derive script also verifies a derived key against the recipient registered in `age-keys.json`:

```sh
keyfile="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/kazuha-age-key.txt"
nix shell nixpkgs#yubikey-manager -c \
  python3 scripts/derive-age-key.py derive --token 3755 --name kazuha --out "$keyfile"
rm -f "$keyfile"
```
