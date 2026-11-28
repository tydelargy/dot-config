#!/bin/bash
# Clipboard history picker (cliphist + fuzzel).
set -euo pipefail
cliphist list | fuzzel --dmenu --prompt "clip  " --width 70 --lines 15 | cliphist decode | wl-copy
