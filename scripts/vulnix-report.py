import glob
import json
import os
import re
import subprocess
import sys
import textwrap
import time
import urllib.request

FLAKE = "github:Perseus333/nixos-config"
LIMIT = 1900
IGNORED_PACKAGES = {"glance", "snappy"}
STORE_PATH = re.compile(r"/nix/store/[a-z0-9]{32}-[^/\s\"']+")
EXEC_KEYS = (
    "ExecStart=",
    "ExecStartPre=",
    "ExecStartPost=",
    "ExecReload=",
    "ExecStop=",
    "ExecStopPost=",
)


def nix_eval(attr, apply=None, raw=True):
    cmd = ["nix", "eval"]
    cmd.append("--raw" if raw else "--json")
    cmd.append(f"{FLAKE}#{attr}")
    if apply:
        cmd.extend(["--apply", apply])
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def runtime_path_info():
    target = os.path.realpath("/run/current-system/etc")
    match = re.match(r"(/nix/store/[^/]+)(?:/|$)", target)
    if not match:
        raise RuntimeError(f"cannot resolve running system etc: {target}")
    data = json.loads(
        subprocess.run(
            ["nix", "path-info", "-r", "--json", match.group(1)],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
    )
    if isinstance(data, dict):
        items = data.items()
    else:
        items = ((info.get("path"), info) for info in data)
    return {
        path: info["deriver"]
        for path, info in items
        if path
        and info.get("deriver")
        and info["deriver"].endswith(".drv")
    }


def service_derivers(infos):
    roots = set()

    def add_store_paths(text):
        roots.update(STORE_PATH.findall(text))

    for unit in glob.glob("/etc/systemd/system/*.service"):
        try:
            with open(unit, encoding="utf-8", errors="ignore") as handle:
                lines = handle.read().splitlines()
        except OSError:
            continue
        for line in lines:
            if line.startswith(EXEC_KEYS):
                value = line.split("=", 1)[1]
                add_store_paths(value)
                for token in value.split():
                    path = token.lstrip("-@+!:")
                    if path.startswith("/nix/store/") and os.path.isfile(path):
                        try:
                            with open(path, "rb") as script:
                                if script.read(2) != b"#!":
                                    continue
                            with open(
                                path, encoding="utf-8", errors="ignore"
                            ) as script:
                                add_store_paths(script.read())
                        except OSError:
                            continue
            elif line.startswith("Environment=") and "PATH=" in line:
                add_store_paths(line.split("=", 1)[1])
    return {infos[root] for root in roots if root in infos}


def scan(host, allowed):
    drv = nix_eval(f"nixosConfigurations.{host}.config.system.build.toplevel.drvPath")
    closure = set(
        subprocess.run(
            ["nix-store", "-qR", drv],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.splitlines()
    )
    derivations = sorted(allowed & closure)
    if not derivations:
        return []
    proc = subprocess.run(
        ["vulnix", "--json", "--no-requisites", *derivations],
        capture_output=True,
        text=True,
    )
    if proc.returncode not in (0, 2) or not proc.stdout.strip():
        raise RuntimeError(
            f"vulnix failed for {host} with exit {proc.returncode}: {proc.stderr.strip()}"
        )
    packages = json.loads(proc.stdout)
    findings = []
    for package in packages:
        if package.get("derivation") not in allowed:
            continue
        scores = package.get("cvssv3_basescore", {})
        descriptions = package.get("description", {})
        cves = {}
        for cve in package.get("affected_by", []):
            score = scores.get(cve) or 0
            if score >= 7.0:
                cves[cve] = (score, descriptions.get(cve, ""))
        if cves:
            findings.append((package, cves))
    return findings


def severity(score):
    return "CRITICAL" if score >= 9 else "HIGH"


def format_blocks(packages):
    ordered = sorted(
        packages.items(),
        key=lambda item: (
            -max(score for score, _ in item[1]["cves"].values()),
            item[0].lower(),
        ),
    )
    blocks = []
    for name, data in ordered:
        versions = ", ".join(sorted(data["versions"]))
        max_score = max(score for score, _ in data["cves"].values())
        lines = [
            f"**{name}** {versions} — {severity(max_score)} {max_score}".replace("  ", " ")
        ]
        for cve, (score, description) in sorted(
            data["cves"].items(), key=lambda item: (-item[1][0], item[0])
        ):
            text = f"- {cve} ({severity(score)} {score}): {description}".strip()
            lines.extend(textwrap.wrap(text, width=180, subsequent_indent="  "))
        blocks.append("\n".join(lines))
    return blocks


def chunks(blocks):
    if not blocks:
        return
    current = []
    size = 0
    for line in "\n\n".join(blocks).split("\n"):
        if current and size + 1 + len(line) > LIMIT:
            yield "\n".join(current)
            current = []
            size = 0
        while len(line) > LIMIT:
            if current:
                yield "\n".join(current)
                current = []
                size = 0
            yield line[:LIMIT]
            line = line[LIMIT:]
        current.append(line)
        size = len(line) if len(current) == 1 else size + 1 + len(line)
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


def load_seen():
    path = os.path.join(
        os.environ.get("STATE_DIRECTORY", "/var/lib/vulnix"), "seen.json"
    )
    try:
        with open(path, encoding="utf-8") as state:
            return set(json.load(state)), path
    except FileNotFoundError:
        return set(), path


def save_seen(path, seen):
    tmp = f"{path}.tmp"
    with open(tmp, "w", encoding="utf-8") as state:
        json.dump(sorted(seen), state)
    os.replace(tmp, path)


def main():
    with open(
        os.path.join(os.environ["CREDENTIALS_DIRECTORY"], "discord-webhook"),
        encoding="utf-8",
    ) as secret:
        webhook = secret.read().strip()

    allowed = service_derivers(runtime_path_info())
    print(f"{len(allowed)} service package derivers", file=sys.stderr)
    seen, state_path = load_seen()
    hosts = json.loads(
        nix_eval("nixosConfigurations", apply="builtins.attrNames", raw=False)
    )
    packages = {}
    for host in hosts:
        findings = scan(host, allowed)
        found = sorted(
            {package.get("pname") or package["name"] for package, _ in findings}
        )
        print(
            f"{host}: {len(findings)} service packages: {', '.join(found)}",
            file=sys.stderr,
        )
        for package, cves in findings:
            name = package.get("pname") or package["name"]
            if name in IGNORED_PACKAGES:
                continue
            entry = packages.setdefault(name, {"versions": set(), "cves": {}})
            if package.get("version"):
                entry["versions"].add(package["version"])
            for cve, (score, description) in cves.items():
                old_score, old_description = entry["cves"].get(cve, (0, ""))
                entry["cves"][cve] = (
                    max(old_score, score),
                    old_description or description,
                )

    current = {
        f"{name}\t{cve}"
        for name, data in packages.items()
        for cve in data["cves"]
    }
    new_packages = {
        name: {
            "versions": data["versions"],
            "cves": {
                cve: values
                for cve, values in data["cves"].items()
                if f"{name}\t{cve}" not in seen
            },
        }
        for name, data in packages.items()
        if any(f"{name}\t{cve}" not in seen for cve in data["cves"])
    }

    print(
        f"{len(packages)} unique packages, {len(seen)} seen, "
        f"{len(new_packages)} new: {', '.join(sorted(new_packages))}",
        file=sys.stderr,
    )

    first = True
    for block in chunks(format_blocks(new_packages)):
        if not first:
            time.sleep(1)
        send(webhook, block)
        first = False
    save_seen(state_path, current)


if __name__ == "__main__":
    main()
