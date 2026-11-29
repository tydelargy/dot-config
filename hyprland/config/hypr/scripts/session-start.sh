#!/bin/bash
# Run once at login (exec-once). Gets the systemd side of the session healthy.
#
# The user's systemd manager outlives Hyprland, so a compositor crash at logout
# (docs/troubleshooting.md #9) leaves wayland-dependent units in "failed" and the
# long-lived xdg-desktop-portal pointing at a dead backend. GTK/Qt apps ask that
# portal for settings at startup, so they stall ~25 s per call on its timeout
# (incident #16). Clear the failures and restart the portal stack in order.
log="$HOME/.cache/session-start.log"
{
    echo "== $(date '+%F %T') session-start"
    dbus-update-activation-environment --systemd \
        WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE
    systemctl --user reset-failed
    # Backends first, frontend last, so it finds them already on the bus.
    systemctl --user restart xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    systemctl --user restart xdg-desktop-portal
    systemctl --user start hyprpolkitagent
    systemctl --user --no-pager --no-legend list-units 'xdg-desktop-portal*' hyprpolkitagent.service
} >>"$log" 2>&1
