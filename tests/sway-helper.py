import importlib.util
from pathlib import Path
from types import SimpleNamespace

spec = importlib.util.spec_from_file_location(
    "sway_helper",
    Path(__file__).resolve().parents[1] / "scripts" / "sway-helper.py",
)
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)


def node(
    id,
    type="con",
    nodes=None,
    floating_nodes=None,
    focused=False,
    layout="splith",
    rect=(0, 0, 0, 0),
    floating="auto_off",
    fullscreen_mode=0,
):
    return SimpleNamespace(
        id=id,
        type=type,
        nodes=nodes or [],
        floating_nodes=floating_nodes or [],
        focused=focused,
        layout=layout,
        rect=SimpleNamespace(
            x=rect[0], y=rect[1], width=rect[2], height=rect[3]
        ),
        floating=floating,
        fullscreen_mode=fullscreen_mode,
    )


def leaf(id, focused=False, rect=(0, 20, 100, 100), **kwargs):
    return node(id, focused=focused, rect=rect, **kwargs)


def workspace(nodes, floating_nodes=None, layout="splith"):
    return node(
        100,
        type="workspace",
        nodes=nodes,
        floating_nodes=floating_nodes,
        layout=layout,
        rect=(0, 20, 1000, 700),
    )


def tree(ws):
    output = node(10, type="output", nodes=[ws], rect=(0, 0, 1000, 760))
    return node(0, type="root", nodes=[output], rect=(0, 0, 1000, 760))


a = leaf(1, focused=True, rect=(0, 20, 500, 700))
b = leaf(2, rect=(500, 20, 500, 700))
c = leaf(3, rect=(900, 20, 100, 700))
split = node(101, nodes=[a, b, c])
t = tree(workspace([split]))

assert (
    helper.move_command(t, "left")
    == "[con_id=1] swap container with con_id 3"
)
assert (
    helper.move_command(t, "right")
    == "[con_id=1] swap container with con_id 2"
)
assert helper.cycle_command(t, "next") == "[con_id=2] focus"
assert helper.cycle_command(t, "prev") == "[con_id=3] focus"

saved = {}
commands = helper.maximize_toggle(t, saved, False)
assert set(saved) == {1, 2, 3}
assert "[con_id=1] resize set 1000 px 700 px" in commands
assert "bar mode hide" not in commands
restored = helper.maximize_toggle(t, saved, False)
assert not saved
assert "[con_id=1] floating disable" in restored
assert "bar mode dock" not in restored

saved = {}
commands = helper.maximize_toggle(t, saved, True)
assert "[con_id=1] resize set 1000 px 760 px" in commands
assert "bar mode hide" in commands
restored = helper.maximize_toggle(t, saved, False)
assert "bar mode dock" in restored

vertical = tree(workspace([leaf(1, focused=True), leaf(2)], layout="splitv"))
assert (
    helper.move_command(vertical, "left")
    == "focus parent; layout splith; [con_id=1] focus"
)

floating = node(
    30,
    type="floating_con",
    floating="user_on",
    rect=(100, 100, 300, 200),
    nodes=[leaf(31, focused=True, rect=(100, 100, 300, 200))],
)
floating_ws = workspace([leaf(1), leaf(2)], floating_nodes=[floating])
assert helper.move_command(tree(floating_ws), "left") is None

saved = {
    1: {"floating": False, "x": 0, "y": 0, "w": 500, "h": 700, "hidebar": False}
}
new_ws = workspace([leaf(1, rect=(0, 20, 500, 700)), leaf(4)])
commands = helper.maximize_new_window(tree(new_ws), saved, 4)
assert commands == [
    "[con_id=4] floating enable",
    "[con_id=4] resize set 1000 px 700 px",
    "[con_id=4] move position 0 px 0 px",
]
assert saved[4]["x"] == 0 and saved[4]["y"] == 0

print("OK")
