#!/bin/bash
# Usage: screenshot.sh region|screen|window|annotate
# Saves to ~/Pictures/Screenshots, copies to the clipboard, and notifies.
#
# NOTE: never run a bare `grim` here. Some setups have a phantom output
# (e.g. VGA-1) that never answers, so a full-desktop capture hangs forever.
# Always capture a region or the focused monitor.
set -euo pipefail

dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

case "${1:-region}" in
    region)
        geom="$(slurp)" || exit 0
        grim -g "$geom" "$file"
        ;;
    screen)
        mon="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
        grim -o "$mon" "$file"
        ;;
    window)
        geom="$(hyprctl activewindow -j | jq -r 'select(.address != null) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')"
        [[ -n "$geom" ]] || exit 0
        grim -g "$geom" "$file"
        ;;
    annotate)
        geom="$(slurp)" || exit 0
        grim -g "$geom" - | swappy -f - -o "$file"
        [[ -f "$file" ]] || exit 0
        ;;
    *)
        echo "usage: $0 region|screen|window|annotate" >&2
        exit 1
        ;;
esac

wl-copy < "$file"
notify-send -i "$file" "Screenshot saved" "$(basename "$file")"
