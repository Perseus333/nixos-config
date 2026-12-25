#!/usr/bin/env bash
# cyclon: cycle focus through windows in the current workspace
# usage: cyclon next|prev

set -euo pipefail

direction="$1"

TREE=$(swaymsg -t get_tree -r)

focused_ws=$(printf '%s' "$TREE" | jq -r '
  recurse(.nodes[]?)
  | select(.type? == "workspace" and (recurse(.nodes[]?, .floating_nodes[]?) | .focused? == true))
  | .name
' | head -n1)

mapfile -t ids < <(printf '%s' "$TREE" | jq -r --arg ws "$focused_ws" '
  recurse(.nodes[]?)
  | select(.type? == "workspace" and .name == $ws)
  | recurse(.nodes[]?, .floating_nodes[]?)
  | select(.type? == "con" or .type? == "floating_con")
  | select((.nodes // []) | length == 0)
  | select((.floating_nodes // []) | length == 0)
  | .id
')

focused_id=$(printf '%s' "$TREE" | jq -r '
  recurse(.nodes[]?, .floating_nodes[]?)
  | select(.focused? == true)
  | select((.nodes // []) | length == 0)
  | select((.floating_nodes // []) | length == 0)
  | .id
' | head -n1)

idx=-1
for i in "${!ids[@]}"; do
  [[ "${ids[$i]}" == "$focused_id" ]] && { idx=$i; break; }
done

len=${#ids[@]}
if (( len == 0 )); then
  exit 0
fi
if (( idx < 0 )); then
  exit 0
fi
if [[ "$direction" == "next" ]]; then
  next_idx=$(( (idx + 1) % len ))
else
  next_idx=$(( (idx - 1 + len) % len ))
fi

swaymsg "[con_id=${ids[$next_idx]}] focus"
