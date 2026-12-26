#!/usr/bin/env bash
# sway-tile: direction-aware resize and orientation-preserving move
# usage: sway-tile resize|move left|right|up|down

set -euo pipefail

action="$1"
direction="$2"

cmd=$(swaymsg -t get_tree -r | jq -r --arg action "$action" --arg dir "$direction" '
  def focused_chain:
    . as $n
    | if ($n.focused? == true and ($n.type? == "con" or $n.type? == "floating_con"))
      then [$n]
      else
        first(
          (($n.nodes // [])[], (($n.floating_nodes // [])[]) | focused_chain | select(length > 0))
          | [$n] + .
        ) // []
      end;

  (if $dir == "left" or $dir == "right" then "splith" else "splitv" end) as $orient
  | (if $dir == "left" or $dir == "up" then -1 else 1 end) as $step
  | focused_chain as $chain
  | if ($chain | length) < 2 then null
    else
      ([ range(1; $chain | length) as $i
         | select($chain[$i - 1].type? == "con" or $chain[$i - 1].type? == "workspace")
         | select($chain[$i - 1].layout? == $orient)
         | select($action != "move" or (($chain[$i - 1].nodes // []) | length > 1))
         | $i ] | max) as $i
      | if $action == "move" and $i == null then
          $chain[-1] as $leaf
          | ([ range(0; ($chain | length) - 1) as $k
               | select($chain[$k].type? == "con" or $chain[$k].type? == "workspace")
               | select($chain[$k].layout? == (if $orient == "splith" then "splitv" else "splith" end))
               | select((($chain[$k].nodes // []) | length) > 1)
               | $k ] | max) as $k
          | if $k == null
              or (($chain[-2].nodes // []) | any(.id == $leaf.id) | not)
            then null
            else
              "\(([ range(0; ($chain | length) - 1 - $k) ] | map("focus parent") | join("; "))); layout \($orient); [con_id=\($leaf.id)] focus"
            end
        elif $i == null then null
        else
          $chain[$i] as $unit
          | $chain[$i - 1] as $parent
          | ($parent.nodes // []) as $siblings
          | ([ range(0; $siblings | length) as $j | select($siblings[$j].id == $unit.id) | $j ] | first) as $idx
          | if $idx == null then null
            else
              if $action == "move" then
                ($siblings | length) as $n
                | (($idx + $step) % $n + $n) % $n as $next
                | "[con_id=\($unit.id)] swap container with con_id \($siblings[$next].id)"
              elif $dir == "left" then
                if $idx > 0 then "resize grow left 30 px"
                elif $idx < ($siblings | length) - 1 then "resize shrink right 30 px"
                else null end
              elif $dir == "right" then
                if $idx < ($siblings | length) - 1 then "resize grow right 30 px"
                elif $idx > 0 then "resize shrink left 30 px"
                else null end
              elif $dir == "up" then
                if $idx > 0 then "resize grow up 30 px"
                elif $idx < ($siblings | length) - 1 then "resize shrink down 30 px"
                else null end
              else
                if $idx < ($siblings | length) - 1 then "resize grow down 30 px"
                elif $idx > 0 then "resize shrink up 30 px"
                else null end
              end
            end
        end
    end
')

[[ -n "$cmd" ]] || exit 0
swaymsg "$cmd" >/dev/null
