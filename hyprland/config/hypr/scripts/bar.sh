#!/bin/bash
# Keep waybar alive: restart it if it crashes, logging each crash.
# (A glibmm crash once killed the bar silently; see docs/troubleshooting.md.)
#
# Two guards keep this supervisor from outliving its session. Without them, a
# compositor crash at logout leaves the old loop running; it restarts waybar
# until the *next* Hyprland appears, then adds a second bar with a stale
# environment (see docs/troubleshooting.md #15).
#   1. Single instance: a lock held by the supervisor only (waybar gets fd 9
#      closed, so a leftover bar cannot keep the lock after we die).
#   2. Session bound: stop when *our* compositor (our instance signature) is
#      gone, even if a new Hyprland has taken over the same wayland-1 socket.
log="$HOME/.cache/waybar-crashes.log"
lock="${XDG_RUNTIME_DIR:-/tmp}/waybar-supervisor.lock"

exec 9>"$lock"
flock -n 9 || exit 0

compositor_alive() { hyprctl version >/dev/null 2>&1; }

while compositor_alive; do
    start=$(date +%s)
    waybar 9>&-
    code=$?
    # Clean exit, or SIGTERM / SIGINT (logout, `pkill waybar`): do not restart.
    case "$code" in 0|130|143) exit 0 ;; esac
    compositor_alive || exit 0             # waybar died because the session did
    echo "$(date '+%F %T') waybar exited with $code" >>"$log"
    # Crash loop guard: if it dies within 3s, back off.
    [ $(( $(date +%s) - start )) -lt 3 ] && sleep 5
    sleep 1
done
