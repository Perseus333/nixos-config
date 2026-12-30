from datetime import timedelta

start_all()

nodes = {
    "client": client,
    "xiao": xiao,
    "venti": venti,
}

for node in nodes.values():
    node.wait_for_unit("multi-user.target", timeout=timedelta(seconds=120))

for node, unit in [
    (client, "wireguard-wg-int.service"),
    (xiao, "wireguard-wg0.service"),
    (venti, "wireguard-wg0.service"),
    (venti, "unbound.service"),
    (venti, "caddy.service"),
    (venti, "fleet-backend.service"),
    (xiao, "sshd.service"),
    (venti, "sshd.service"),
]:
    node.wait_for_unit(unit, timeout=timedelta(seconds=120))

client_pub = client.succeed("wg pubkey < /run/wg-test/wg-int.key").strip()
xiao_pub = xiao.succeed("wg pubkey < /run/wg-test/wg0.key").strip()
venti_pub = venti.succeed("wg pubkey < /run/wg-test/wg0.key").strip()

xiao.succeed(f"wg set wg0 peer '{venti_pub}' allowed-ips 10.8.0.1/32")
xiao.succeed(f"wg set wg0 peer '{client_pub}' allowed-ips 10.8.0.2/32")
venti.succeed(
    f"wg set wg0 peer '{xiao_pub}' allowed-ips 10.8.0.0/24 "
    "endpoint 203.0.113.10:1558 persistent-keepalive 25"
)
client.succeed(
    f"wg set wg-int peer '{xiao_pub}' allowed-ips 10.8.0.0/24 "
    "endpoint 203.0.113.10:1558 persistent-keepalive 25"
)
client.succeed("ip route replace 10.8.0.0/24 dev wg-int")

client.succeed(
    "mkdir -p /root/.ssh && chmod 700 /root/.ssh && "
    "rm -f /root/.ssh/id_ed25519 /root/.ssh/id_ed25519.pub && "
    "ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/id_ed25519"
)
client_ssh_pub = client.succeed("cat /root/.ssh/id_ed25519.pub").strip()
for node in (xiao, venti):
    node.succeed(
        "install -d -o non -g users -m 700 /home/non/.ssh && "
        f"printf '%s\\n' '{client_ssh_pub}' > /home/non/.ssh/authorized_keys && "
        "chown non:users /home/non/.ssh/authorized_keys && "
        "chmod 600 /home/non/.ssh/authorized_keys"
    )

handshake_check = (
    "wg show %s latest-handshakes | "
    "awk '$2 > 0 { found = 1 } END { exit !found }'"
)
client.wait_until_succeeds(
    handshake_check % "wg-int", timeout=timedelta(seconds=30)
)
venti.wait_until_succeeds(
    handshake_check % "wg0", timeout=timedelta(seconds=30)
)

failures = []


def check(name, fn):
    try:
        fn()
    except Exception as error:
        failures.append(f"{name}: {error}")


check(
    "dns via wireguard",
    lambda: client.wait_until_succeeds(
        "dig +short @10.8.0.1 home.perseuslynx.dev A | grep -qx '10.8.0.1'",
        timeout=timedelta(seconds=30),
    ),
)

check(
    "wireguard client path",
    lambda: client.wait_until_succeeds(
        "curl -k -fsS --max-time 10 "
        "--resolve home.perseuslynx.dev:443:10.8.0.1 "
        "https://home.perseuslynx.dev/ | grep -q fleet-net-ok",
        timeout=timedelta(seconds=60),
    ),
)

check(
    "public relay path",
    lambda: client.wait_until_succeeds(
        "curl -k -fsS --max-time 10 "
        "--resolve home.perseuslynx.dev:8443:203.0.113.10 "
        "https://home.perseuslynx.dev:8443/ | grep -q fleet-net-ok",
        timeout=timedelta(seconds=60),
    ),
)

SSH_OPTS = (
    "-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
    "-o BatchMode=yes -o ConnectTimeout=5 -o LogLevel=ERROR "
    "-i /root/.ssh/id_ed25519 -p 4684"
)

check(
    "ssh client to xiao via wireguard",
    lambda: client.wait_until_succeeds(
        f"ssh {SSH_OPTS} non@10.8.0.5 'echo ssh-ok' | grep -qx ssh-ok",
        timeout=timedelta(seconds=30),
    ),
)

check(
    "ssh client to venti via wireguard",
    lambda: client.wait_until_succeeds(
        f"ssh {SSH_OPTS} non@10.8.0.1 'echo ssh-ok' | grep -qx ssh-ok",
        timeout=timedelta(seconds=30),
    ),
)

check(
    "lan client dns to venti",
    lambda: client.wait_until_succeeds(
        "dig +short @192.168.50.10 home.perseuslynx.dev A | grep -qx '10.8.0.1'",
        timeout=timedelta(seconds=30),
    ),
)

check(
    "lan client ssh to venti is refused",
    lambda: client.fail(
        f"timeout 5 ssh {SSH_OPTS} non@192.168.50.10 'echo ssh-ok'"
    ),
)

check(
    "venti wan is not exposed",
    lambda: client.fail("nc -z -w 3 203.0.113.30 443"),
)

check(
    "venti wan ssh is refused",
    lambda: client.fail("nc -z -w 3 203.0.113.30 4684"),
)

check(
    "xiao only forwards configured public port",
    lambda: client.fail("nc -z -w 3 203.0.113.10 443"),
)

check(
    "xiao public ssh is refused",
    lambda: client.fail("nc -z -w 3 203.0.113.10 4684"),
)

check(
    "xiao public dns is refused",
    lambda: client.fail("nc -z -w 3 203.0.113.10 53"),
)

check(
    "venti unlisted wg port is refused",
    lambda: client.fail("nc -z -w 3 10.8.0.1 9999"),
)

check(
    "xiao listens on wireguard port",
    lambda: xiao.wait_until_succeeds(
        "ss -H -lun | grep -q ':1558 '", timeout=timedelta(seconds=30)
    ),
)

check(
    "venti does not listen on wireguard port",
    lambda: venti.fail("ss -H -lun | grep -q ':1558 '"),
)

check(
    "xiao firewall opens wireguard port",
    lambda: xiao.succeed("nft list ruleset | grep -q 1558"),
)

check(
    "venti firewall closes wireguard port",
    lambda: venti.fail("nft list ruleset | grep -q 1558"),
)


def diagnostics():
    commands = [
        "wg show all || true",
        "ip route || true",
        "nft list ruleset || true",
        "systemctl status --no-pager -l wireguard-wg-int.service wireguard-wg0.service unbound.service caddy.service fleet-backend.service || true",
        "journalctl -b --no-pager -n 100 || true",
    ]
    output = []
    for name, node in nodes.items():
        output.append(f"--- {name} ---")
        for command in commands:
            output.append(f"$ {command}")
            output.append(node.succeed(command).strip())
    return "\n".join(output)


if failures:
    raise Exception(
        "Fleet networking checks failed:\n"
        + "\n".join(failures)
        + "\n"
        + diagnostics()
    )
