#!/usr/bin/env bash
# Open an app, or close it if it is already open (second click closes).
#
# Usage: toggle.sh '<pgrep -f regex>' command [args...]
#
# The regex must be anchored with ^ so it matches the app's own command line
# and never this script's (whose arguments contain the regex text).
# Terminal views use their own kitty class, e.g. ^kitty --class polybar-htop,
# so toggling never touches your normal kitty windows.

set -u

if [ $# -lt 2 ]; then
    echo "usage: $0 '<pgrep -f regex>' command [args...]" >&2
    exit 2
fi

pattern=$1
shift

pids=$(pgrep -u "$UID" -f -- "$pattern" | grep -vx -e "$$" -e "$PPID")

if [ -n "$pids" ]; then
    # shellcheck disable=SC2086
    kill $pids
else
    setsid -f "$@" >/dev/null 2>&1
fi
