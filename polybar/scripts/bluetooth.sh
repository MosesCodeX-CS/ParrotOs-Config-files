#!/usr/bin/env bash
# Polybar Bluetooth status:
#   off            -> 󰂲 (grey)
#   on, idle       -> 󰂯
#   connected      -> 󰂱 Device name [battery%]   (first connected device, +N if more)
# --toggle : power on/off (used for middle-click)

GREY="#a9b1d6"
BLUE="#7aa2f7"

command -v bluetoothctl >/dev/null || exit 0

powered=$(timeout 3 bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2}')

if [ "${1:-}" = "--toggle" ]; then
    if [ "$powered" = "yes" ]; then
        bluetoothctl power off >/dev/null && notify-send -t 2000 "Bluetooth" "Turned off"
    else
        rfkill unblock bluetooth 2>/dev/null
        bluetoothctl power on >/dev/null && notify-send -t 2000 "Bluetooth" "Turned on"
    fi
    exit 0
fi

if [ -z "$powered" ]; then
    # no controller / bluetoothd not running
    echo "%{F$GREY}󰂲%{F-}"
    exit 0
fi

if [ "$powered" != "yes" ]; then
    echo "%{F$GREY}󰂲 off%{F-}"
    exit 0
fi

mapfile -t connected < <(timeout 3 bluetoothctl devices Connected 2>/dev/null | awk '/^Device/')

if [ ${#connected[@]} -eq 0 ]; then
    echo "%{F$BLUE}󰂯%{F-}"
    exit 0
fi

first=${connected[0]}
mac=$(awk '{print $2}' <<<"$first")
name=$(cut -d' ' -f3- <<<"$first")
[ ${#name} -gt 14 ] && name="${name:0:13}…"

battery=$(timeout 3 bluetoothctl info "$mac" 2>/dev/null | sed -n 's/.*Battery Percentage:.*(\([0-9]*\)).*/\1/p')
extra=""
[ -n "$battery" ] && extra=" ${battery}%"
[ ${#connected[@]} -gt 1 ] && extra="$extra +$(( ${#connected[@]} - 1 ))"

echo "%{F$BLUE}󰂱%{F-} $name$extra"
