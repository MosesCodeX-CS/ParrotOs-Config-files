#!/usr/bin/env bash
# Rofi Wi-Fi menu for polybar.
#
#   left click   wifi-menu.sh                 pick a network (click again to close)
#   right click  wifi-menu.sh --right-click   quick status notification
#
# - saved networks connect with their stored password, no prompt
# - a password is asked only for new networks, or when a saved one is rejected
# - reads nmcli's terse (colon-separated) output, so SSIDs with spaces or "@",
#   and mixed security like "WPA2 WPA3", are handled correctly
# - passwords go straight to NetworkManager; this script never prints or logs them

set -u

# Icons (Material Design range of the Nerd Font)
I_SIG=($'\U000f092f' $'\U000f091f' $'\U000f0922' $'\U000f0925' $'\U000f0928')
I_LOCK=$'\U000f033e'  I_OK=$'\U000f012c'  I_SAVED=$'\U000f0193'
I_OFF=$'\U000f092e'   I_GEAR=$'\U000f0493' I_X=$'\U000f0156'

notify() { notify-send -t 4000 "Wi-Fi" "$1" 2>/dev/null || true; }
fail()   { notify-send -u critical -t 6000 "Wi-Fi" "$1" 2>/dev/null || true; }

# ---------- second click closes the open menu ----------
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/polybar-wifi-menu.pid"
if [ "${1:-}" != "--right-click" ] && [ -f "$PIDFILE" ]; then
    old=$(<"$PIDFILE")
    if [ -n "$old" ] && [ "$old" != "$$" ] && kill -0 "$old" 2>/dev/null \
        && grep -q wifi-menu "/proc/$old/cmdline" 2>/dev/null; then
        # kill the whole tree: rofi runs in a subshell, so it is a grandchild
        killtree() { local c; for c in $(pgrep -P "$1"); do killtree "$c"; done; kill "$1" 2>/dev/null; }
        killtree "$old"
        rm -f "$PIDFILE"
        exit 0
    fi
fi

open_settings() {
    if ! pgrep -u "$UID" -x bspwm >/dev/null && command -v kcmshell6 >/dev/null; then
        setsid -f kcmshell6 kcm_networkmanagement >/dev/null 2>&1
    elif command -v nm-connection-editor >/dev/null; then
        setsid -f nm-connection-editor >/dev/null 2>&1
    else
        fail "No network settings app found"
    fi
}

ask_password() {   # $1 = SSID; prints the password, fails if cancelled/empty
    local pw
    pw=$(rofi -dmenu -password -l 0 -p "$I_LOCK Password for $1" </dev/null) || return 1
    [ -n "$pw" ] || return 1
    printf '%s' "$pw"
}

if ! command -v nmcli >/dev/null; then
    fail "nmcli not found (NetworkManager is required)"
    exit 1
fi

WIFI_DEV=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="wifi"{print $1; exit}')
if [ -z "$WIFI_DEV" ]; then
    fail "No Wi-Fi device found"
    exit 1
fi

# ---------- scan: unique SSIDs at their strongest signal ----------
# terse fields: IN-USE:SIGNAL:SECURITY:SSID  (SSID last; nmcli escapes its ":" as "\:")
declare -A SIG SEC INUSE
scan() {
    local inuse signal security ssid
    while IFS=: read -r inuse signal security ssid; do
        ssid=${ssid//\\:/:}; ssid=${ssid//\\\\/\\}
        [ -z "$ssid" ] && continue                       # hidden network
        if [ -z "${SIG[$ssid]+x}" ] || ((signal > SIG[$ssid])); then
            SIG[$ssid]=$signal
            SEC[$ssid]=$security
        fi
        [ "$inuse" = "*" ] && INUSE[$ssid]=1
    done < <(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list ifname "$WIFI_DEV" --rescan "${1:-auto}" 2>/dev/null)
}

# ---------- right click: quick status ----------
if [ "${1:-}" = "--right-click" ]; then
    if [ "$(nmcli radio wifi)" != "enabled" ]; then
        notify "Wi-Fi is off"
        exit 0
    fi
    scan auto
    current=""
    for s in "${!INUSE[@]}"; do current=$s; done
    msg="Found ${#SIG[@]} networks"
    [ -n "$current" ] && msg="Connected to: $current (${SIG[$current]}%)"$'\n'"$msg"
    notify "$msg"
    exit 0
fi

echo $$ >"$PIDFILE"
trap 'rm -f "$PIDFILE"' EXIT

ROFI=(rofi -dmenu -i -format i -p "${I_SIG[4]} Wi-Fi")

# ---------- Wi-Fi radio off: offer to turn it on ----------
if [ "$(nmcli radio wifi)" != "enabled" ]; then
    idx=$(printf '%s\n' "${I_SIG[4]}  Turn Wi-Fi on" "$I_GEAR  Network settings" | "${ROFI[@]}") || exit 0
    case "$idx" in
        0) nmcli radio wifi on && notify "Wi-Fi turned on. Click again in a few seconds to pick a network." ;;
        1) open_settings ;;
    esac
    exit 0
fi

# ---------- saved Wi-Fi profiles: SSID -> UUID ----------
declare -A SAVED
mapfile -t uuids < <(nmcli -t -f UUID,TYPE connection show | awk -F: '$2=="802-11-wireless"{print $1}')
if [ ${#uuids[@]} -gt 0 ]; then
    uuid=""
    while IFS= read -r line; do
        case "$line" in
            connection.uuid:*)       uuid=${line#connection.uuid:} ;;
            802-11-wireless.ssid:*)  s=${line#802-11-wireless.ssid:}
                                     [ -n "$s" ] && [ -z "${SAVED[$s]+x}" ] && SAVED[$s]=$uuid ;;
        esac
    done < <(nmcli -t -f connection.uuid,802-11-wireless.ssid connection show "${uuids[@]}" 2>/dev/null)
fi

scan auto

# ---------- build menu, strongest first ----------
labels=() ssids=()
while IFS=$'\t' read -r signal ssid; do
    lvl=$((signal * 5 / 101))
    lock=""; [ -n "${SEC[$ssid]}" ] && [ "${SEC[$ssid]}" != "--" ] && lock=" $I_LOCK"
    tag=""
    if [ -n "${INUSE[$ssid]+x}" ]; then tag="   $I_OK connected - select to disconnect"
    elif [ -n "${SAVED[$ssid]+x}" ]; then tag="   $I_SAVED saved"
    fi
    labels+=("${I_SIG[lvl]}  $ssid$lock   $signal%$tag")
    ssids+=("$ssid")
done < <(for s in "${!SIG[@]}"; do printf '%s\t%s\n' "${SIG[$s]}" "$s"; done | sort -t$'\t' -k1,1nr)

n=${#labels[@]}
[ "$n" -eq 0 ] && labels+=("$I_X  No networks found")
labels+=("$I_OFF  Turn Wi-Fi off" "$I_GEAR  Network settings")

idx=$(printf '%s\n' "${labels[@]}" | "${ROFI[@]}") || exit 0
{ [ -z "$idx" ] || ((idx < 0)); } && exit 0   # -1 = typed text not in the list

if ((idx >= n)); then
    case "${labels[idx]}" in
        *"Turn Wi-Fi off")   nmcli radio wifi off && notify "Wi-Fi turned off" ;;
        *"Network settings") open_settings ;;
    esac
    exit 0
fi

ssid=${ssids[idx]}
security=${SEC[$ssid]}
secured=0; [ -n "$security" ] && [ "$security" != "--" ] && secured=1

# ---------- connected network: disconnect ----------
if [ -n "${INUSE[$ssid]+x}" ]; then
    nmcli device disconnect "$WIFI_DEV" >/dev/null 2>&1 && notify "Disconnected from $ssid"
    exit 0
fi

# ---------- saved network: use the stored password ----------
if [ -n "${SAVED[$ssid]+x}" ]; then
    uuid=${SAVED[$ssid]}
    notify "Connecting to $ssid…"
    if nmcli --wait 30 connection up uuid "$uuid" ifname "$WIFI_DEV" >/dev/null 2>&1; then
        notify "Connected to $ssid"
        exit 0
    fi
    if [ "$secured" -eq 0 ]; then
        fail "Could not connect to $ssid (out of range or blocked?)"
        exit 1
    fi
    if [[ $security == *802.1X* ]]; then
        # enterprise login: username/password live in the profile, not a Wi-Fi password
        fail "Could not connect to $ssid. Check its login in Network settings."
        open_settings
        exit 1
    fi
    # stored password probably changed: ask once, update the saved profile, retry
    pw=$(ask_password "$ssid") || exit 0
    nmcli connection modify uuid "$uuid" wifi-sec.psk "$pw" >/dev/null 2>&1
    unset pw
    if nmcli --wait 30 connection up uuid "$uuid" ifname "$WIFI_DEV" >/dev/null 2>&1; then
        notify "Connected to $ssid (password updated)"
    else
        fail "Could not connect to $ssid. Wrong password, or the network is out of range."
    fi
    exit 0
fi

# ---------- new network ----------
# enterprise networks (802.1X) need a username too: set those up in settings
if [[ $security == *802.1X* ]]; then
    fail "$ssid uses enterprise login (802.1X). Set it up in Network settings."
    open_settings
    exit 0
fi

if [ "$secured" -eq 1 ]; then
    pw=$(ask_password "$ssid") || exit 0
    notify "Connecting to $ssid…"
    before=$(nmcli -t -f UUID connection show)
    if nmcli --wait 30 device wifi connect "$ssid" password "$pw" ifname "$WIFI_DEV" >/dev/null 2>&1; then
        notify "Connected to $ssid (saved)"
    else
        # don't leave a broken profile behind: remove only the one just created
        while IFS= read -r u; do
            grep -qx "$u" <<<"$before" || nmcli connection delete uuid "$u" >/dev/null 2>&1
        done < <(nmcli -t -f UUID connection show)
        fail "Could not connect to $ssid. Wrong password, or the network is out of range."
    fi
    unset pw
else
    notify "Connecting to $ssid…"
    if nmcli --wait 30 device wifi connect "$ssid" ifname "$WIFI_DEV" >/dev/null 2>&1; then
        notify "Connected to $ssid"
    else
        fail "Could not connect to $ssid"
    fi
fi
