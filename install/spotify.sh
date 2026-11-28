#!/bin/bash
# Spotify via the official snap (published by Spotify). Spotify's own apt
# repository is no longer maintained, so snap is the supported route on Ubuntu.
set -euo pipefail

if snap list spotify &>/dev/null; then
    echo "Spotify already installed; refreshing"
    sudo snap refresh spotify || true
else
    sudo snap install spotify
fi
