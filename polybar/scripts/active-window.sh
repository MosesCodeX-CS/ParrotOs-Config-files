#!/bin/bash
# Active window as "<icon> App: title  <icon> N" where N = open windows.
# Clicking the module (see config.ini) opens the rofi window switcher.

MAX_TITLE=14

# Windows that are part of the desktop/bar, not apps you'd switch to
IGNORE='^(plasmashell|polybar|desktop_window|krunner)$'

active=$(xprop -root _NET_ACTIVE_WINDOW 2>/dev/null | awk '{print $NF}')
count=$(wmctrl -lx 2>/dev/null | awk '{split($3,c,"."); print tolower(c[1])}' | grep -Ev "$IGNORE" | grep -c .)

class="" title=""
if [ -n "$active" ] && [ "$active" != "0x0" ]; then
    # WM_CLASS = "instance", "Class" -> take the Class part
    class=$(xprop -id "$active" WM_CLASS 2>/dev/null | awk -F'"' '{print $4}')
    title=$(xdotool getwindowname "$active" 2>/dev/null)
fi

if [ -z "$class" ] || [[ "${class,,}" =~ $IGNORE ]]; then
    echo "󰖯 Desktop  󰕰 $count"
    exit 0
fi

case "${class,,}" in
    *firefox*)          icon="󰈹" name="Firefox" ;;
    *chrome*|*chromium*) icon="󰊯" name="Chrome" ;;
    *kitty*|*alacritty*|*konsole*|*terminal*) icon="󰆍" name="Terminal" ;;
    *code*)             icon="󰨞" name="VS Code" ;;
    *thunar*|*dolphin*|*nautilus*) icon="󰉋" name="Files" ;;
    *claude*)           icon="󰚩" name="Claude" ;;
    *winbox*)           icon="󰒍" name="WinBox" ;;
    *wireshark*)        icon="󰐹" name="Wireshark" ;;
    *burp*)             icon="󰒃" name="Burp" ;;
    *discord*)          icon="󰙯" name="Discord" ;;
    *telegram*)         icon="󰒊" name="Telegram" ;;
    *spotify*)          icon="󰓇" name="Spotify" ;;
    *vlc*|*mpv*)        icon="󰕼" name="${class}" ;;
    *)                  icon="󰖯" name="${class}" ;;
esac

# Drop a trailing " — Mozilla Firefox" / " - Google Chrome" style suffix: the icon already says it
title=$(sed -E 's/ [—-] (Mozilla Firefox|Google Chrome|Chromium)$//' <<<"$title")
if [ ${#title} -gt $MAX_TITLE ]; then
    title="${title:0:$((MAX_TITLE - 1))}…"
fi

if [ -n "$title" ] && [ "$title" != "$name" ]; then
    echo "$icon $name: $title  󰕰 $count"
else
    echo "$icon $name  󰕰 $count"
fi
