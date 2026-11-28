#!/bin/bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

ok()     { echo -e "  ${GREEN}✓${NC} $1 → $2"; }
backup() { echo -e "  ${YELLOW}~${NC} Backed up existing $1 → $1.bak"; }

link() {
    local src="$1"
    local dst="$2"

    mkdir -p "$(dirname "$dst")"

    # If the target exists and is not already a symlink, back it up
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mv "$dst" "${dst}.bak"
        backup "$dst"
    fi

    ln -sfn "$src" "$dst"
    ok "$src" "$dst"
}

# Prompt for jj identity (and optional commit signing) and write
# ~/.config/jj/conf.d/identity.toml (never committed). jj loads config.toml plus
# every *.toml in ~/.config/jj/conf.d/; it does NOT read other files in ~/.config/jj/.
setup_jj_identity() {
    local dir="$HOME/.config/jj/conf.d"
    local identity_cfg="$dir/identity.toml"
    local legacy="$HOME/.config/jj/identity.toml"   # old location jj never read
    local current_name="" current_email="" current_key=""
    mkdir -p "$dir"

    if [[ ! -f "$identity_cfg" && -f "$legacy" ]]; then
        mv "$legacy" "$identity_cfg"
        echo -e "  ${YELLOW}=${NC} moved $legacy -> $identity_cfg"
    fi

    if [[ -f "$identity_cfg" ]]; then
        current_name="$(grep '^name'  "$identity_cfg" | cut -d'"' -f2 || true)"
        current_email="$(grep '^email' "$identity_cfg" | cut -d'"' -f2 || true)"
        current_key="$(grep '^key'   "$identity_cfg" | cut -d'"' -f2 || true)"
        echo ""
        echo "  Current jj identity:"
        echo "    name:        ${current_name:-(unset)}"
        echo "    email:       ${current_email:-(unset)}"
        echo "    signing key: ${current_key:-(none)}"
        read -rp "  Update jj identity? [y/N] " update
        [[ "${update:-n}" =~ ^[Yy] ]] || return 0
    fi

    local name email key
    read -rp "  jj user.name:  " name
    read -rp "  jj user.email: " email
    read -rp "  SSH public key to sign commits with (blank = no signing): " key

    printf '[user]\nname = "%s"\nemail = "%s"\n' "$name" "$email" > "$identity_cfg"
    if [[ -n "$key" ]]; then
        printf '\n[signing]\nbackend = "ssh"\nkey = "%s"\nbehavior = "own"\n' "$key" >> "$identity_cfg"
    fi
    echo -e "  ${GREEN}✓${NC} Written $identity_cfg (not tracked by git)"
}

# Prompt for git identity and write ~/.gitconfig.local (never committed).
setup_git_identity() {
    local local_cfg="$HOME/.gitconfig.local"
    local current_name="" current_email=""

    if [[ -f "$local_cfg" ]]; then
        current_name="$(git config --file "$local_cfg" user.name 2>/dev/null || true)"
        current_email="$(git config --file "$local_cfg" user.email 2>/dev/null || true)"
        echo ""
        echo "  Current git identity:"
        echo "    name:  ${current_name:-(unset)}"
        echo "    email: ${current_email:-(unset)}"
        read -rp "  Update git identity? [y/N] " update
        [[ "${update:-n}" =~ ^[Yy] ]] || return 0
    fi

    local name email
    read -rp "  Git user.name:  " name
    read -rp "  Git user.email: " email

    printf '[user]\n\tname = %s\n\temail = %s\n' "$name" "$email" > "$local_cfg"
    echo -e "  ${GREEN}✓${NC} Written ~/.gitconfig.local (not tracked by git)"
}

echo ""
echo -e "${BOLD}Creating dot-config symlinks${NC}"
echo "=============================="

# Shell
link "$REPO/dot-zshrc"     "$HOME/.zshrc"
link "$REPO/dot-p10k.zsh"  "$HOME/.p10k.zsh"

# Git — dot-gitconfig includes ~/.gitconfig.local for identity
link "$REPO/dot-gitconfig"  "$HOME/.gitconfig"
echo ""
echo -e "  ${BOLD}Git identity${NC} (stored in ~/.gitconfig.local, never committed)"
setup_git_identity

# jj — config lives under ~/.config/jj/ (all *.toml files there are merged)
link "$REPO/dot-jj/config.toml"  "$HOME/.config/jj/config.toml"
echo ""
echo -e "  ${BOLD}jj identity${NC} (stored in ~/.config/jj/conf.d/identity.toml, never committed)"
setup_jj_identity

# Neovim
link "$REPO/dot-nvim" "$HOME/.config/nvim"

# Ghostty — config lives under ~/.config/ghostty/
link "$REPO/ghostty/config" "$HOME/.config/ghostty/config"

# Claude Code — link individual files so ~/.claude/ can still hold
# project history and other Claude-managed state
link "$REPO/dot-claude/CLAUDE.md"      "$HOME/.claude/CLAUDE.md"
link "$REPO/dot-claude/settings.json"  "$HOME/.claude/settings.json"

echo ""
echo -e "${BOLD}${GREEN}Done!${NC} Existing files were backed up with a .bak suffix."
echo ""
