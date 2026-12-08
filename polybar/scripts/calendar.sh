#!/usr/bin/env bash

set -euo pipefail

# Try gsimplecal first (lightweight calendar). Click again to close it.
if command -v gsimplecal >/dev/null 2>&1; then
  if pgrep -u "$UID" -x gsimplecal >/dev/null; then
    pkill -u "$UID" -x gsimplecal
  else
    setsid -f gsimplecal >/dev/null 2>&1
  fi
  exit 0
fi

# Try yad calendar
if command -v yad >/dev/null 2>&1; then
  yad --calendar --title="Calendar" --undecorated --skip-taskbar --close-on-unfocus &
  exit 0
fi

# Try zenity calendar
if command -v zenity >/dev/null 2>&1; then
  zenity --calendar --title="Calendar" &
  exit 0
fi

# Fallback: show calendar in notification
if ! command -v cal >/dev/null 2>&1; then
  notify-send -u normal "Calendar" "No calendar app found.\nInstall one: sudo apt install gsimplecal ncal"
  exit 0
fi
CAL_OUTPUT=$(cal -3)

if command -v notify-send >/dev/null 2>&1; then
  notify-send "Calendar" "$CAL_OUTPUT" -t 5000
else
  # Last resort: open in terminal
  TERMINAL="${TERMINAL:-alacritty}"
  if command -v "$TERMINAL" >/dev/null 2>&1; then
    $TERMINAL -e bash -c "cal -3; read -n 1" &
  else
    xterm -e bash -c "cal -3; read -n 1" &
  fi
fi

