#!/usr/bin/env bash
# Shows the IPv4 of any VPN-style interface (tun*, wg*, ppp*); prints nothing when none is up.
# --copy: copy the first VPN IP to the clipboard.

vpn_line() {
    for dev in /sys/class/net/tun* /sys/class/net/wg* /sys/class/net/ppp*; do
        [ -e "$dev" ] || continue
        name=${dev##*/}
        ip=$(ip -4 -o addr show dev "$name" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)
        [ -n "$ip" ] && { echo "$name $ip"; return; }
    done
}

line=$(vpn_line)
[ -z "$line" ] && exit 0
name=${line% *}; ip=${line#* }

if [ "${1:-}" = "--copy" ]; then
    printf '%s' "$ip" | xclip -selection clipboard
    notify-send -t 2000 "VPN" "$name IP $ip copied"
else
    echo "󰖂 $ip"
fi
