#!/usr/bin/env bash
# Polybar music pill: shows only real media players (Spotify, VLC, mpv, ...).
# Browser tabs (WhatsApp Web, YouTube, ...) report as players too; they are ignored.
# Prints nothing when no real player is playing or paused -> polybar hides the module.

set -uo pipefail

command -v playerctl >/dev/null 2>&1 || exit 0

# player names to ignore (prefix match on `playerctl -l` names)
IGNORE='^(firefox|chromium|chrome|google-chrome|brave|vivaldi|opera|microsoft-edge|plasma-browser-integration|kdeconnect)'

player=""
fallback=""
while read -r p; do
    [ -z "$p" ] && continue
    [[ $p =~ $IGNORE ]] && continue
    st=$(playerctl -p "$p" status 2>/dev/null) || continue
    if [ "$st" = "Playing" ]; then player=$p; break; fi
    [ "$st" = "Paused" ] && [ -z "$fallback" ] && fallback=$p
done < <(playerctl -l 2>/dev/null)

player=${player:-$fallback}
[ -z "$player" ] && exit 0

STATUS=$(playerctl -p "$player" status 2>/dev/null)
ICON="󰐊"
[[ "$STATUS" == "Paused" ]] && ICON="󰏤"

ARTIST=$(playerctl -p "$player" metadata artist 2>/dev/null || true)
TITLE=$(playerctl -p "$player" metadata title 2>/dev/null || true)

if [ -n "$ARTIST" ] && [ -n "$TITLE" ]; then
    text="$ARTIST - $TITLE"
elif [ -n "$TITLE" ]; then
    text="$TITLE"
else
    text="Playing"
fi
[ ${#text} -gt 18 ] && text="${text:0:17}…"

echo "$ICON $text"
