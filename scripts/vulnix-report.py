import json
import os
import subprocess
import sys
import time
import urllib.request

FLAKE = "github:Perseus333/nixos-config"
LIMIT = 1900


def nix_eval(attr, apply=None, raw=True):
    cmd = ["nix", "eval"]
    cmd.append("--raw" if raw else "--json")
    cmd.append(f"{FLAKE}#{attr}")
    if apply:
        cmd.extend(["--apply", apply])
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def scan(host):
    drv = nix_eval(f"nixosConfigurations.{host}.config.system.build.toplevel.drvPath")
    proc = subprocess.run(
        ["vulnix", "--json", drv],
        capture_output=True,
        text=True,
    )
    if proc.returncode not in (0, 2) or not proc.stdout.strip():
        raise RuntimeError(
            f"vulnix failed for {host} with exit {proc.returncode}: {proc.stderr.strip()}"
        )
    packages = json.loads(proc.stdout)
    lines = []
    for package in packages:
        scores = package.get("cvssv3_basescore", {})
        cves = [
            cve
            for cve in package.get("affected_by", [])
            if (scores.get(cve) or 0) >= 7.0
        ]
        if not cves:
            continue
        cves.sort(key=lambda cve: (-scores[cve], cve))
        details = ", ".join(
            f"{cve} ({'CRITICAL' if scores[cve] >= 9 else 'HIGH'} {scores[cve]})"
            for cve in cves
        )
        lines.append(f"{package['name']}: {details}")
    return lines


def chunks(text):
    lines = text.splitlines()
    current = []
    size = 0
    for line in lines:
        if len(line) > LIMIT:
            line = line[: LIMIT - 1] + "…"
        if current and size + 1 + len(line) > LIMIT:
            yield "\n".join(current)
            current = []
            size = 0
        current.append(line)
        size += len(line) + (1 if len(current) > 1 else 0)
    if current:
        yield "\n".join(current)


def send(webhook, content):
    payload = {
        "content": content,
        "allowed_mentions": {"parse": []},
    }
    request = urllib.request.Request(
        webhook,
        data=json.dumps(payload).encode(),
        headers={
            "Content-Type": "application/json",
            "User-Agent": "IvyVulnix/1.0",
        },
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        response.read()


def main():
    with open(
        os.path.join(os.environ["CREDENTIALS_DIRECTORY"], "discord-webhook"),
        encoding="utf-8",
    ) as secret:
        webhook = secret.read().strip()

    hosts = json.loads(
        nix_eval("nixosConfigurations", apply="builtins.attrNames", raw=False)
    )
    messages = []
    for host in hosts:
        lines = scan(host)
        print(f"{host}: {len(lines)} vulnerable packages", file=sys.stderr)
        if lines:
            header = f"**{host}** — {len(lines)} vulnerable packages"
            messages.append(header + "\n" + "\n".join(lines))

    first = True
    for message in messages:
        for chunk in chunks(message):
            if not first:
                time.sleep(1)
            send(webhook, chunk)
            first = False


if __name__ == "__main__":
    main()
