#!/bin/bash
# Install the shared Obsidian plugin set into a vault and enable it. Plugins are
# pinned to releases and each manifest id is checked. Obsidian must be closed
# (it rewrites community-plugins.json on exit).
#
# Writes into the chosen vault's .obsidian/plugins/ and merges the ids into
# .obsidian/community-plugins.json. If that vault is a git repo, the JSON change
# is a tracked edit for you to commit; the plugin code itself should be ignored.
#
#   obsidian-plugins.sh            pick a vault from Obsidian's vault list
#   obsidian-plugins.sh /path      use this vault
set -euo pipefail

# id | github repo | pinned release tag
PLUGINS=(
    "templater-obsidian|silentvoid13/Templater|2.27.0"              # needs Obsidian 1.13.0+
    "longform|kevboh/longform|2.1.0"
    "typewriter-mode|davisriedel/obsidian-typewriter-mode|1.6.1"
    "obsidian-focus-mode|ryanpcmcquen/obsidian-focus-mode|1.12.0"
    "obsidian-excalidraw-plugin|zsviczian/obsidian-excalidraw-plugin|2.29.4"
    "dragger|Ariestar/obsidian-dragger|2.1.1"                       # needs Obsidian 1.13.0+
)

OBSIDIAN_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/obsidian/obsidian.json"

if pgrep -x obsidian >/dev/null; then
    echo "  Obsidian is running. Close it and re-run this step."
    exit 1
fi

if [[ $# -ge 1 ]]; then
    VAULT="$1"
else
    [[ -f "$OBSIDIAN_CFG" ]] || { echo "  No Obsidian config yet. Open Obsidian once, add a vault, close it, re-run."; exit 1; }
    mapfile -t VAULTS < <(python3 -I - "$OBSIDIAN_CFG" <<'PY'
import json, sys
for v in json.load(open(sys.argv[1])).get("vaults", {}).values():
    print(v["path"])
PY
)
    [[ ${#VAULTS[@]} -gt 0 ]] || { echo "  No vaults found in $OBSIDIAN_CFG."; exit 1; }
    if [[ ${#VAULTS[@]} -eq 1 ]]; then
        VAULT="${VAULTS[0]}"
    else
        echo "  Vaults:"
        for i in "${!VAULTS[@]}"; do echo "    $((i+1))) ${VAULTS[$i]}"; done
        read -rp "  Which vault? [1] " pick
        VAULT="${VAULTS[$(( ${pick:-1} - 1 ))]}"
    fi
fi
[[ -d "$VAULT/.obsidian" ]] || { echo "  $VAULT has no .obsidian folder; open it in Obsidian once first."; exit 1; }

# Refuse an Obsidian too old for the pinned plugins (Templater, Dragger need 1.13.0).
if command -v obsidian >/dev/null; then
    have="$(dpkg-query -W -f='${Version}' obsidian 2>/dev/null || true)"
    if [[ -n "$have" ]] && [[ "$(printf '%s\n1.13.0\n' "$have" | sort -V | head -1)" != "1.13.0" ]]; then
        echo "  Obsidian $have is older than 1.13.0 (needed by Templater and Dragger). Run obsidian.sh first."
        exit 1
    fi
fi

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ids=()

for entry in "${PLUGINS[@]}"; do
    entry="${entry%%#*}"; entry="${entry%"${entry##*[![:space:]]}"}"
    IFS='|' read -r id repo version <<<"$entry"
    base="https://github.com/$repo/releases/download/$version"
    dest="$VAULT/.obsidian/plugins/$id"
    mkdir -p "$TMP/$id" "$dest"
    curl -fsSL "$base/main.js"       -o "$TMP/$id/main.js"
    curl -fsSL "$base/manifest.json" -o "$TMP/$id/manifest.json"
    curl -fsSL "$base/styles.css"    -o "$TMP/$id/styles.css" || rm -f "$TMP/$id/styles.css"
    got="$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["id"])' "$TMP/$id/manifest.json")"
    [[ "$got" == "$id" ]] || { echo "  $repo $version has manifest id '$got', expected '$id'"; exit 1; }
    cp "$TMP/$id"/* "$dest/"
    ids+=("$id")
    echo "  $id $version"
done

python3 -I - "$VAULT/.obsidian/community-plugins.json" "${ids[@]}" <<'PY'
import json, os, sys
p, new = sys.argv[1], sys.argv[2:]
cur = json.load(open(p)) if os.path.exists(p) else []
for i in new:
    if i not in cur:
        cur.append(i)
json.dump(cur, open(p, "w"), indent=2)
open(p, "a").write("\n")
PY

echo "  Installed ${#ids[@]} plugins into $VAULT and enabled them."
echo "  First time in this vault: Settings > Community plugins > Turn on community plugins."
