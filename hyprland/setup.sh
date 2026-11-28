#!/bin/bash
# Per-machine Hyprland setup and health check. See docs/troubleshooting.md.
#
#   setup.sh           detect hardware quirks, offer fixes (asks first)
#   setup.sh --yes     same, but accept every offered fix
#   setup.sh --check   read-only health check ("hypr-doctor"), changes nothing
#
# Run after install.sh (or link.sh). On a normal
# single-GPU machine it detects nothing and changes nothing.
#
# Safety rules (each one is an incident in docs/troubleshooting.md):
#   - never write a path containing ':' into AQ_DRM_DEVICES (#8b)
#   - never force cursor:no_hardware_cursors
#   - never use misc:disable_hyprland_guiutils_check
#   - never run grim without -o/-g
set -uo pipefail

MODE=setup
ASSUME_YES=0
for a in "$@"; do
    case "$a" in
        --check) MODE=check ;;
        --yes|-y) ASSUME_YES=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

HYPR="$HOME/.config/hypr"
MONITORS="$HYPR/monitors.conf"
LOCAL="$HYPR/local.conf"
GPU_LINK="$HYPR/gpu-primary"

FAILS=0
ok()   { printf '  \033[32mok\033[0m    %s\n' "$*"; }
warn() { printf '  \033[33mwarn\033[0m  %s\n' "$*"; }
bad()  { printf '  \033[31mFAIL\033[0m  %s\n' "$*"; FAILS=$((FAILS+1)); }
info() { printf '  ..    %s\n' "$*"; }

confirm() {
    [ "$MODE" = check ] && return 1
    [ "$ASSUME_YES" = 1 ] && return 0
    local ans
    read -r -p "  $1 [y/N] " ans
    [[ "$ans" =~ ^[Yy] ]]
}

# --- Detection ---------------------------------------------------------
# DRM cards: "cardN|driver|pci-address"
declare -a CARDS=()
for c in /sys/class/drm/card[0-9]*; do
    [[ "$c" =~ card[0-9]+$ ]] || continue
    dev="$c/device"
    [ -e "$dev" ] || continue
    drv=$(basename "$(readlink -f "$dev/driver" 2>/dev/null)")
    pci=$(basename "$(readlink -f "$dev")")
    CARDS+=("$(basename "$c")|$drv|$pci")
done

BMC_CARDS=()   # ASPEED (and similar) server-board video: a real GPU you never want
REAL_CARDS=()
for e in "${CARDS[@]}"; do
    IFS='|' read -r name drv pci <<<"$e"
    case "$drv" in
        ast|mgag200|nouveau_bmc) BMC_CARDS+=("$e") ;;
        *) REAL_CARDS+=("$e") ;;
    esac
done

echo "== GPUs"
if [ ${#CARDS[@]} -eq 0 ]; then
    warn "no DRM cards found (running over SSH or in a container?)"
fi
for e in "${CARDS[@]}"; do
    IFS='|' read -r name drv pci <<<"$e"
    info "$name  driver=$drv  pci=$pci"
done

# --- Phantom outputs ---------------------------------------------------
# Connectors on a BMC card report "connected" but never answer, which hangs
# grim and can wedge hyprlock (incidents #3/#4).
PHANTOMS=()
for e in "${BMC_CARDS[@]}"; do
    IFS='|' read -r name drv pci <<<"$e"
    for conn in /sys/class/drm/"$name"-*; do
        [ -e "$conn/status" ] || continue
        out="${conn##*/$name-}"
        PHANTOMS+=("$out")
    done
done

echo "== Phantom outputs"
if [ ${#PHANTOMS[@]} -eq 0 ]; then
    ok "none (no BMC video device)"
else
    for out in "${PHANTOMS[@]}"; do
        if [ -f "$MONITORS" ] && grep -Eq "^[[:space:]]*monitor[[:space:]]*=[[:space:]]*$out[[:space:]]*,[[:space:]]*disable" "$MONITORS"; then
            ok "$out is disabled in monitors.conf"
        else
            warn "$out is a BMC output and is not disabled"
            if confirm "Append 'monitor = $out, disable' to $MONITORS?"; then
                mkdir -p "$HYPR"
                printf 'monitor = %s, disable\n' "$out" >>"$MONITORS"
                ok "disabled $out (takes effect on next Hyprland reload)"
            fi
        fi
    done
fi

# --- Primary GPU -------------------------------------------------------
echo "== Primary GPU"
if [ ${#BMC_CARDS[@]} -eq 0 ]; then
    ok "single-vendor setup, nothing to restrict"
elif [ ${#REAL_CARDS[@]} -ne 1 ]; then
    warn "${#REAL_CARDS[@]} non-BMC GPUs; not choosing automatically. Set AQ_DRM_DEVICES by hand (see local.conf.example)"
else
    IFS='|' read -r name drv pci <<<"${REAL_CARDS[0]}"
    target="/dev/dri/by-path/pci-$pci-card"
    info "real GPU: $name ($drv) at $pci"
    if [ ! -e "$target" ]; then
        bad "$target does not exist; cannot build the gpu-primary link"
    else
        if [ -L "$GPU_LINK" ] && [ "$(readlink -f "$GPU_LINK")" = "$(readlink -f "$target")" ]; then
            ok "gpu-primary -> $(readlink -f "$GPU_LINK")"
        else
            warn "gpu-primary link missing or wrong"
            if confirm "Link $GPU_LINK -> $target ?"; then
                mkdir -p "$HYPR"
                ln -sfn "$target" "$GPU_LINK"
                ok "linked"
            fi
        fi
        # The env value must be the colon-free symlink, never $target itself.
        if [ -f "$LOCAL" ] && grep -Eq '^[[:space:]]*env[[:space:]]*=[[:space:]]*AQ_DRM_DEVICES,' "$LOCAL"; then
            val=$(grep -E '^[[:space:]]*env[[:space:]]*=[[:space:]]*AQ_DRM_DEVICES,' "$LOCAL" | tail -1 | sed 's/^[^,]*,//')
            case "$val" in
                *:*) bad "AQ_DRM_DEVICES in local.conf contains ':' ($val). Hyprland will CRASH ON LOGIN. Use $GPU_LINK" ;;
                *)   ok "AQ_DRM_DEVICES set in local.conf ($val)" ;;
            esac
        else
            warn "AQ_DRM_DEVICES not set in local.conf"
            if confirm "Add 'env = AQ_DRM_DEVICES,$GPU_LINK' to $LOCAL?"; then
                cat <<EOF
  If Hyprland then fails to start: at the GDM login choose "Ubuntu", then
  remove the AQ_DRM_DEVICES line from $LOCAL. See docs/troubleshooting.md (Recovery).
EOF
                mkdir -p "$HYPR"
                printf 'env = AQ_DRM_DEVICES,%s\n' "$GPU_LINK" >>"$LOCAL"
                ok "added (takes effect on next login)"
            fi
        fi
    fi
fi

# --- Dependencies ------------------------------------------------------
echo "== Binaries"
for b in Hyprland hyprctl hyprpaper hyprlock hypridle waybar fuzzel mako \
         hyprland-dialog wl-paste cliphist grim slurp swappy jq playerctl \
         brightnessctl ghostty; do
    if command -v "$b" >/dev/null 2>&1; then
        ok "$b"
    elif [ "$b" = hyprland-dialog ]; then
        bad "hyprland-dialog missing (apt: hyprland-qtutils). Do NOT silence the guiutils check"
    else
        warn "$b not found"
    fi
done

echo "== Cursor theme"
CURSOR_THEME=Bibata-Modern-Classic
CURSOR_SIZE=24
if [ -d "/usr/share/icons/$CURSOR_THEME" ]; then ok "$CURSOR_THEME installed"
else warn "$CURSOR_THEME missing (apt: bibata-cursor-theme; run install.sh)"; fi
if grep -q "XCURSOR_THEME,$CURSOR_THEME" "$HYPR/hyprland.conf" 2>/dev/null; then
    ok "hyprland.conf sets XCURSOR/HYPRCURSOR to $CURSOR_THEME"
else
    warn "hyprland.conf does not set the cursor env (re-link with link.sh?)"
fi
if grep -Eq 'no_hardware_cursors[[:space:]]*=[[:space:]]*(true|1|yes|on)' "$HYPR/hyprland.conf" "$LOCAL" 2>/dev/null; then
    bad "cursor:no_hardware_cursors is forced on; this caused the ghost cursor (docs/troubleshooting.md #5)"
fi
if command -v gsettings >/dev/null; then
    cur=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'")
    if [ "$cur" = "$CURSOR_THEME" ]; then ok "GTK cursor-theme is $cur"
    else
        warn "GTK cursor-theme is '$cur'"
        if [ -d "/usr/share/icons/$CURSOR_THEME" ] && confirm "Set GTK cursor theme to $CURSOR_THEME ($CURSOR_SIZE)?"; then
            gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME"
            gsettings set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE"
            [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl setcursor "$CURSOR_THEME" "$CURSOR_SIZE" >/dev/null
            ok "applied"
        fi
    fi
fi

echo "== Theme"
[ -f "$HOME/.config/gtk-4.0/gtk.css" ] && ok "GTK4 Tokyo Night stylesheet linked" \
    || warn "~/.config/gtk-4.0/gtk.css missing (run link.sh)"
if ls /usr/lib/*/qt6/plugins/platformthemes/libqgtk3.so >/dev/null 2>&1; then ok "Qt follows GTK (qt6-gtk-platformtheme)"
else warn "qt6-gtk-platformtheme missing; Qt apps (hyprland-dialog) will not match (run install.sh)"; fi

echo "== Tray"
# nm-applet duplicates the waybar network module (and showed a dead icon).
if pgrep -x nm-applet >/dev/null; then
    warn "nm-applet is running; it duplicates the waybar network module"
    confirm "Stop nm-applet?" && pkill -x nm-applet && ok "stopped"
elif grep -q 'nm-applet' "$HYPR/hyprland.conf" 2>/dev/null; then
    warn "hyprland.conf still autostarts nm-applet"
else
    ok "no nm-applet"
fi

# --- Validation (needs no running session for the first two) -----------
echo "== Config"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; then
    errs=$(hyprctl configerrors 2>/dev/null)
    if [ -z "$errs" ] || [ "$errs" = "no errors" ]; then ok "hyprctl configerrors: clean"
    else bad "config errors:"; echo "$errs" | sed 's/^/        /'; fi
    info "outputs:"; hyprctl monitors 2>/dev/null | rg '^Monitor' | sed 's/^/        /'
else
    info "not inside a Hyprland session; skipping live config/monitor checks"
fi

echo "== Services (must each be running exactly once)"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    for p in hypridle hyprpaper waybar mako; do
        n=$(pgrep -xc "$p" || true)
        if [ "$n" = 1 ]; then ok "$p"; else warn "$p running $n times"; fi
    done
    if pgrep -f hyprpolkitagent >/dev/null; then ok "hyprpolkitagent"; else warn "hyprpolkitagent not running"; fi
else
    info "skipped (no session)"
fi

echo "== Crashes"
newest=$(ls -t "$HOME"/.cache/hyprland/hyprlandCrashReport*.txt 2>/dev/null | head -1)
if [ -z "$newest" ]; then
    ok "no crash reports"
else
    crash_t=$(stat -c %Y "$newest")
    hpid=$(pgrep -xo Hyprland || true)
    if [ -n "$hpid" ]; then
        # Only a crash NEWER than the running session matters; older ones were
        # already survived (a later login worked).
        start_t=$(date -d "$(ps -o lstart= -p "$hpid")" +%s)
        if [ "$crash_t" -gt "$start_t" ]; then bad "crash report newer than this session: $newest"
        else ok "newest crash report predates this session ($(date -d @"$crash_t" '+%F %T')): $newest"; fi
    else
        warn "no running Hyprland; newest crash report is $(date -d @"$crash_t" '+%F %T'): $newest"
    fi
fi
if command -v journalctl >/dev/null && journalctl --since "1 day ago" 2>/dev/null | grep -qi 'segfault.*libaquamarine'; then
    bad "libaquamarine segfault in the last day (open question #1 in docs/troubleshooting.md)"
fi
failed=$(systemctl --user --failed --no-legend 2>/dev/null | awk '{print $2}' | tr '\n' ' ')
if [ -n "$failed" ]; then
    warn "failed user units: $failed"
    confirm "Run 'systemctl --user reset-failed'?" && systemctl --user reset-failed && ok "reset"
fi

echo
if [ "$FAILS" -eq 0 ]; then echo "No failures."; else echo "$FAILS failure(s)."; fi
exit $(( FAILS > 0 ))
