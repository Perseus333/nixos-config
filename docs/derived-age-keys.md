# Derived age keys

This repo derives age keys from a YubiKey, a passphrase, and public parameters stored in `age-keys.json`. The private key only exists as a normal software age key when needed; it can be derived again from the same YubiKey and passphrase.

## How it works

Each YubiKey has OTP slot 2 configured as a touch-required HMAC-SHA1 challenge-response credential. The slot secret never leaves the YubiKey. `age-keys.json` stores:

- one public 32-byte `challenge`;
- for each key name, a random 32-byte `salt`, scrypt parameters, and the expected recipient for each YubiKey token (`3755`, `4022`).

For a key name (for example `kazuha`, `venti`, `xiao`, or `global`):

1. Send `challenge` to the YubiKey slot 2. After a touch, the YubiKey returns a 20-byte HMAC response `master`.
2. Derive a per-key salt:

   ```text
   key_salt = SHA-256("ivy-age-salt-v1:" + name + ":" + salt + ":" + master)
   ```

3. Stretch the passphrase with scrypt against `key_salt`:

   ```text
   raw = scrypt(passphrase, salt=key_salt, n, r, p, dklen=32)
   ```

   The scrypt parameters are stored in `age-keys.json` and must stay fixed to reproduce the key.
4. `raw` is the age secret key (`AGE-SECRET-KEY-1...`). Its public recipient (`age1...`) is the X25519 public key of `raw`.

HMAC-SHA1 is used here only as a YubiKey PRF; the passphrase stretching is done by scrypt. The public challenge, salts, KDF parameters, and expected recipients are safe to store in the repo. The passphrase is never stored.

Two YubiKeys have different slot secrets, so the same name derived from `3755` and `4022` produces two different age keys. Add both public recipients to `.sops.yaml` if either key should be able to decrypt the same files. Because each YubiKey is independent, a lost YubiKey can only be replaced by another key that was already added as a recipient.

## Security properties

- Deriving a key requires possession of the YubiKey (touch) and the passphrase.
- The YubiKey alone is not enough without the passphrase; the passphrase alone is not enough without the YubiKey.
- The derived runtime key is a regular software age key. On kazuha it lives root-only at `/var/lib/sops-nix/key.txt` (`0400 root:root`, directory `0700 root:root`).
- The `global` keys are emergency keys. They are recipients of all secrets but are not installed on any machine.
- Key files under `~/Documents/keychain` are root-only backups; they can be deleted once the keys can be re-derived and verified.
- Losing both the YubiKey and the passphrase makes the derived key unrecoverable.
- Changing the passphrase, scrypt parameters, or salt changes the derived key. That requires deriving new recipients, re-encrypting the SOPS files, and rotating secret values; it is not an in-place password change.

## Usage

Run commands from the repo root: `cd ~/nixos`.

### Configure a YubiKey

Only one YubiKey should be plugged in, or pass `--device <serial>`.

Check that slot 2 is free first:

```sh
ykman info
ykman otp info
```

If slot 2 is already configured, do not overwrite it. Otherwise configure it as touch-required challenge-response:

```sh
nix shell nixpkgs#yubikey-manager -c \
  python3 scripts/derive-age-key.py configure
```

Repeat on the backup YubiKey (`4022`).

### Derive a key

```sh
nix shell nixpkgs#yubikey-manager -c \
  python3 scripts/derive-age-key.py derive \
  --token 3755 --name kazuha --out /tmp/kazuha-age-key.txt
```

The script prompts for the passphrase (twice the first time for a token/name), waits for a YubiKey touch, writes the key file with mode `0600`, prints the public `age1...` recipient to stderr, and saves the public salt and expected recipient in `age-keys.json`.

Derive the other names the same way by changing `--name`:

```sh
--name venti
--name xiao
--name global
```

For the backup YubiKey use `--token 4022`. Use `--device <serial>` if multiple YubiKeys are connected.

### Recover or verify a key

Run the same `derive` command with the same token, name, and passphrase. The script checks the derived recipient against the expected recipient stored in `age-keys.json` and aborts on a mismatch, which catches a wrong passphrase, wrong YubiKey, or wrong token label.

To install the kazuha runtime key:

```sh
sudo install -o root -g root -m 400 /tmp/kazuha-age-key.txt /var/lib/sops-nix/key.txt
```

Do not install the `global` key on a machine. Do not overwrite `/var/lib/sops-nix/key.txt` until the SOPS files have been re-encrypted to the new recipient.

### Use with SOPS

1. Add the new public recipient(s) to the matching rules in `.sops.yaml`.
2. Re-wrap existing files with `sops updatekeys -y <file>`.
3. Rotate the data keys with `sops rotate -i <file>`.
4. Verify with the new key, and verify the old key is refused.
5. Rotate the actual secret values if the old key may have been exposed.

The current layout keeps kazuha keys limited to `secrets/hosts/kazuha.yaml`; other secrets use the global keys plus the relevant host keys. Venti keeps its old host recipient and adds the derived venti keys; xiao uses the derived xiao keys; global recipients are in every rule.

### Key files

- `scripts/derive-age-key.py`: derivation and YubiKey setup script.
- `age-keys.json`: public challenge, salts, scrypt parameters, expected recipients.
- `~/Documents/keychain/*.txt`: root-only key files (`0600`), not required for runtime.
- `/var/lib/sops-nix/key.txt`: kazuha runtime key (`0400 root:root`).
