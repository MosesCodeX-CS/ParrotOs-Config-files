#!/usr/bin/env bash

set -euo pipefail

if ! command -v playerctl >/dev/null 2>&1; then
  exit 0   # print nothing -> polybar hides the module
fi

PLAYER="playerctld"

if ! playerctl -p "$PLAYER" status >/dev/null 2>&1; then
  PLAYER="spotify"
fi

STATUS=$(playerctl -p "$PLAYER" status 2>/dev/null || echo "Stopped")

if [[ "$STATUS" == "Stopped" ]]; then
  exit 0   # print nothing -> polybar hides the module
fi

ICON="󰐊"
[[ "$STATUS" == "Paused" ]] && ICON="󰏤"

ARTIST=$(playerctl -p "$PLAYER" metadata artist 2>/dev/null || echo "")
TITLE=$(playerctl -p "$PLAYER" metadata title 2>/dev/null || echo "")

if [ -n "$ARTIST" ] && [ -n "$TITLE" ]; then
  echo "$ICON $ARTIST - $TITLE"
elif [ -n "$TITLE" ]; then
  echo "$ICON $TITLE"
else
  echo "$ICON Playing"
fi

