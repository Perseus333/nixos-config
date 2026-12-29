# Derived age keys

This repo derives age keys from a YubiKey, a passphrase, and public parameters stored in `age-keys.json` (version 2). The private key only exists as a normal software age key when needed; it can be derived again from the same YubiKey and passphrase.

## How it works

Each YubiKey has OTP slot 2 configured as a touch-required HMAC-SHA1 challenge-response credential. The slot secret never leaves the YubiKey. `age-keys.json` stores:

- one public 32-byte `challenge`;
- for each key name, a random 32-byte `salt`, scrypt parameters, and the expected recipient for each YubiKey token (`3755`, `4022`).

For a key name (for example `kazuha`, `venti`, `xiao`, or `global`), with `||` meaning byte concatenation and literal ASCII colons:

1. Derive a per-name challenge:

   ```text
   name_challenge = SHA-256("ivy-age-challenge-v2:" || challenge || ":" || name || ":" || salt)
   ```

   Send `name_challenge` (hex) to the YubiKey slot 2. After a touch, the YubiKey returns a 20-byte HMAC response `master`.

2. Derive a per-key salt:

   ```text
   key_salt = SHA-256("ivy-age-salt-v2:" || name || ":" || salt || ":" || master)
   ```

3. Stretch the passphrase with scrypt against `key_salt`:

   ```text
   raw = scrypt(passphrase, salt=key_salt, n, r, p, dklen=32)
   ```

   The script uses `n = 1048576` (2^20), `r = 8`, `p = 1`, and `maxmem = 2147483646` (just under 2 GiB; about 1 GiB of memory). The scrypt parameters are stored in `age-keys.json` and must stay fixed to reproduce the key.

4. `raw` is the age secret key (`AGE-SECRET-KEY-1...`). Its public recipient (`age1...`) is the X25519 public key of `raw`.

HMAC-SHA1 is used here only as a YubiKey PRF; the passphrase stretching is done by scrypt. The public challenge, salts, KDF parameters, and expected recipients are safe to store in the repo. The passphrase is never stored.

Two YubiKeys have different slot secrets, so the same name derived from `3755` and `4022` produces two different age keys. Add both public recipients to `.sops.yaml` if either key should be able to decrypt the same files. Because each YubiKey is independent, a lost YubiKey can only be replaced by another key that was already added as a recipient.

## Security properties

- Deriving a key requires the YubiKey response for that name (a touch in the script) and the passphrase. Each name uses a different challenge, so one captured `master` response only derives that one name.
- The YubiKey alone is not enough without the passphrase; the passphrase alone is not enough without the YubiKey response.
- The script requires passphrases longer than 8 characters. Use a generated passphrase of six or more random words.
- The derived runtime key is a regular software age key. On kazuha it lives root-only at `/var/lib/sops-nix/key.txt` (`0400 root:root`, directory `0700 root:root`).
- The `global` keys are emergency keys. They are recipients of all secrets but are not installed on any machine.
- Key files under `~/Documents/keychain` are root-only backups; they can be deleted once the keys can be re-derived and verified.
- Losing both the YubiKey and the passphrase makes the derived key unrecoverable.
- Changing the passphrase, scrypt parameters, salt, or challenge changes the derived key. That requires deriving new recipients, re-encrypting the SOPS files, and rotating secret values; it is not an in-place password change.
- `configure` refuses to overwrite a non-empty slot 2 and discards `ykman` output so the slot secret is not printed. If an older version of the script was used, treat that slot secret as exposed and reprogram slot 2.

## Usage

The state path defaults to `age-keys.json` in the repo root, resolved from the script location, so commands can be run from anywhere.

### Configure or reprogram a YubiKey

Only one YubiKey should be plugged in, or pass `--device <serial>`.

Check that slot 2 is free first:

```sh
ykman info
ykman otp info
```

If slot 2 is already configured, the script refuses to overwrite it. To rotate an exposed slot secret, delete slot 2 first (this requires a touch), then configure it as touch-required challenge-response:

```sh
nix shell nixpkgs#yubikey-manager -c ykman otp delete --force 2
nix shell nixpkgs#yubikey-manager -c \
  python3 scripts/derive-age-key.py configure
```

Repeat on the backup YubiKey (`4022`). Deleting slot 2 destroys the old slot secret, so any old keys derived from it can no longer be re-derived from that YubiKey.

### Derive a key

`--new` is required the first time a name/token pair is registered. Without `--new`, the script refuses unknown names and tokens. Tokens are restricted to `3755` and `4022`.

```sh
keyfile="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/kazuha-age-key.txt"
nix shell nixpkgs#yubikey-manager -c \
  python3 scripts/derive-age-key.py derive \
  --new --token 3755 --name kazuha --out "$keyfile"
```

The script prompts for the passphrase (twice the first time for a token/name), waits for a YubiKey touch, writes the key file with mode `0600`, prints the public `age1...` recipient to stderr, and saves the public salt and expected recipient in `age-keys.json`.

Derive the other names the same way by changing `--name`:

```sh
--name venti
--name xiao
--name global
```

For the backup YubiKey use `--token 4022`. Use `--device <serial>` if multiple YubiKeys are connected.

Do not write the key to `/tmp`. Use `$XDG_RUNTIME_DIR` and delete it after installing.

### Recover or verify a key

Run the same `derive` command without `--new` with the same token, name, and passphrase. The script checks the derived recipient against the expected recipient stored in `age-keys.json` and aborts on a mismatch, which catches a wrong passphrase, wrong YubiKey, or wrong token label.

To install the kazuha runtime key:

```sh
sudo install -o root -g root -m 400 "$keyfile" /var/lib/sops-nix/key.txt
rm -f "$keyfile"
```

Do not install the `global` key on a machine. Do not overwrite `/var/lib/sops-nix/key.txt` until the SOPS files have been re-encrypted to the new recipient.

### Use with SOPS

1. Add the new public recipient(s) to the matching rules in `.sops.yaml`.
2. Re-wrap existing files with `sops updatekeys -y <file>` using an old key that can decrypt them.
3. Verify the new keys can decrypt, then remove the old recipients from `.sops.yaml`.
4. Re-wrap with `sops updatekeys -y <file>` and rotate data keys with `sops rotate -i <file>` using a new key.
5. Verify the new key works and the old key is refused.
6. Rotate the actual secret values if the old key may have been exposed.

The current layout keeps kazuha keys limited to `secrets/hosts/kazuha.yaml`; other secrets use the global keys plus the relevant host keys. Venti adds the derived venti keys; xiao uses the derived xiao keys; global recipients are in every rule.

### Migrating to version 2

Version 2 changes the derivation so each name gets its own YubiKey challenge, raises scrypt to `n = 1048576` with `maxmem` just under 2 GiB, and requires `--new` for registration. Every derived recipient changes.

1. Keep the old global key file (for example from `~/Documents/keychain`) and the current `/var/lib/sops-nix/key.txt`. They are needed to decrypt existing SOPS files until migration finishes. Verify the old global key decrypts a secret before deleting any YubiKey slot secret.
2. Reprogram slot 2 on each YubiKey one at a time, using the delete and configure commands above. Old v1 keys are no longer derivable from the hardware after this; the old key files remain the fallback.
3. Derive every new key for both tokens (`3755`, `4022`) and all names (`kazuha`, `venti`, `xiao`, `global`) with `--new`. Store the `global` key files offline, not on a host.
4. Add all new recipients to `.sops.yaml`, keeping the old recipients for now.
5. With an old global key that can decrypt all files, re-wrap each secret:

   ```sh
   SOPS_AGE_KEY_FILE=<old-global-key> find secrets/ -type f \
     \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.env' \) \
     -exec sops updatekeys -y {} \;
   ```

6. Verify each new key decrypts the files it should (`SOPS_AGE_KEY_FILE=<new-key> sops -d <file> >/dev/null`).
7. Remove all old recipients from `.sops.yaml`, including `venti_host`, leaving only the new recipients.
8. With a new global key, re-wrap and rotate each secret:

   ```sh
   SOPS_AGE_KEY_FILE=<new-global-key> find secrets/ -type f \
     \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.env' \) \
     -exec sh -c 'sops updatekeys -y "$1" && sops rotate -i "$1"' _ {} \;
   ```

9. Verify the new keys decrypt and the old key is refused.
10. Derive the new kazuha key to `$XDG_RUNTIME_DIR`, install it at `/var/lib/sops-nix/key.txt` with mode `0400 root:root`, and delete the temporary file. Do the same for venti (`/persist/var/lib/sops-nix/key.txt`) and xiao (`/var/lib/sops-nix/key.txt`) with their new keys.
11. Rotate the actual secret values if the old keys may have leaked. Old ciphertext in git history stays readable with old keys.
12. Delete old key backups only after the new keys are verified.

The helper script `scripts/migrate-sops-v2.py` automates steps 4-10, installing only the kazuha and xiao runtime keys. It expects the new keys in `~/Documents/keychain-v2` named `<name>-<token>.txt` (for example `kazuha-3755.txt`), uses `global-3755.txt` as the new global key, and uses `kazuha-3755.txt`/`xiao-3755.txt` for the runtime keys by default:

```sh
python3 scripts/migrate-sops-v2.py \
  --old-global ~/Documents/keychain/<old-global-key>.txt
```

Use `--new-global`, `--kazuha-key`, `--xiao-key`, or `--xiao-host` to override the defaults. The script backs up `.sops.yaml` to `/tmp` before editing.

### Key files

- `scripts/derive-age-key.py`: derivation and YubiKey setup script.
- `age-keys.json`: public challenge, salts, scrypt parameters, expected recipients.
- `~/Documents/keychain/*.txt`: root-only key files (`0600`), not required for runtime.
- `/var/lib/sops-nix/key.txt`: kazuha runtime key (`0400 root:root`).
