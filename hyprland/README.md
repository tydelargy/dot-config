# Hyprland desktop (optional)

A minimal-but-featured [Hyprland](https://hypr.land/) setup for Ubuntu 26.04:
Tokyo Night theme, a floating waybar, fuzzel launcher, mako notifications,
lock and idle handling, clipboard history, screenshots, and a keybind viewer.

This folder is **self-contained and optional**. The top-level `install.sh` and
`create-symlinks.sh` do not touch it. Nothing here is specific to one machine:
per-machine settings live in untracked files that are seeded from examples.

## Install

```bash
./install.sh          # apt packages, then link.sh
./setup.sh            # detect hardware quirks, offer fixes (asks first)
./setup.sh --check    # read-only health check, safe to run any time
```

Then pick **Hyprland** from the gear icon on the GDM login screen. The normal
GNOME session stays available as a fallback.

The default terminal is Ghostty (`$terminal` in `hyprland.conf`); kitty is
installed too if you would rather use that.

## Layout

```
install.sh        apt packages + link.sh
link.sh           symlink configs into ~/.config, seed per-machine files
setup.sh          hardware detection and health check
config/           mirrors ~/.config
  hypr/           hyprland, hypridle, hyprlock, hyprpaper, scripts/
  waybar/ fuzzel/ mako/ gtk-4.0/ icons/ xdg-desktop-portal/ mimeapps.list
wallpapers/       default.png (plain Tokyo Night background)
docs/troubleshooting.md   incident log, debugging, recovery
```

## Per-machine files (never overwritten)

`link.sh` copies these once and then leaves them alone:

| File | Purpose |
|---|---|
| `~/.config/hypr/monitors.conf` | Monitor layout. Edit by hand or with `nwg-displays` (`Super+Ctrl+D`). Seeded from `monitors.conf.example`. |
| `~/.config/hypr/local.conf` | Machine quirks, sourced last (GPU selection etc.). Seeded from `local.conf.example`. |
| `~/.config/hypr/workspaces.conf` | Optional workspace rules; also where `nwg-displays` writes. |
| `~/.config/mimeapps.list` | Default apps (Firefox, Nautilus). |
| `~/Pictures/wallpapers/wallpaper.png` | Wallpaper and lock screen image. Replace it with any picture. |

## Keybinds

`Super` is the modifier. **`Super+K` shows the full live list.**

| Keybind | Action |
|---|---|
| `Super+Return` / `D` / `E` | Terminal / launcher / files |
| `Super+Q` then `Q` / `Super+F` / `V` | Close (press Q twice within 1 s) / fullscreen / toggle floating |
| `Super+1..9` (`+Shift`) | Go to workspace (move window there) |
| `Super+L` | Lock screen |
| `Super+Esc` | Power menu |
| `Super+Shift+V` | Clipboard history |
| `Super+Shift+P` | Screenshot region (`Ctrl`: screen, `Alt`: window, `Ctrl+Shift`: annotate) |
| `Super+,` | GNOME Settings (its display panel does not work under Hyprland) |
| `Super+Ctrl+D` | Display settings (`nwg-displays`, writes `monitors.conf`) |

Hyprland and waybar reload on save. After editing waybar's `config.jsonc`,
run `pkill -SIGUSR2 waybar`.

## What `setup.sh` does

It detects, asks, and changes nothing on an ordinary single-GPU machine.

- Finds a server-board BMC video chip (ASPEED `ast`) and offers to disable its
  phantom output and restrict Hyprland to the real GPU (see below).
- Checks the cursor theme, the GTK cursor setting, and that `nm-applet` is not
  duplicating the waybar network module.
- `--check` also verifies required binaries, `hyprctl configerrors`, that each
  background service runs once, and that no crash report is newer than the
  running session.
- `--yes` accepts every offered fix.

## Theming

- **GTK4/libadwaita** (Nautilus, Text Editor, Loupe, Settings): Tokyo Night colors via
  CSS variables in `config/gtk-4.0/gtk.css`. (`@define-color` does nothing on libadwaita 1.9.)
- **GTK3** (pavucontrol, nm-connection-editor): Yaru-blue-dark, set at login. A GTK3
  color override was tried and dropped: Yaru styles inner widgets, so it only half-applied.
- **Qt** (`hyprland-dialog`): follows GTK through `qt6-gtk-platformtheme`.
- These apply in the GNOME fallback session too, since they are shared user settings.

## Gotchas

- **Never run a bare `grim`.** A phantom output never answers and hangs a
  full-desktop capture. Use `grim -o <monitor>` or a region. `screenshot.sh`
  already does.
- **Never force `cursor:no_hardware_cursors`.** It left a frozen ghost cursor
  on an NVIDIA machine.
- **Never use `misc:disable_hyprland_guiutils_check`.** The warning is real;
  `hyprland-qtutils` (installed by `install.sh`) provides what Hyprland wants.
- **`AQ_DRM_DEVICES` is colon-separated**, and PCI by-path names contain colons.
  Point it at a colon-free symlink (`setup.sh` does this) or Hyprland crashes
  on login.
- **Test `hyprlock` carefully** (keep a second TTY, `Ctrl+Alt+F3`, and unlock
  with `pkill -USR1 hyprlock`).
- `hypridle` locks after 30 minutes. Its screen-off step is commented out until
  it is tested on your hardware.

## Special section: server boards and multi-GPU machines

Most of the trouble documented in [`docs/troubleshooting.md`](docs/troubleshooting.md)
came from one rig, a workstation on a **server motherboard**. It is kept here as
a worked example, because other server boards and multi-GPU desktops are likely
to hit the same things.

**The rig:** NVIDIA RTX A6000 plus the board's ASPEED AST BMC video chip,
driving a 5120x2160 @ 180 Hz ultrawide on the NVIDIA card.

**What went wrong, and what fixed it:**

| Symptom | Cause | Fix |
|---|---|---|
| `grim` hangs; `hyprlock` could lock the session unrecoverably | The BMC chip exposes a `VGA-1` output that is always "connected" but never answers | `monitor = VGA-1, disable` in `monitors.conf`; screenshots use `-o`/`-g` |
| Slow login, then Hyprland failing to start | Hyprland probes both GPUs | `env = AQ_DRM_DEVICES,~/.config/hypr/gpu-primary` in `local.conf`, a symlink to the NVIDIA card |
| Hyprland crash on every login after the first fix attempt | `AQ_DRM_DEVICES` was given a path containing `:` | Use the colon-free symlink |
| Frozen second cursor | Not conclusively explained; forcing a software cursor made it worse | Leave the hardware cursor alone; `Ctrl+Alt+F3` then `Ctrl+Alt+F2` clears it |
| Segfault in `libaquamarine` on logout | Unconfirmed; may involve tearing down the BMC output | Open question; see the doc |

`setup.sh` automates the detection and the two config changes. If those are not
enough, the doc has an escalation ladder (kernel parameters, NVIDIA module
settings, blacklisting the `ast` driver, a newer Hyprland, and falling back to
GNOME).

**On a single-GPU desktop none of this applies**, and `setup.sh` will report
nothing to do. Hybrid laptops have their own section below.

## Special section: hybrid laptops (iGPU + NVIDIA)

**The rig:** a laptop with an AMD Radeon Vega iGPU (`amdgpu`, drives `eDP-1`
2560x1440 and `HDMI-A-1`) and an NVIDIA RTX 3070 Mobile (`nvidia` 595-open,
drives `DP-1`/`DP-2`). Ubuntu 26.04, Hyprland 0.53.3.

`setup.sh` does **not** handle this yet (it only knows BMC chips and reports
"nothing to restrict"). Set it up by hand before the first Hyprland login:

1. Check prerequisites: `nvidia_drm modeset=1` (Ubuntu's driver package sets it
   in `/etc/modprobe.d/`), `libnvidia-egl-wayland1` installed, and
   `nvidia-suspend`/`nvidia-resume` services enabled.
2. Create colon-free links to both cards and set `AQ_DRM_DEVICES` with the
   **iGPU first** in `local.conf` (the commented hybrid example in
   `local.conf.example` shows how). iGPU first lets the dGPU runtime-suspend;
   keeping the dGPU in the list keeps its external ports working.
3. Don't add NVIDIA-only env vars; they move rendering onto the dGPU.
4. Set the panel scale in `monitors.conf`. Hyprland's `auto` picked 1.6 on the
   2560x1440 panel, which made waybar and the UI far larger than on the 5K
   ultrawide; `monitor = eDP-1, 2560x1440@165, 0x0, 1.25` looks right (example
   in `monitors.conf.example`).

**Ghost cursor:** the laptop also showed the frozen second cursor from
`docs/troubleshooting.md` #5 on its first login; see that entry.

**Battery:** `nvidia-smi` wakes a suspended dGPU, so waybar's `gpu.sh` shows
"GPU off" without querying it while the card is asleep
(`cat /sys/bus/pci/devices/<dgpu>/power/runtime_status` should say `suspended`
when idle).

**Rollback:** if Hyprland won't start, pick "Ubuntu" at GDM and delete the
`AQ_DRM_DEVICES` line from `~/.config/hypr/local.conf`.

Open follow-ups (teach `setup.sh` to detect this, screen-off on idle) are in
[`../install/FOLLOWUPS.md`](../install/FOLLOWUPS.md).

## Still to do

- Move the `hyprlock`/`hypridle` test harnesses into `config/hypr/scripts/`.
- Rice buckets not yet done: scratchpad terminal, resize submap, waybar media
  and power modules, GTK/Qt theme, color picker, screen recording, night light.
