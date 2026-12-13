#!/usr/bin/env bash
# CopyQ clipboard button that notices (and fixes) a dead CopyQ server.
#   clipboard.sh          bar icon: cyan if the CopyQ server runs, red if it is down
#   clipboard.sh toggle   show/hide history (Super+V, left click)
#   clipboard.sh menu     quick menu at the mouse (right click)
# toggle/menu restart the server first if it has died.

ICON=$(printf '\Uf0147')   # nf-md-clipboard_outline
CYAN="#7dcfff" RED="#f7768e"

running() { pgrep -u "$UID" -x copyq >/dev/null; }

case "${1:-}" in
  toggle|menu)
    if ! running; then
      setsid -f copyq --start-server >/dev/null 2>&1
      for _ in $(seq 25); do   # wait up to 5 s until the server answers
        copyq count >/dev/null 2>&1 && break
        sleep 0.2
      done
      notify-send -a copyq -i edit-paste "CopyQ" "CopyQ wasn't running, restarted"
    fi
    exec copyq "$1"
    ;;
  *)
    if running; then
      echo "%{F$CYAN}$ICON%{F-}"
    else
      echo "%{F$RED}$ICON%{F-}"
    fi
    ;;
esac
