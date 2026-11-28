#!/bin/bash
# Install the Tokyo Night theme (tcmmichaelb139/obsidian-tokyonight) into an
# Obsidian vault and make it the active theme. Pinned to a release.
# Obsidian must be closed (it rewrites appearance.json on exit).
set -euo pipefail

VERSION="1.1.8"
BASE="https://github.com/tcmmichaelb139/obsidian-tokyonight/releases/download/$VERSION"
OBSIDIAN_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/obsidian/obsidian.json"

if pgrep -x obsidian >/dev/null; then
    echo "  Obsidian is running. Close it and re-run this step (it would overwrite the setting)."
    exit 1
fi

if [[ ! -f "$OBSIDIAN_CFG" ]]; then
    echo "  No Obsidian config yet. Open Obsidian once, create/open a vault, close it, then re-run."
    exit 1
fi

mapfile -t VAULTS < <(python3 -I - "$OBSIDIAN_CFG" <<'PY'
import json, sys
for v in json.load(open(sys.argv[1])).get("vaults", {}).values():
    print(v["path"])
PY
)

if [[ ${#VAULTS[@]} -eq 0 ]]; then
    echo "  No vaults found in $OBSIDIAN_CFG."
    exit 1
elif [[ ${#VAULTS[@]} -eq 1 ]]; then
    VAULT="${VAULTS[0]}"
else
    echo "  Vaults:"
    for i in "${!VAULTS[@]}"; do echo "    $((i+1))) ${VAULTS[$i]}"; done
    read -rp "  Which vault? [1] " pick
    VAULT="${VAULTS[$(( ${pick:-1} - 1 ))]}"
fi
[[ -d "$VAULT/.obsidian" ]] || { echo "  $VAULT has no .obsidian folder; open it in Obsidian once first."; exit 1; }

DEST="$VAULT/.obsidian/themes/Tokyo Night"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
curl -fsSL "$BASE/theme.css"     -o "$TMP/theme.css"
curl -fsSL "$BASE/manifest.json" -o "$TMP/manifest.json"
mkdir -p "$DEST"
cp "$TMP/theme.css" "$TMP/manifest.json" "$DEST/"

APPEARANCE="$VAULT/.obsidian/appearance.json"
[[ -f "$APPEARANCE" && ! -e "$APPEARANCE.bak-pre-tokyonight" ]] && cp "$APPEARANCE" "$APPEARANCE.bak-pre-tokyonight" || true
python3 -I - "$APPEARANCE" <<'PY'
import json, os, sys
p = sys.argv[1]
d = json.load(open(p)) if os.path.exists(p) else {}
d["cssTheme"] = "Tokyo Night"
json.dump(d, open(p, "w"), indent=2)
PY

echo "  Installed Tokyo Night $VERSION into $VAULT and set it active."
echo "  Your previous theme is still installed; a custom accent color in"
echo "  Settings > Appearance overrides the theme's accent (reset it to use the theme's)."
