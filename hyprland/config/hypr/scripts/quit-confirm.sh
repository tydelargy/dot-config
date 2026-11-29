#!/bin/bash
# First half of Super+Q Q. Hyprland has no submap timeout, so show a hint and
# drop back to the normal keymap after 1 s if the second Q never comes.
notify-send -t 900 -u low -h string:x-canonical-private-synchronous:quit \
    "Close window?" "Press Q again"
sleep 1
[ "$(hyprctl submap)" = "quit" ] && hyprctl dispatch submap reset
exit 0
