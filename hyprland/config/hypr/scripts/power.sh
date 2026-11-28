#!/bin/bash
# Power menu via fuzzel. Destructive actions ask for confirmation.
set -euo pipefail

menu() { fuzzel --dmenu --prompt "$1  " --width 30 --lines "$2"; }

confirm() {
    [[ "$(printf 'No\nYes\n' | menu "$1?" 2)" == "Yes" ]]
}

choice="$(printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' | menu power 5)" || exit 0

case "$choice" in
    Lock)     pidof hyprlock || hyprlock ;;
    Suspend)  systemctl suspend ;;
    Logout)   confirm "Logout"   && hyprctl dispatch exit ;;
    Reboot)   confirm "Reboot"   && systemctl reboot ;;
    Shutdown) confirm "Shutdown" && systemctl poweroff ;;
esac
