#!/usr/bin/env bash
# Window switcher that lists only VISIBLE windows.
# Windows hidden with super + d / super + shift + m are left out on purpose
# (rofi -show window would list them, since they stay in _NET_CLIENT_LIST).
# Bring hidden windows back with super + shift + d.

mapfile -t ids < <(bspc query -N -n '.window.!hidden')

if [ ${#ids[@]} -eq 0 ]; then
    notify-send -t 2000 "Windows" "No visible windows"
    exit 0
fi

# One rofi row per window: "<desktop>  <title>" with the app icon.
list() {
    local id title class desk
    for id in "${ids[@]}"; do
        title=$(xdotool getwindowname "$id" 2>/dev/null | tr '\n\t' '  ')
        class=$(xprop -id "$id" WM_CLASS 2>/dev/null | sed -n 's/.*", "\(.*\)"$/\1/p')
        desk=$(bspc query -D -n "$id" --names 2>/dev/null)
        [ -n "$title" ] || title="$class"
        case $desk in 1) desk=一;; 2) desk=二;; 3) desk=三;; 4) desk=四;; 5) desk=五;; esac
        printf '%s  %s\0icon\x1f%s\n' "$desk" "$title" "${class,,}"
    done
}

[ "$1" = "--list" ] && { list; exit 0; }

idx=$(list | rofi -dmenu -i -p "windows" -show-icons -format i -no-custom \
      -me-select-entry '' -me-accept-entry MousePrimary)
[ -n "$idx" ] || exit 0

# Focusing a window on another desktop also switches to that desktop.
bspc node "${ids[$idx]}" -f
