#!/usr/bin/env bash
# Rofi Bluetooth menu: connect/disconnect paired devices, scan & pair new ones, power toggle.
# Pairing here works for devices that need no PIN (headsets, earbuds, mice, speakers).
# For PIN/passkey devices (phones, some keyboards) use "Bluetooth settings".

ROFI=(rofi -dmenu -i -format i -p "󰂯 Bluetooth")

notify() { notify-send -t 3000 "Bluetooth" "$1" 2>/dev/null || true; }

open_settings() {
    if ! pgrep -u "$UID" -x bspwm >/dev/null && command -v kcmshell6 >/dev/null; then
        exec kcmshell6 kcm_bluetooth
    elif command -v blueman-manager >/dev/null; then
        exec blueman-manager
    fi
    notify "No Bluetooth settings app found"
    exit 1
}

[ "${1:-}" = "--settings" ] && open_settings

if ! command -v bluetoothctl >/dev/null || ! timeout 3 bluetoothctl show >/dev/null 2>&1; then
    notify "No Bluetooth controller found (is the bluetooth service running?)"
    exit 1
fi

powered=$(bluetoothctl show | awk '/Powered:/ {print $2}')

# ---------- powered off: offer to turn on ----------
if [ "$powered" != "yes" ]; then
    choice=$(printf '%s\n' "󰂯  Turn Bluetooth on" "󰒓  Bluetooth settings" | "${ROFI[@]}") || exit 0
    case "$choice" in
        0) rfkill unblock bluetooth 2>/dev/null; bluetoothctl power on >/dev/null && notify "Turned on"; exec "$0" ;;
        1) open_settings ;;
    esac
    exit 0
fi

# ---------- main menu ----------
labels=() actions=()
while read -r _ mac name; do
    [ -z "$mac" ] && continue
    info=$(bluetoothctl info "$mac")
    if grep -q "Connected: yes" <<<"$info"; then
        bat=$(sed -n 's/.*Battery Percentage:.*(\([0-9]*\)).*/\1/p' <<<"$info")
        labels+=("󰂱  $name   (connected${bat:+, $bat%}) - select to disconnect")
        actions+=("disconnect $mac $name")
    else
        labels+=("󰂯  $name")
        actions+=("connect $mac $name")
    fi
done < <(bluetoothctl devices Paired | awk '/^Device/')

labels+=("󰍉  Scan for new devices…" "󰂲  Turn Bluetooth off" "󰒓  Bluetooth settings")
actions+=("scan" "off" "settings")

idx=$(printf '%s\n' "${labels[@]}" | "${ROFI[@]}") || exit 0
[ -z "$idx" ] && exit 0
read -r action mac name <<<"${actions[$idx]}"

case "$action" in
    connect)
        notify "Connecting to $name…"
        if timeout 20 bluetoothctl connect "$mac" | grep -q "Connection successful"; then
            notify "Connected to $name"
        else
            notify "Could not connect to $name (is it on and in range?)"
        fi
        ;;
    disconnect)
        bluetoothctl disconnect "$mac" >/dev/null && notify "Disconnected $name"
        ;;
    off)
        bluetoothctl power off >/dev/null && notify "Turned off"
        ;;
    settings)
        open_settings
        ;;
    scan)
        notify "Scanning for 10 seconds… put your device in pairing mode"
        bluetoothctl --timeout 10 scan on >/dev/null 2>&1
        paired=$(bluetoothctl devices Paired | awk '{print $2}')
        new_labels=() new_macs=()
        while read -r _ nmac nname; do
            [ -z "$nmac" ] && continue
            grep -qx "$nmac" <<<"$paired" && continue
            # skip nameless entries (bluetoothctl shows the MAC with dashes as the name)
            [ "$nname" = "${nmac//:/-}" ] && continue
            new_labels+=("󰂰  $nname   [$nmac]")
            new_macs+=("$nmac $nname")
        done < <(bluetoothctl devices | awk '/^Device/')

        if [ ${#new_labels[@]} -eq 0 ]; then
            notify "No new devices found"
            exit 0
        fi
        nidx=$(printf '%s\n' "${new_labels[@]}" | rofi -dmenu -i -format i -p "󰂰 Pair") || exit 0
        [ -z "$nidx" ] && exit 0
        read -r nmac nname <<<"${new_macs[$nidx]}"
        notify "Pairing with $nname…"
        if timeout 30 bluetoothctl pair "$nmac" | grep -q "Pairing successful"; then
            bluetoothctl trust "$nmac" >/dev/null
            if timeout 20 bluetoothctl connect "$nmac" | grep -q "Connection successful"; then
                notify "Paired and connected: $nname"
            else
                notify "Paired $nname, but could not connect yet"
            fi
        else
            notify "Pairing with $nname failed. If it asks for a PIN, use Bluetooth settings (right-click)."
        fi
        ;;
esac
