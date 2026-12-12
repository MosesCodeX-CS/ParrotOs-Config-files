#!/usr/bin/env bash
# Polybar battery module.
#   battery.sh          one line for the bar (colour by level, time left/to full)
#                       + warnings at 20/10/5% while discharging: notification + sound,
#                         and a centre-screen rofi box at 10% and 5%
#   battery.sh --info   notification with health, cycles, power draw
# Override for testing: BATTERY=BAT0, BAT_SYS=/some/fake/dir

BAT="${BATTERY:-BAT1}"
SYS="${BAT_SYS:-/sys/class/power_supply/$BAT}"
STATE="${XDG_RUNTIME_DIR:-/tmp}/polybar-battery-$BAT.warned"

GREEN="#9ece6a" YELLOW="#e0af68" ORANGE="#ff9e64" RED="#f7768e" CYAN="#7dcfff" DIM="#565f89"

rd() { cat "$SYS/$1" 2>/dev/null; }

[ -r "$SYS/capacity" ] || { echo "%{F$DIM}$(printf '\Uf0091')%{F-}"; exit 0; }

cap=$(rd capacity)
status=$(rd status)

# energy (µWh / µW); fall back to charge (µAh / µA) on batteries without energy_*
now=$(rd energy_now)  full=$(rd energy_full)  design=$(rd energy_full_design)  rate=$(rd power_now)
unit="Wh"
if [ -z "$now" ]; then
  now=$(rd charge_now) full=$(rd charge_full) design=$(rd charge_full_design) rate=$(rd current_now)
  unit="Ah"
fi
rate=${rate#-}   # some drivers report a negative rate while discharging

# minutes -> H:MM
hm() { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }

time_left=""
if [ -n "$rate" ] && [ "$rate" -gt 0 ] 2>/dev/null; then
  case "$status" in
    Discharging) time_left=$(hm $((now * 60 / rate))) ;;
    Charging)    time_left=$(hm $(((full - now) * 60 / rate))) ;;
  esac
fi

# ---------- --info: details notification ----------
if [ "${1:-}" = "--info" ]; then
  fmt() { awk -v v="$1" 'BEGIN { printf "%.1f", v / 1000000 }'; }
  health="?"
  [ -n "$design" ] && [ "$design" -gt 0 ] && health=$((full * 100 / design))
  body="Status:  $status  ($cap%)"
  [ -n "$time_left" ] && body+=$'\n'"Time:    $time_left $([ "$status" = Charging ] && echo 'to full' || echo 'left')"
  if [ "$unit" = "Wh" ]; then
    body+=$'\n'"Power:   $(fmt "${rate:-0}") W"
  fi
  body+=$'\n'"Stored:  $(fmt "$now") / $(fmt "$full") $unit"
  body+=$'\n'"Health:  $health%  (design $(fmt "$design") $unit)"
  body+=$'\n'"Cycles:  $(rd cycle_count)"
  notify-send -a battery -i battery -r 91001 "Battery $BAT" "$body"
  exit 0
fi

# ---------- low battery warnings (once per threshold per discharge) ----------
if [ "$status" = "Discharging" ]; then
  warned=$(cat "$STATE" 2>/dev/null)
  warned=${warned:-101}
  for t in 5 10 20; do
    if [ "$cap" -le "$t" ] && [ "$warned" -gt "$t" ]; then
      urgency=normal; [ "$t" -le 10 ] && urgency=critical
      notify-send -a battery -u "$urgency" -i battery-caution -r 91002 \
        "Battery low: $cap%" "${time_left:+About $time_left left. }Plug in the charger."
      echo "$t" > "$STATE"
      # alert sound (silent if the output is muted)
      sound=/usr/share/sounds/freedesktop/stereo/dialog-warning.oga
      [ "$t" -le 10 ] && sound=/usr/share/sounds/freedesktop/stereo/dialog-error.oga
      command -v paplay >/dev/null && setsid -f paplay "$sound" >/dev/null 2>&1
      # 10% and 5%: centre-screen box on top of everything, until Enter/Esc
      if [ "$t" -le 10 ] && command -v rofi >/dev/null && ! pgrep -f 'rofi -e Battery' >/dev/null; then
        if [ "$t" -le 5 ]; then
          msg="Battery $cap%: the laptop will save and sleep at 2%. Plug in now."
        else
          msg="Battery $cap%${time_left:+, about $time_left left}. Plug in the charger."
        fi
        setsid -f rofi -e "$msg" -theme-str \
          'window { border: 3px; border-color: #f7768e; border-radius: 10px; width: 640px; height: 90px; background-color: #1a1b26; }
           mainbox { children: [ textbox ]; background-color: #1a1b26; }
           textbox { text-color: #f7768e; font: "JetBrainsMono Nerd Font Bold 14"; padding: 16px; horizontal-align: 0.5; background-color: #1a1b26; }' \
          >/dev/null 2>&1
      fi
      break
    fi
  done
else
  rm -f "$STATE"
fi

# ---------- bar output ----------
ramp=(f007a f007b f007c f007d f007e f007f f0080 f0081 f0082 f0079)
chrg=(f089c f0086 f0087 f0088 f089d f0089 f089e f008a f008b f0085)
i=$((cap / 10)); [ "$i" -gt 9 ] && i=9

if   [ "$cap" -gt 50 ]; then color=$GREEN
elif [ "$cap" -gt 20 ]; then color=$YELLOW
elif [ "$cap" -gt 10 ]; then color=$ORANGE
else                         color=$RED
fi

case "$status" in
  Charging)
    icon=$(printf "\\U${chrg[$i]}")
    text="$cap%${time_left:+ ↑$time_left}"
    color=$CYAN ;;
  Discharging)
    icon=$(printf "\\U${ramp[$i]}")
    [ "$cap" -le 10 ] && icon=$(printf '\Uf0083')
    text="$cap%${time_left:+ $time_left}"
    # blink at 10% or less: alternate colour on each poll
    if [ "$cap" -le 10 ] && [ $(( $(date +%s) / 2 % 2 )) -eq 0 ]; then color=$DIM; fi ;;
  Full)
    icon=$(printf '\Uf0079'); text="$cap%"; color=$GREEN ;;
  *)  # "Not charging": on AC, held by a charge threshold
    icon=$(printf '\Uf06a5'); text="$cap%" ;;
esac

echo "%{F$color}$icon $text%{F-}"
