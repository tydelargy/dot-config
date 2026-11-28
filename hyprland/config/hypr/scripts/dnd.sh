#!/bin/bash
# Waybar do-not-disturb toggle for mako. No arg: print state. "toggle": flip it.
if [ "${1:-}" = toggle ]; then
    makoctl mode -t do-not-disturb >/dev/null
    pkill -RTMIN+8 waybar
    exit 0
fi
if makoctl mode | grep -qx do-not-disturb; then
    printf '{"text":"\\uf1f6","class":"dnd","tooltip":"Do not disturb: on"}\n'
else
    printf '{"text":"\\uf0f3","tooltip":"Notifications on"}\n'
fi
