#!/usr/bin/env bash

set -euo pipefail

prefix="__sway_max_"
bar="${1:-}"

toggle() {
  local cmd
  cmd=$(swaymsg -t get_tree -r | jq -r --arg prefix "$prefix" --arg bar "$bar" '
    def leaves:
      recurse(.nodes[]?, .floating_nodes[]?)
      | select(.type? == "con" or .type? == "floating_con")
      | select((.nodes // []) | length == 0)
      | select((.floating_nodes // []) | length == 0);

    . as $root
    | [ recurse(.nodes[]?)
      | select(.type? == "workspace")
      | select(any(recurse(.nodes[]?, .floating_nodes[]?); .focused? == true)) ]
    | first as $ws
    | select($ws != null)
    | ([$ws | leaves]) as $ls
    | ([ $root | recurse(.nodes[]?)
         | select(.type? == "output")
         | select(any(recurse(.nodes[]?, .floating_nodes[]?); .focused? == true))
         | .rect ]
       | first) as $out_rect
    | (if $bar == "hidebar" then ($out_rect // $ws.rect) else $ws.rect end) as $rect
    | ([$ls[] | select(.focused? == true) | .id] | first) as $focused_id
    | (if $focused_id != null then ["[con_id=\($focused_id)] focus"] else [] end) as $focus_cmd
    | if any($ls[]; (.marks // []) | map(startswith($prefix)) | any) then
        [
          $ls[] as $w
          | (
              (($w.marks // [])
               | map(select(startswith($prefix)))
               | map("[con_id=\($w.id)] unmark \(.)")[]),
              (if $w.fullscreen_mode != 0 then
                 "[con_id=\($w.id)] fullscreen disable"
               else empty end),
              (($w.marks // []) | map(select(startswith($prefix))) | first // "") as $mark
               | if $mark == "" then empty
                 else
                   ($mark | ltrimstr($prefix) | split("_")) as $m
                   | if $m[0] == "on" then
                       "[con_id=\($w.id)] resize set \($m[3]) px \($m[4]) px",
                       "[con_id=\($w.id)] move position \($m[1]) px \($m[2]) px"
                     else
                       "[con_id=\($w.id)] floating disable"
                     end
                 end)
        ] + $focus_cmd + (if $bar == "hidebar" then ["bar mode dock"] else [] end)
      else
        [
          $ls[] as $w
          | (
              (($w.marks // [])
               | map(select(startswith($prefix)))
               | map("[con_id=\($w.id)] unmark \(.)")[]),
              (
                (if ($w.floating? == "auto_on" or $w.floating? == "user_on" or $w.type? == "floating_con")
                 then "on" else "off" end) as $orig
                | "__sway_max_\($orig)_\($w.rect.x - $ws.rect.x)_\($w.rect.y - $ws.rect.y)_\($w.rect.width)_\($w.rect.height)" as $newmark
                | "[con_id=\($w.id)] mark --add \($newmark)"
              ),
              (if $w.fullscreen_mode != 0 then
                 "[con_id=\($w.id)] fullscreen disable"
               else empty end),
              "[con_id=\($w.id)] floating enable",
              "[con_id=\($w.id)] resize set \($rect.width) px \($rect.height) px",
              "[con_id=\($w.id)] move position 0 px 0 px"
            )
        ] + $focus_cmd + (if $bar == "hidebar" then ["bar mode hide"] else [] end)
      end
    | join("; ")
  ')

  [[ -n "$cmd" ]] || exit 0
  swaymsg "$cmd" >/dev/null
}

watch() {
  swaymsg -t subscribe -m '["window"]' | while read -r event; do
    change=$(jq -r '.change // empty' <<<"$event")
    [[ "$change" == "new" ]] || continue
    id=$(jq -r '.container.id // empty' <<<"$event")
    [[ -n "$id" ]] || continue

    local cmd
    cmd=$(swaymsg -t get_tree -r | jq -r --arg prefix "$prefix" --argjson id "$id" '
      def leaves:
        recurse(.nodes[]?, .floating_nodes[]?)
        | select(.type? == "con" or .type? == "floating_con")
        | select((.nodes // []) | length == 0)
        | select((.floating_nodes // []) | length == 0);

      [
        recurse(.nodes[]?)
        | select(.type? == "workspace")
        | . as $ws
        | select(any(recurse(.nodes[]?, .floating_nodes[]?); .id == $id))
        | ([$ws | leaves]) as $ls
        | select(any($ls[]; (.marks // []) | map(startswith($prefix)) | any))
        | $ls[]
        | select(.id == $id)
        | (
            (if (.floating? == "auto_on" or .floating? == "user_on" or .type? == "floating_con")
             then "on" else "off" end) as $orig
            | "__sway_max_\($orig)_\(.rect.x - $ws.rect.x)_\(.rect.y - $ws.rect.y)_\(.rect.width)_\(.rect.height)" as $newmark
            | "[con_id=\(.id)] mark --add \($newmark)"
          ),
          "[con_id=\(.id)] floating enable",
          "[con_id=\(.id)] resize set \($ws.rect.width) px \($ws.rect.height) px",
          "[con_id=\(.id)] move position 0 px 0 px"
      ]
      | join("; ")
    ')

    [[ -n "$cmd" ]] || continue
    swaymsg "$cmd" >/dev/null || true
  done
}

if [[ "${1:-}" == "watch" ]]; then
  watch
else
  toggle
fi
