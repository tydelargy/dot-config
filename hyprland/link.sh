#!/bin/bash
# Link the Hyprland configs from this folder into ~/.config.
# Existing real files are moved to <name>.bak first; existing symlinks are
# replaced. Per-machine files (monitors.conf, local.conf, wallpaper, mimeapps)
# are copied ONCE and never overwritten, so each machine keeps its own.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
C="$HERE/config"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"

link() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mv "$dst" "$dst.bak"
        echo "  backed up $dst -> $dst.bak"
    fi
    ln -sfn "$src" "$dst"
    echo "  linked $dst"
}

seed() {   # copy once, never overwrite
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    [[ -L "$dst" && ! -e "$dst" ]] && rm "$dst"   # dangling link from an older layout
    if [[ -e "$dst" ]]; then
        echo "  kept   $dst"
    else
        cp "$src" "$dst"
        echo "  seeded $dst"
    fi
}

echo "Linking Hyprland configs"
for f in hyprland.conf hypridle.conf hyprlock.conf hyprpaper.conf; do
    link "$C/hypr/$f" "$CFG/hypr/$f"
done
link "$C/hypr/scripts"           "$CFG/hypr/scripts"
link "$C/waybar/config.jsonc"    "$CFG/waybar/config.jsonc"
link "$C/waybar/style.css"       "$CFG/waybar/style.css"
link "$C/fuzzel/fuzzel.ini"      "$CFG/fuzzel/fuzzel.ini"
link "$C/icons/hicolor/scalable/status/status_icon_1.svg" \
     "$HOME/.local/share/icons/hicolor/scalable/status/status_icon_1.svg"
link "$C/gtk-4.0/gtk.css"        "$CFG/gtk-4.0/gtk.css"
link "$C/mako/config"            "$CFG/mako/config"
link "$C/xdg-desktop-portal/hyprland-portals.conf" \
     "$CFG/xdg-desktop-portal/hyprland-portals.conf"

echo "Seeding per-machine files"
seed "$C/hypr/monitors.conf.example" "$CFG/hypr/monitors.conf"
seed "$C/hypr/local.conf.example"    "$CFG/hypr/local.conf"
[[ -e "$CFG/hypr/workspaces.conf" ]] || : > "$CFG/hypr/workspaces.conf"
seed "$C/mimeapps.list"              "$CFG/mimeapps.list"
seed "$HERE/wallpapers/default.png"  "$HOME/Pictures/wallpapers/wallpaper.png"
