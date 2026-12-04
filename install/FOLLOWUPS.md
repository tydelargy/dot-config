# Install follow-ups

Issues found running `install.sh` on the laptop (Ubuntu 26.04, 2026-12-03).
Goal: a fresh `install.sh` run should be clean and repeatable on any machine.

## 0. `oh-my-zsh.sh` fails on `omz version`

```
oh-my-zsh.sh: line 11: omz: command not found
✗ Oh My Zsh failed (continuing)
```

`omz` is a zsh function loaded by `oh-my-zsh.sh` inside an interactive zsh. The
script runs under bash, so it never exists. The install/upgrade itself worked.

- [ ] Replace the check with something bash can run, e.g.
      `git -C "$HOME/.oh-my-zsh" log -1 --format='%h %cd'`, or `zsh -ic 'omz version'`.

## 1. Rust toolchain must come before cargo-built tools

`jj.sh` and `gitui.sh` run `cargo install`, but `rustup.sh` is last in the
Development group, so on a fresh machine they fail.

- [ ] Move `rustup.sh` to the top of Development (right after Precursor), before `jj.sh` / `gitui.sh`.
- [ ] Have `jj.sh` / `gitui.sh` `source "$HOME/.cargo/env"` so they work in the
      same run that installed rustup (PATH is not refreshed mid-script).
- [ ] Consider adding `cargo-nextest` (CLAUDE.md prefers it; not installed here).

## 2. `pavucontrol.sh` assumes a kernel extras package

```
Error: Unable to locate package linux-modules-extra-7.0.0-44-generic
```

The `linux-modules-extra-$(uname -r)` line came from the big rig's audio fixes.
That package does not exist for this kernel on 26.04. The script also has no
`set -euo pipefail` and no `-y`, unlike the others.

- [ ] Drop the line, or only install it if `apt-cache show` finds it (and note why it was needed).
- [ ] Add `set -euo pipefail` and `-y`.

## 3. `tk.sh` fails on `tk --version` outside a ticket repo

```
Error: no .tickets directory found (searched parent directories)
✗ tk (ticket tracking) failed (continuing)
```

The install succeeded; the verify step needs a `.tickets` dir. Tickets are
per-repo, so no global `TICKETS_DIR` should be set.

- [ ] Verify with `command -v tk` (or `tk help`) instead of `tk --version`.

## 4. Obsidian theme/plugins fail before Obsidian has been opened

`obsidian-theme.sh` and `obsidian-plugins.sh` need a vault registered in
`~/.config/obsidian/obsidian.json`, which only exists after first launch. On a
fresh machine they always fail.

- [ ] Make them skip (exit 0 with a clear "open Obsidian, add a vault, then run X" message)
      instead of reporting failure.
- [ ] Or move them out of `install.sh` into a documented post-first-launch step.

## 5. Docs drift

- [ ] README says `nvim.sh` uses the neovim PPA; it installs a pinned v0.11.6 AppImage.
- [ ] README install groups omit jj, meld, gitui, gh, tk, avahi, obsidian, spotify, gimp, etc.

## 6. Laptop / hybrid GPU (for Hyprland)

The laptop is AMD iGPU (drives eDP-1, HDMI) + NVIDIA RTX 3070 Mobile (drives DP-1/2).
`hyprland/setup.sh` only handles server-board BMC chips and reports nothing to do here.

Done by hand on the laptop (2026-12-03): `~/.config/hypr/gpu-igpu` and `gpu-dgpu`
symlinks, and `env = AQ_DRM_DEVICES,<igpu>:<dgpu>` in `local.conf`.

- [ ] Teach `setup.sh` to detect hybrid iGPU+dGPU and do the above (iGPU first).
- [x] Document the hybrid ordering in `local.conf.example` and `hyprland/README.md`.
- [x] Waybar `custom/gpu` no longer runs `nvidia-smi` while the dGPU is runtime-suspended.
- [ ] Two NVIDIA driver metapackages installed (`nvidia-driver-590-open` and `-595-open`); check if 590 is a leftover.
- [ ] After first login, decide whether to enable hypridle's screen-off listener on the laptop.
