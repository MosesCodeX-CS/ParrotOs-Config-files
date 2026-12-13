#!/usr/bin/env bash
# Emoji picker without the rofi-emoji plugin (Super+.).
# Lists emoji from the Unicode data file, search by name in rofi;
# the chosen emoji is copied to the clipboard and typed into the focused window.
# Needs: rofi, xclip, xdotool, unicode-data, fonts-noto-color-emoji (all from apt).

SRC=/usr/share/unicode/emoji/emoji-test.txt
LIST="${XDG_CACHE_HOME:-$HOME/.cache}/emoji-picker.txt"

if [ ! -r "$SRC" ]; then
  notify-send "Emoji picker" "Missing $SRC (package unicode-data)"
  exit 1
fi

# Build the list once: "😂 face with tears of joy" (skin-tone variants left out)
if [ ! -s "$LIST" ] || [ "$SRC" -nt "$LIST" ]; then
  mkdir -p "$(dirname "$LIST")"
  sed -nE '/skin tone/d; s/^[^#]+; fully-qualified +# ([^ ]+) E[0-9.]+ (.*)$/\1 \2/p' "$SRC" > "$LIST"
fi

win=$(bspc query -N -n focused.window 2>/dev/null)   # window to type into afterwards

# plain substring search, best match first (the global rofi config is fuzzy)
choice=$(rofi -dmenu -i -p "emoji" -no-custom -matching normal -sort -sorting-method fzf < "$LIST") || exit 0
emoji=${choice%% *}
[ -n "$emoji" ] || exit 0

printf '%s' "$emoji" | xclip -selection clipboard
# refocus the window you started from (bspwm id), then type it there
# (if typing fails in some app, the emoji is still on the clipboard: Ctrl+V)
[ -n "$win" ] && bspc node "$win" -f 2>/dev/null
sleep 0.15
xdotool type --clearmodifiers -- "$emoji"
