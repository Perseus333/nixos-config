#!/usr/bin/env python3
import argparse
import getpass
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

CHARSET = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"
P = 2**255 - 19
A24 = 121665
STATE_VERSION = 2
TOKENS = ("3755", "4022")
KDF = {
    "type": "scrypt",
    "n": 1048576,
    "r": 8,
    "p": 1,
}
MAXMEM = 2 * 1024 * 1024 * 1024 - 2
MIN_PASSPHRASE_LEN = 8
SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_STATE = SCRIPT_DIR.parent / "age-keys.json"


def bech32_polymod(values):
    generator = [0x3B6A57B2, 0x26508E6D, 0x1EA119FA, 0x3D4233DD, 0x2A1462B3]
    chk = 1
    for value in values:
        top = chk >> 25
        chk = ((chk & 0x1FFFFFF) << 5) ^ value
        for i in range(5):
            if (top >> i) & 1:
                chk ^= generator[i]
    return chk


def bech32_hrp_expand(hrp):
    return [ord(x) >> 5 for x in hrp] + [0] + [ord(x) & 31 for x in hrp]


def bech32_checksum(hrp, data):
    values = bech32_hrp_expand(hrp) + data
    polymod = bech32_polymod(values + [0, 0, 0, 0, 0, 0]) ^ 1
    return [(polymod >> 5 * (5 - i)) & 31 for i in range(6)]


def convertbits(data, frombits, tobits, pad=True):
    acc = 0
    bits = 0
    ret = []
    maxv = (1 << tobits) - 1
    for value in data:
        acc = (acc << frombits) | value
        bits += frombits
        while bits >= tobits:
            bits -= tobits
            ret.append((acc >> bits) & maxv)
    if pad and bits:
        ret.append((acc << (tobits - bits)) & maxv)
    return ret


def bech32_encode(hrp, data):
    checksum = bech32_checksum(hrp, data)
    return hrp + "1" + "".join(CHARSET[d] for d in data + checksum)


def age_secret_key(raw):
    return bech32_encode("age-secret-key-", convertbits(raw, 8, 5)).upper()


def x25519_public(raw):
    k = bytearray(raw)
    k[0] &= 248
    k[31] &= 127
    k[31] |= 64
    scalar = int.from_bytes(k, "little")
    x1 = 9
    x2, z2 = 1, 0
    x3, z3 = x1, 1
    swap = 0
    for t in range(254, -1, -1):
        kt = (scalar >> t) & 1
        swap ^= kt
        if swap:
            x2, x3 = x3, x2
            z2, z3 = z3, z2
        swap = kt
        a = (x2 + z2) % P
        aa = (a * a) % P
        b = (x2 - z2) % P
        bb = (b * b) % P
        e = (aa - bb) % P
        c = (x3 + z3) % P
        d = (x3 - z3) % P
        da = (d * a) % P
        cb = (c * b) % P
        x3 = pow(da + cb, 2, P)
        z3 = (x1 * pow(da - cb, 2, P)) % P
        x2 = (aa * bb) % P
        z2 = (e * (aa + A24 * e)) % P
    if swap:
        x2, x3 = x3, x2
        z2, z3 = z3, z2
    out = (x2 * pow(z2, P - 2, P)) % P
    return out.to_bytes(32, "little")


def age_recipient(raw):
    return bech32_encode("age", convertbits(x25519_public(raw), 8, 5))


def name_challenge(challenge, name, salt):
    return hashlib.sha256(
        b"ivy-age-challenge-v2:" + challenge + b":" + name.encode() + b":" + salt
    ).digest()


def derive_key(master, salt, name, password, kdf):
    key_salt = hashlib.sha256(
        b"ivy-age-salt-v2:" + name.encode() + b":" + salt + b":" + master
    ).digest()
    return hashlib.scrypt(
        password.encode(),
        salt=key_salt,
        n=kdf["n"],
        r=kdf["r"],
        p=kdf["p"],
        maxmem=MAXMEM,
        dklen=32,
    )


def run_ykman(device, *args, capture=True):
    cmd = ["ykman"]
    if device:
        cmd += ["--device", device]
    cmd += list(args)
    return subprocess.run(
        cmd,
        check=True,
        text=True,
        capture_output=capture,
    )


def load_state(path):
    if not path.exists():
        raise SystemExit(f"state file not found: {path}; refusing to create new parameters")
    state = json.loads(path.read_text())
    if state.get("version") != STATE_VERSION:
        raise SystemExit(
            f"unsupported state version {state.get('version')!r} in {path}; "
            f"expected {STATE_VERSION}"
        )
    return state


def save_state(path, state):
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(state, indent=2) + "\n")
    os.chmod(tmp, 0o644)
    os.replace(tmp, path)


def read_master(device, challenge):
    print("Touch the YubiKey when prompted.", file=sys.stderr)
    result = run_ykman(device, "otp", "calculate", "2", challenge.hex())
    value = result.stdout.strip().lower()
    if len(value) != 40 or any(c not in "0123456789abcdef" for c in value):
        raise SystemExit(f"unexpected ykman output: {value!r}")
    return bytes.fromhex(value)


def cmd_configure(args):
    info = run_ykman(args.device, "otp", "info")
    lines = [line.strip() for line in info.stdout.splitlines()]
    if "Slot 2: empty" not in lines:
        raise SystemExit("slot 2 is not empty; refusing to overwrite it")
    run_ykman(
        args.device,
        "otp",
        "chalresp",
        "--touch",
        "--generate",
        "--force",
        "2",
        capture=True,
    )
    print("Slot 2 configured as touch-required challenge-response.", file=sys.stderr)


def read_passphrase(confirm):
    password = getpass.getpass("Passphrase: ")
    if len(password) <= MIN_PASSPHRASE_LEN:
        raise SystemExit(f"passphrase must be longer than {MIN_PASSPHRASE_LEN} characters")
    if confirm and password != getpass.getpass("Confirm passphrase: "):
        raise SystemExit("passphrases do not match")
    return password


def cmd_derive(args):
    state = load_state(args.state)
    entry = state["keys"].get(args.name)
    expected = entry["recipients"].get(args.token) if entry else None
    registering = expected is None
    if registering:
        if not args.new:
            raise SystemExit(
                f"{args.name}/{args.token} is not registered; pass --new to register it"
            )
        if entry is None:
            entry = {
                "salt": os.urandom(32).hex(),
                "kdf": dict(KDF),
                "recipients": {},
            }
            state["keys"][args.name] = entry

    password = read_passphrase(registering)
    challenge = name_challenge(
        bytes.fromhex(state["challenge"]),
        args.name,
        bytes.fromhex(entry["salt"]),
    )
    master = read_master(args.device, challenge)
    raw = derive_key(
        master,
        bytes.fromhex(entry["salt"]),
        args.name,
        password,
        entry["kdf"],
    )
    recipient = age_recipient(raw)

    if expected is not None and recipient != expected:
        raise SystemExit(
            f"derived recipient {recipient} does not match registered {expected}; "
            "wrong password, YubiKey, or token label"
        )
    if registering:
        entry["recipients"][args.token] = recipient
        save_state(args.state, state)

    content = (
        f"# created: {args.name}\n"
        f"# public key: {recipient}\n"
        f"{age_secret_key(raw)}\n"
    )
    if args.out:
        out = Path(args.out)
        fd = os.open(out, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        try:
            os.write(fd, content.encode())
        finally:
            os.close(fd)
        os.chmod(out, 0o600)
    else:
        sys.stdout.write(content)
    print(recipient, file=sys.stderr)


def main():
    os.umask(0o077)
    parser = argparse.ArgumentParser()
    parser.add_argument("--state", type=Path, default=DEFAULT_STATE)
    sub = parser.add_subparsers(dest="command", required=True)

    configure = sub.add_parser("configure")
    configure.add_argument("--device")
    configure.set_defaults(func=cmd_configure)

    derive = sub.add_parser("derive")
    derive.add_argument("--token", required=True, choices=TOKENS)
    derive.add_argument("--name", required=True)
    derive.add_argument("--new", action="store_true")
    derive.add_argument("--device")
    derive.add_argument("--out")
    derive.set_defaults(func=cmd_derive)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
