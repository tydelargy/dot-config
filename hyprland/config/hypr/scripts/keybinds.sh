#!/bin/bash
# Show Hyprland keybinds (those declared with bindd) in a fuzzel menu.
set -euo pipefail

mods() {
    local m=$1 out=""
    (( m & 64 )) && out+="Super+"
    (( m & 4 ))  && out+="Ctrl+"
    (( m & 8 ))  && out+="Alt+"
    (( m & 1 ))  && out+="Shift+"
    printf '%s' "$out"
}

{
    hyprctl binds -j \
        | jq -r '.[] | select(.has_description) | "\(.modmask)\t\(.key)\t\(.description)"' \
        | while IFS=$'\t' read -r m k d; do
            printf '%-24s %s\n' "$(mods "$m")$k" "$d"
        done
    printf '%-24s %s\n' "Super+1..9"           "Go to workspace"
    printf '%-24s %s\n' "Super+Shift+1..9"     "Move window to workspace"
    printf '%-24s %s\n' "Super+drag (left)"    "Move window"
    printf '%-24s %s\n' "Super+drag (right)"   "Resize window"
    printf '%-24s %s\n' "Print"                "Screenshot region to clipboard"
    printf '%-24s %s\n' "Volume/brightness/media keys" "Work as expected"
} | sort -f | fuzzel --dmenu --prompt "keys  " --width 60 --lines 20 >/dev/null || true
