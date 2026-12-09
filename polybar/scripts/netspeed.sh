#!/usr/bin/env bash
# Live network speed for polybar (custom/script with tail = true).
#
#   󰤨 ▁▂▃▅▇█▆▃▂▁  󰇚 12.4M  󰕒 820K      (bits per second)
#
# - follows whichever interface holds the default route (Wi-Fi or ethernet)
# - icon: Wi-Fi signal strength, ethernet, or red "offline"
# - sparkline: download over the last HIST seconds, auto-scaled,
#   colored blue -> cyan -> green -> purple as traffic rises
# - speeds in bits per second (what ISPs quote), from the kernel byte
#   counters in /sys/class/net/<iface>/statistics/
# Runs as one long-lived loop: no external commands per tick except `ip route`.

INTERVAL=1
HIST=10
FLOOR_KBPS=500          # graph scale never drops below this, so idle traffic stays flat

C_DIM="#565f89"; C_BLUE="#7aa2f7"; C_CYAN="#7dcfff"; C_GREEN="#9ece6a"
C_PURPLE="#bb9af7"; C_RED="#f7768e"; C_TEXT="#c0caf5"

BARS=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
BAR_COLORS=("$C_BLUE" "$C_BLUE" "$C_CYAN" "$C_CYAN" "$C_GREEN" "$C_GREEN" "$C_PURPLE" "$C_PURPLE")
WIFI_ICONS=(󰤯 󰤟 󰤢 󰤥 󰤨)

hist=()
for ((i = 0; i < HIST; i++)); do hist+=(0); done

# kbps -> "820K" / "12.4M" / "1.2G" (bits/s), fixed width so the bar doesn't jump
fmt() {
    local k=$1 out
    if ((k >= 1000000)); then
        local g=$((k / 100000)); out="${g:0:-1}.${g: -1}G"
    elif ((k >= 1000)); then
        local m=$((k / 100)); out="${m:0:-1}.${m: -1}M"
    else
        out="${k}K"
    fi
    printf '%6s' "$out"
}

default_iface() {
    local line
    line=$(ip route show default 2>/dev/null | head -1)
    [[ $line =~ dev\ ([^ ]+) ]] && echo "${BASH_REMATCH[1]}"
}

iface_icon() {
    local dev=$1
    if [ -d "/sys/class/net/$dev/wireless" ]; then
        # /proc/net/wireless: "wlp4s0: 0000   55.  -55.  ..." -> link quality out of 70
        local q
        q=$(while read -r name _ qual _; do
                [ "$name" = "$dev:" ] && { echo "${qual%.}"; break; }
            done < /proc/net/wireless)
        q=${q:-0}
        local idx=$((q * 5 / 71))
        echo "%{T3}%{F$C_BLUE}${WIFI_ICONS[idx]}%{F-}%{T-}"
    else
        echo "%{T3}%{F$C_BLUE}󰈀%{F-}%{T-}"
    fi
}

prev_dev="" prev_rx=0 prev_tx=0 tick=0 dev=""

while :; do
    # re-check the route every 5 s (cheap), not every tick
    if ((tick % 5 == 0)); then dev=$(default_iface); fi
    tick=$((tick + 1))

    if [ -z "$dev" ] || [ ! -r "/sys/class/net/$dev/statistics/rx_bytes" ]; then
        echo "%{T3}%{F$C_RED}󰤮%{T-} offline%{F-}"
        prev_dev=""
        sleep "$INTERVAL"
        continue
    fi

    rx=$(<"/sys/class/net/$dev/statistics/rx_bytes")
    tx=$(<"/sys/class/net/$dev/statistics/tx_bytes")

    if [ "$dev" != "$prev_dev" ] || ((rx < prev_rx || tx < prev_tx)); then
        # first sample, interface switch or counter reset: no rate yet
        down=0 up=0
    else
        down=$(((rx - prev_rx) * 8 / 1000 / INTERVAL))   # kbit/s
        up=$(((tx - prev_tx) * 8 / 1000 / INTERVAL))
    fi
    prev_dev=$dev prev_rx=$rx prev_tx=$tx

    hist=("${hist[@]:1}" "$down")

    max=$FLOOR_KBPS
    for v in "${hist[@]}"; do ((v > max)) && max=$v; done

    graph=""
    for v in "${hist[@]}"; do
        lvl=$((v * 7 / max))
        graph+="%{F${BAR_COLORS[lvl]}}${BARS[lvl]}"
    done
    graph+="%{F-}"

    # speed text dims when idle (< 50 kbps)
    dcol=$C_TEXT; ((down < 50)) && dcol=$C_DIM
    ucol=$C_TEXT; ((up < 50)) && ucol=$C_DIM

    echo "$(iface_icon "$dev") $graph  %{F$C_GREEN}󰇚%{F$dcol}$(fmt "$down")%{F-}  %{F$C_PURPLE}󰕒%{F$ucol}$(fmt "$up")%{F-}"
    sleep "$INTERVAL"
done
