#!/usr/bin/env bash
# sway-follow-window: focus the workspace of newly opened windows

set -euo pipefail

swaymsg -t subscribe -m '["window"]' | while read -r event; do
  [[ "$event" =~ \"change\"[[:space:]]*:[[:space:]]*\"new\" ]] || continue

  id=$(jq -r '.container.id' <<<"$event")
  sleep 0.1

  ws=$(swaymsg -t get_tree -r | jq -r --argjson id "$id" '
    [recurse(.nodes[]?, .floating_nodes[]?) | select(.type? == "workspace")] as $wss
    | ($wss[] | select(any(recurse(.nodes[]?, .floating_nodes[]?); .id == $id)) | .name) as $ws
    | ($wss[] | select(any(recurse(.nodes[]?, .floating_nodes[]?); .focused == true)) | .name) as $focused
    | select($ws != $focused)
    | $ws
  ')
  [[ -n "$ws" ]] || continue

  swaymsg workspace "$ws" >/dev/null
done
