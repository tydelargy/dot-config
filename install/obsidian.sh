#!/bin/bash
# Install (or update to) a pinned Obsidian release from the official .deb.
# Pinned because some plugins need a minimum app version (Templater and Dragger
# need 1.13.0+).
set -euo pipefail

VERSION="1.15.1"

installed="$(dpkg-query -W -f='${Version}' obsidian 2>/dev/null || true)"
if [[ "$installed" == "$VERSION" ]]; then
    echo "Obsidian $VERSION already installed"
    exit 0
fi
[[ -n "$installed" ]] && echo "Updating Obsidian $installed -> $VERSION"

if pgrep -x obsidian >/dev/null; then
    echo "  Obsidian is running. Close it first, then re-run this step."
    exit 1
fi

echo "Fetching obsidian $VERSION"
DEB_URL="https://github.com/obsidianmd/obsidian-releases/releases/download/v$VERSION/obsidian_${VERSION}_amd64.deb"

TMP=$(mktemp --suffix=.deb)
trap 'rm -f "$TMP"' EXIT
curl -fsSL "$DEB_URL" -o "$TMP"
sudo dpkg -i "$TMP"

echo "Obsidian $VERSION installed. Open it once, then quit. Vaults set themselves up:"
echo "clone each vault repo where you want it and run its ./setup.sh."
echo "Then run obsidian-plugins.sh for the shared plugin set."
