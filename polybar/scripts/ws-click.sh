#!/usr/bin/env bash
# Click on a bspwm workspace numeral in polybar.
#   ws-click.sh <desktop-name> next|prev
# Already on that desktop -> focus the next/previous window there (like Alt+Tab).
# Otherwise            -> switch to that desktop.

desk=$1
dir=${2:-next}

current=$(bspc query -D -d focused --names)

if [ "$desk" = "$current" ]; then
  if [ "$dir" = prev ]; then
    bspc node -f prev.local.window.!hidden || bspc node -f last.local.window.!hidden
  else
    bspc node -f next.local.window.!hidden || bspc node -f first.local.window.!hidden
  fi
else
  bspc desktop -f "$desk"
fi
