#!/bin/bash
# Simple power menu using rofi
options="Shutdown\nReboot\nLogout\nSuspend\nLock"

chosen=$(echo -e "$options" | rofi -dmenu -p "Power Menu" -theme-str 'window {width: 20%;}')

case $chosen in
    Shutdown)
        shutdown now
        ;;
    Reboot)
        reboot
        ;;
    Logout)
        if pgrep -u "$UID" -x bspwm >/dev/null; then
            bspc quit
        elif command -v qdbus6 >/dev/null; then
            qdbus6 org.kde.Shutdown /Shutdown org.kde.Shutdown.logout
        else
            loginctl terminate-session "${XDG_SESSION_ID:-}"
        fi
        ;;
    Suspend)
        systemctl suspend
        ;;
    Lock)
        if pgrep -u "$UID" -x bspwm >/dev/null; then
            i3lock -c 000000        # same locker as super + l in sxhkdrc
        else
            loginctl lock-session   # KDE's screen locker listens for this
        fi
        ;;
esac
