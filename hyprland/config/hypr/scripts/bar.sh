#!/bin/bash
# Keep waybar alive: restart it if it crashes, logging each crash.
# (A glibmm crash once killed the bar silently; see docs/troubleshooting.md.)
log="$HOME/.cache/waybar-crashes.log"
while true; do
    start=$(date +%s)
    waybar
    code=$?
    [ "$code" -eq 0 ] && exit 0            # clean exit (e.g. SIGTERM at logout)
    echo "$(date '+%F %T') waybar exited with $code" >>"$log"
    # Crash loop guard: if it dies within 3s, back off.
    [ $(( $(date +%s) - start )) -lt 3 ] && sleep 5
    sleep 1
done
