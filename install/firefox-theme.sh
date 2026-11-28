#!/bin/bash
# Firefox add-ons can't be installed from the command line, so open the
# Minimalist Tokyo Night page and let the user click "Add to Firefox".
set -euo pipefail

URL="https://addons.mozilla.org/en-US/firefox/addon/minimalist-tokyo-night/"

echo "  Minimalist Tokyo Night (Firefox theme):"
echo "    $URL"

if command -v firefox >/dev/null && [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
    read -rp "  Open it in Firefox now? [Y/n] " reply
    if [[ "${reply:-y}" =~ ^[Yy] ]]; then
        setsid -f firefox "$URL" >/dev/null 2>&1
        echo "  Click \"Add to Firefox\" on the page that opens."
    fi
else
    echo "  Open that link in Firefox and click \"Add to Firefox\"."
fi
