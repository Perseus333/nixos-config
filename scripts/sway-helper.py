import asyncio
import os
import socket
import subprocess
import sys
import time


def socket_path():
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    if runtime:
        return os.path.join(runtime, "sway-helper.sock")
    return os.path.join("/tmp", f"sway-helper-{os.getuid()}.sock")


def walk(con):
    yield con
    for child in con.nodes:
        yield from walk(child)
    for child in con.floating_nodes:
        yield from walk(child)


def is_leaf(con):
    return (
        con.type in ("con", "floating_con")
        and not con.nodes
        and not con.floating_nodes
    )


def leaves(con):
    return [node for node in walk(con) if is_leaf(node)]


def focused_workspace(tree):
    for con in walk(tree):
        if con.type == "workspace" and any(n.focused for n in walk(con)):
            return con
    return None


def focused_path(con, path):
    if con.type in ("con", "floating_con") and con.focused:
        return path + [con]
    for child in con.nodes:
        found = focused_path(child, path + [con])
        if found:
            return found
    for child in con.floating_nodes:
        found = focused_path(child, path + [con])
        if found:
            return found
    return None


def find_workspace_for(tree, con_id):
    def search(con, workspace):
        if con.type == "workspace":
            workspace = con
        if con.id == con_id:
            return workspace
        for child in list(con.nodes) + list(con.floating_nodes):
            found = search(child, workspace)
            if found is not None:
                return found
        return None

    return search(tree, None)


def output_rect(tree, workspace_id):
    for con in walk(tree):
        if con.type == "output":
            if any(child.id == workspace_id for child in con.nodes):
                return con.rect
    return None


def move_command(tree, direction):
    path = focused_path(tree, [])
    if not path or len(path) < 2:
        return None
    leaf = path[-1]
    orientation = "splith" if direction in ("left", "right") else "splitv"
    step = -1 if direction in ("left", "up") else 1

    match = None
    for index in range(1, len(path)):
        parent = path[index - 1]
        if (
            parent.type in ("con", "workspace")
            and parent.layout == orientation
            and len(parent.nodes) > 1
        ):
            match = index
    if match is not None:
        unit = path[match]
        parent = path[match - 1]
        siblings = parent.nodes
        index = next(
            (i for i, sibling in enumerate(siblings) if sibling.id == unit.id),
            None,
        )
        if index is None:
            return None
        target = siblings[(index + step) % len(siblings)]
        return (
            f"[con_id={unit.id}] swap container with con_id {target.id}"
        )

    opposite = "splitv" if orientation == "splith" else "splith"
    ancestor = None
    for index in range(0, len(path) - 1):
        node = path[index]
        if (
            node.type in ("con", "workspace")
            and node.layout == opposite
            and len(node.nodes) > 1
        ):
            ancestor = index
    immediate = path[-2]
    tiled = any(child.id == leaf.id for child in immediate.nodes)
    if ancestor is None or not tiled:
        return None
    focus = "; ".join(["focus parent"] * (len(path) - 1 - ancestor))
    return f"{focus}; layout {orientation}; [con_id={leaf.id}] focus"


def cycle_command(tree, direction):
    workspace = focused_workspace(tree)
    if workspace is None:
        return None
    views = leaves(workspace)
    if not views:
        return None
    focused = next((view.id for view in views if view.focused), None)
    if focused is None:
        return None
    ids = [view.id for view in views]
    index = ids.index(focused)
    offset = 1 if direction == "next" else -1
    return f"[con_id={ids[(index + offset) % len(ids)]}] focus"


def saved_geometry(con, workspace, hidebar):
    return {
        "floating": con.floating in ("auto_on", "user_on")
        or con.type == "floating_con",
        "x": con.rect.x - workspace.rect.x,
        "y": con.rect.y - workspace.rect.y,
        "w": con.rect.width,
        "h": con.rect.height,
        "hidebar": hidebar,
    }


def maximize_toggle(tree, saved, hidebar):
    workspace = focused_workspace(tree)
    if workspace is None:
        return []
    views = leaves(workspace)
    focused = next((view.id for view in views if view.focused), None)

    if any(view.id in saved for view in views):
        commands = []
        restored_hidebar = False
        for view in views:
            state = saved.pop(view.id, None)
            if state is None:
                continue
            restored_hidebar = restored_hidebar or state["hidebar"]
            if view.fullscreen_mode:
                commands.append(f"[con_id={view.id}] fullscreen disable")
            if state["floating"]:
                commands.append(
                    f"[con_id={view.id}] resize set "
                    f"{state['w']} px {state['h']} px"
                )
                commands.append(
                    f"[con_id={view.id}] move position "
                    f"{state['x']} px {state['y']} px"
                )
            else:
                commands.append(f"[con_id={view.id}] floating disable")
        if focused is not None:
            commands.append(f"[con_id={focused}] focus")
        if restored_hidebar:
            commands.append("bar mode dock")
        return commands

    rect = workspace.rect
    if hidebar:
        found = output_rect(tree, workspace.id)
        if found is not None:
            rect = found
    commands = []
    for view in views:
        saved[view.id] = saved_geometry(view, workspace, hidebar)
        if view.fullscreen_mode:
            commands.append(f"[con_id={view.id}] fullscreen disable")
        commands.append(f"[con_id={view.id}] floating enable")
        commands.append(
            f"[con_id={view.id}] resize set {rect.width} px {rect.height} px"
        )
        commands.append(f"[con_id={view.id}] move position 0 px 0 px")
    if focused is not None:
        commands.append(f"[con_id={focused}] focus")
    if hidebar:
        commands.append("bar mode hide")
    return commands


def maximize_new_window(tree, saved, con_id):
    workspace = find_workspace_for(tree, con_id)
    if workspace is None:
        return []
    views = leaves(workspace)
    if not any(view.id in saved for view in views):
        return []
    view = next((item for item in views if item.id == con_id), None)
    if view is None or con_id in saved:
        return []
    hidebar = any(
        saved[item.id]["hidebar"] for item in views if item.id in saved
    )
    rect = workspace.rect
    if hidebar:
        found = output_rect(tree, workspace.id)
        if found is not None:
            rect = found
    saved[con_id] = saved_geometry(view, workspace, hidebar)
    commands = []
    if view.fullscreen_mode:
        commands.append(f"[con_id={view.id}] fullscreen disable")
    commands.append(f"[con_id={view.id}] floating enable")
    commands.append(
        f"[con_id={view.id}] resize set {rect.width} px {rect.height} px"
    )
    commands.append(f"[con_id={view.id}] move position 0 px 0 px")
    return commands


async def daemon():
    from i3ipc import Event
    from i3ipc.aio import Connection

    path = socket_path()
    if os.path.exists(path):
        probe = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            probe.settimeout(0.2)
            probe.connect(path)
            return
        except OSError:
            os.unlink(path)
        finally:
            probe.close()

    conn = await Connection().connect()
    lock = asyncio.Lock()
    state = {"saved": {}, "bar_hidden": False}

    async def dispatch(line):
        parts = line.split()
        if not parts:
            return "error: empty command"
        cmd = parts[0]
        if cmd == "move":
            if len(parts) != 2 or parts[1] not in (
                "left",
                "right",
                "up",
                "down",
            ):
                return "error: usage: move left|right|up|down"
            tree = await conn.get_tree()
            command = move_command(tree, parts[1])
            if command:
                await conn.command(command)
            return "ok"
        if cmd == "cycle":
            if len(parts) != 2 or parts[1] not in ("next", "prev"):
                return "error: usage: cycle next|prev"
            tree = await conn.get_tree()
            command = cycle_command(tree, parts[1])
            if command:
                await conn.command(command)
            return "ok"
        if cmd == "maximize":
            hidebar = len(parts) > 1 and parts[1] == "hidebar"
            tree = await conn.get_tree()
            commands = maximize_toggle(tree, state["saved"], hidebar)
            if commands:
                await conn.command("; ".join(commands))
            if "bar mode hide" in commands:
                state["bar_hidden"] = True
            if "bar mode dock" in commands:
                state["bar_hidden"] = False
            return "ok"
        return f"error: unknown command {cmd}"

    async def on_window(conn_, event):
        async with lock:
            if event.container is None:
                return
            con_id = event.container.id
            if event.change == "new":
                tree = await conn.get_tree()
                commands = maximize_new_window(tree, state["saved"], con_id)
                if commands:
                    await conn.command("; ".join(commands))
            elif event.change == "close":
                closed = state["saved"].pop(con_id, None)
                if closed and closed["hidebar"] and state["bar_hidden"]:
                    if not any(
                        item["hidebar"] for item in state["saved"].values()
                    ):
                        await conn.command("bar mode dock")
                        state["bar_hidden"] = False

    async def handle_client(reader, writer):
        try:
            line = (await reader.readline()).decode().strip()
            async with lock:
                response = await dispatch(line)
        except Exception as error:
            response = f"error: {error}"
        writer.write((response + "\n").encode())
        await writer.drain()
        writer.close()

    conn.on(Event.WINDOW, on_window)
    server = await asyncio.start_unix_server(handle_client, path=path)
    try:
        await conn.main()
    finally:
        server.close()
        await server.wait_closed()
        try:
            os.unlink(path)
        except OSError:
            pass


def try_send(message):
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.settimeout(2)
        sock.connect(socket_path())
        sock.sendall((message + "\n").encode())
        return sock.recv(4096).decode().strip()


def send_command(message):
    try:
        response = try_send(message)
    except OSError:
        subprocess.Popen(
            [sys.executable, os.path.abspath(__file__), "daemon"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        deadline = time.time() + 2
        response = None
        while time.time() < deadline:
            try:
                response = try_send(message)
                break
            except OSError:
                time.sleep(0.02)
        if response is None:
            print("sway-helper: daemon not running", file=sys.stderr)
            return 1
    if response != "ok":
        print(f"sway-helper: {response}", file=sys.stderr)
        return 1
    return 0


def main():
    if len(sys.argv) < 2:
        print(
            "usage: sway-helper daemon|maximize [hidebar]|"
            "move left|right|up|down|cycle next|prev",
            file=sys.stderr,
        )
        return 2
    cmd = sys.argv[1]
    if cmd == "daemon":
        try:
            asyncio.run(daemon())
        except KeyboardInterrupt:
            pass
        except Exception as error:
            print(f"sway-helper: {error}", file=sys.stderr)
            return 1
        return 0
    if cmd == "maximize":
        if len(sys.argv) > 2 and sys.argv[2] != "hidebar":
            print("usage: sway-helper maximize [hidebar]", file=sys.stderr)
            return 2
        message = "maximize" + (" hidebar" if len(sys.argv) > 2 else "")
    elif cmd == "move":
        if len(sys.argv) != 3 or sys.argv[2] not in (
            "left",
            "right",
            "up",
            "down",
        ):
            print(
                "usage: sway-helper move left|right|up|down",
                file=sys.stderr,
            )
            return 2
        message = f"move {sys.argv[2]}"
    elif cmd == "cycle":
        if len(sys.argv) != 3 or sys.argv[2] not in ("next", "prev"):
            print("usage: sway-helper cycle next|prev", file=sys.stderr)
            return 2
        message = f"cycle {sys.argv[2]}"
    else:
        print(f"sway-helper: unknown command {cmd}", file=sys.stderr)
        return 2
    return send_command(message)


if __name__ == "__main__":
    sys.exit(main())
