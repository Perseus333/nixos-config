#!/usr/bin/env bash

set -euo pipefail

cmd=$(swaymsg -t get_tree -r | jq -r '
  def focused_node:
    [ recurse(.nodes[]?, .floating_nodes[]?)
      | select(.focused? == true)
      | select(.type? == "con" or .type? == "floating_con") ]
    | first;

  def focused_ws:
    [ recurse(.nodes[]?)
      | select(.type? == "workspace")
      | select(any(recurse(.nodes[]?, .floating_nodes[]?); .focused? == true)) ]
    | first;

  focused_node as $f
  | focused_ws as $w
  | if $f == null or $w == null then null
    else
      ($f.marks // []
       | map(select(startswith("__sway_max_")))
       | first // "") as $mark
      | if $f.fullscreen_mode != 0 then
          "[con_id=\($f.id)] fullscreen disable"
        elif $mark != "" then
          ($mark | ltrimstr("__sway_max_") | split("_")) as $m
          | if $m[0] == "on" then
              "[con_id=\($f.id)] resize set \($m[3]) px \($m[4]) px; [con_id=\($f.id)] move position \($m[1]) px \($m[2]) px; [con_id=\($f.id)] unmark \($mark)"
            else
              "[con_id=\($f.id)] floating disable; [con_id=\($f.id)] unmark \($mark)"
            end
        else
          (if ($f.floating? == "auto_on" or $f.floating? == "user_on") then "on" else "off" end) as $orig
          | "__sway_max_\($orig)_\($f.rect.x - $w.rect.x)_\($f.rect.y - $w.rect.y)_\($f.rect.width)_\($f.rect.height)" as $newmark
          | "[con_id=\($f.id)] mark --add \($newmark); [con_id=\($f.id)] floating enable; [con_id=\($f.id)] resize set \($w.rect.width) px \($w.rect.height) px; [con_id=\($f.id)] move position 0 px 0 px"
        end
    end
')

[[ -n "$cmd" ]] || exit 0
swaymsg "$cmd" >/dev/null
