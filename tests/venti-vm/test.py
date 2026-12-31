import json
from datetime import timedelta

start_all()
machine.wait_for_unit("multi-user.target")


def diagnostics(unit):
    show = machine.succeed(
        f"systemctl show --no-pager -p LoadState -p ActiveState -p Result "
        f"-p ExecMainStatus -p ExecMainCode -p StatusText -p NRestarts {unit} || true"
    ).strip()
    status = machine.succeed(f"systemctl status --no-pager -l {unit} || true").strip()
    journal = machine.succeed(
        f"journalctl -u {unit} -b --no-pager -n 100 || true"
    ).strip()
    return f"\n--- {unit} status ---\n{show}\n--- {unit} systemctl status ---\n{status}\n--- {unit} journal ---\n{journal}"


services = [
    "aint.service",
    "backrest.service",
    "caddy.service",
    "forgejo.service",
    "glance.service",
    "immich-machine-learning.service",
    "immich-server.service",
    "jellyfin.service",
    "kavita.service",
    "navidrome.service",
    "postgresql.service",
    "radicale.service",
    "redis-immich.service",
    "redis-searx.service",
    "searx-init.service",
    "sftpgo.service",
    "syncthing.service",
    "syncthing-init.service",
    "unbound.service",
    "uwsgi.service",
    "vaultwarden.service",
    "vikunja.service",
]

failures = []
failed_units = set()

for unit in services:
    try:
        machine.wait_for_unit(unit, timeout=timedelta(seconds=120))
    except Exception as error:
        failures.append(f"{unit}: {error}")
        failed_units.add(unit)

try:
    machine.succeed("systemctl start backup-vaultwarden.service")
    backup = machine.succeed("cat /srv/bak/vaultwarden/vm-test-backup").strip()
    if backup != "test-backup":
        failures.append(f"backup-vaultwarden: unexpected backup content {backup!r}")
        failed_units.add("backup-vaultwarden.service")
except Exception as error:
    failures.append(f"backup-vaultwarden.service: {error}")
    failed_units.add("backup-vaultwarden.service")

try:
    machine.succeed("systemctl start vulnix.service")
except Exception as error:
    failures.append(f"vulnix.service: {error}")
    failed_units.add("vulnix.service")

load_state = machine.succeed(
    "systemctl show -p LoadState --value unbound-blocklist-update.service"
).strip()
if load_state != "loaded":
    failures.append(f"unbound-blocklist-update: LoadState={load_state!r}")
    failed_units.add("unbound-blocklist-update.service")

exec_start = machine.succeed(
    "systemctl show -p ExecStart --value unbound-blocklist-update.service"
).strip()
if not exec_start:
    failures.append("unbound-blocklist-update: missing ExecStart")
    failed_units.add("unbound-blocklist-update.service")

searx_settings = machine.succeed("cat /run/searx/settings.yml")
secret_lines = [
    line.split(":", 1)[1].strip().strip("'\"")
    for line in searx_settings.splitlines()
    if line.strip().startswith("secret_key:")
]
if secret_lines != ["test"]:
    failures.append(f"searx secret_key was not substituted: {secret_lines!r}")
    failed_units.add("searx-init.service")

kavita_settings = json.loads(
    machine.succeed("cat /var/lib/kavita/config/appsettings.json")
)
if kavita_settings.get("TokenKey") != "test":
    failures.append(
        f"kavita TokenKey was not replaced from credential: {kavita_settings.get('TokenKey')!r}"
    )
    failed_units.add("kavita.service")

for service, port in [("aint", 4137), ("kavita", 5000), ("navidrome", 4533), ("radicale", 5232), ("vikunja", 6593)]:
    try:
        machine.wait_until_succeeds(
            f"ss -H -tln | grep -q ':{port} '", timeout=timedelta(seconds=60)
        )
    except Exception as error:
        failures.append(f"{service} not listening on {port}: {error}")
        failed_units.add(f"{service}.service")
        continue
    listen_output = machine.succeed("ss -H -tln")
    addresses = [
        line.split()[3]
        for line in listen_output.splitlines()
        if len(line.split()) > 3 and line.split()[3].endswith(f":{port}")
    ]
    if addresses != [f"127.0.0.1:{port}"]:
        failures.append(f"{service} not loopback-only: {addresses!r}")
        failed_units.add(f"{service}.service")

try:
    machine.wait_until_succeeds(
        "ss -H -tln | grep -q ':8096 '", timeout=timedelta(seconds=60)
    )
except Exception as error:
    failures.append(f"jellyfin not listening on 8096: {error}")
    failed_units.add("jellyfin.service")

forgejo_config = machine.succeed("cat /var/lib/forgejo/custom/conf/app.ini")
if "DISABLE_SSH = true" not in forgejo_config:
    failures.append("forgejo SSH is not disabled")
    failed_units.add("forgejo.service")

nameservers = [
    line.split()[1]
    for line in machine.succeed("cat /etc/resolv.conf").splitlines()
    if line.startswith("nameserver ")
]
if "127.0.0.1" not in nameservers or "10.8.0.1" in nameservers:
    failures.append(f"venti nameservers are wrong: {nameservers!r}")

if failures:
    details = "\n".join(diagnostics(unit) for unit in sorted(failed_units))
    raise Exception(
        "Service runtime checks failed:\n"
        + "\n".join(failures)
        + "\n"
        + details
    )
