#!/usr/bin/env bash
# smart-borders: hide borders on workspaces with a single tiled window

set -euo pipefail

apply() {
  local tree cmds
  tree=$(swaymsg -t get_tree -r)
  cmds=$(printf '%s' "$tree" | jq -r '
    [ recurse(.nodes[]?)
      | select(.type? == "workspace")
      | . as $ws
      | ([ $ws.nodes[]? | recurse(.nodes[]?) | select((.nodes // []) | length == 0) ] | length) as $n
      | $ws.nodes[]?
      | recurse(.nodes[]?)
      | select((.nodes // []) | length == 0)
      | select(.type? == "con")
      | (if $n == 1 then "none" else "pixel 1" end) as $want
      | select(
          ($want == "none" and .border != "none") or
          ($want == "pixel 1" and (.border != "pixel" or .current_border_width != 1))
        )
      | "[con_id=\(.id)] border \($want)"
    ] | join("; ")
  ')
  [[ -n "$cmds" ]] || return 0
  swaymsg "$cmds" >/dev/null
}

apply
swaymsg -t subscribe -m '["window"]' | while read -r event; do
  if [[ "$event" =~ \"change\"[[:space:]]*:[[:space:]]*\"(new|close|move|floating)\" ]]; then
    apply
  fi
done
