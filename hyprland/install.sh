#!/bin/bash
# Hyprland desktop (optional; not run by the top-level install.sh).
# Installs packages, then links the configs. Afterwards run ./setup.sh to
# detect hardware quirks (multi-GPU, server BMC video) and ./setup.sh --check
# to verify. Choose "Hyprland" from the gear icon on the GDM login screen.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# hyprland-qtutils provides hyprland-dialog, which Hyprland 0.53 launches for
# its popups (Ubuntu 26.04 has no hyprland-guiutils; this is the packaged one).
sudo apt-get install -y \
    hyprland hyprland-qtutils hyprpaper hyprlock hypridle hyprpolkitagent \
    waybar fuzzel mako-notifier kitty \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    network-manager-gnome nwg-displays \
    brightnessctl playerctl grim slurp swappy wl-clipboard cliphist \
    libnotify-bin jq pulseaudio-utils btop nvtop pavucontrol hyprpicker wf-recorder qt6-gtk-platformtheme \
    fonts-jetbrains-mono fonts-font-awesome bibata-cursor-theme

"$HERE/link.sh"

cat <<MSG

Done. Next:
  $HERE/setup.sh          # detect multi-GPU / phantom-output quirks, offer fixes
  $HERE/setup.sh --check  # read-only health check
The default terminal is Ghostty; edit \$terminal in ~/.config/hypr/hyprland.conf
(kitty is installed as a fallback).
MSG
