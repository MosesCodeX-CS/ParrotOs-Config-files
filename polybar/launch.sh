#!/bin/bash

# Kill any existing polybar instances
killall -q polybar

# Wait until the processes have been shut down
while pgrep -u $UID -x polybar >/dev/null; do sleep 1; done

# bspwm gets the bspwm workspace module; any other WM (KDE, etc.) the generic one
if pgrep -u $UID -x bspwm >/dev/null; then
    BAR=legend
else
    BAR=legend-generic
fi

LOG="${XDG_RUNTIME_DIR:-/tmp}/polybar-$BAR.log"
polybar "$BAR" >"$LOG" 2>&1 &
disown

echo "Polybar '$BAR' launched (log: $LOG)"
