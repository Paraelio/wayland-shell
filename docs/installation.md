# Installation

Paraelio Shell is a Quickshell configuration, not a compiled package. Installing it
means cloning the repository into a Quickshell configuration directory.

## Requirements

| Requirement | Needed for |
|-------------|------------|
| Hyprland on Wayland | Compositor, workspaces, layer-shell placement |
| Quickshell 0.3.2 or newer, Qt 6 with `QtQuick.Effects` | Runtime |
| PipeWire | Audio, volume control, OSD, visualizer input |
| NetworkManager | Network status and the Wi-Fi picker |
| BlueZ | Bluetooth status and the Bluetooth picker |
| UPower | Battery status |
| FiraCode Nerd Font Propo | Icons and monospace text |
| Noto Sans | Interface text |

NetworkManager, BlueZ and UPower are system services, not shell tools. When one
is unavailable, its bar widget and picker stay empty; the rest of the shell
keeps working.

## Optional tools

| Tool | Enables |
|------|---------|
| `cava` | Bar and overlay visualizers |
| `cliphist` and `wl-clipboard` | Clipboard history and copying |
| `brightnessctl` | Brightness slider in the control center |
| `wf-recorder` | Screen recording |
| `wl-clipboard` | Copying screenshots and calculator results |
| `power-profiles-daemon` (`powerprofilesctl`) | Power profile in the bar and its cycle action |
| `hyprlock` or `swaylock` | Lock action; falls back to `loginctl lock-session` |
| `canberra-gtk-play` or `paplay` | Notification sounds |
| `xdg-terminal-exec`, `$TERMINAL`, `foot`, `kitty`, `alacritty` or `wezterm` | Launcher command mode in a terminal |
| `xdg-open` | Opening files from the launcher |
| `find` | Launcher file search |

Screenshots use Quickshell's native region selector and do not need `grim` or
`slurp`. The legacy helper `scripts/capture.sh` still uses them.

On Arch Linux, an example package set is:

```bash
sudo pacman -S --needed quickshell pipewire networkmanager bluez bluez-utils \
  upower cava brightnessctl cliphist wl-clipboard wf-recorder noto-fonts
```

`quickshell` may come from the AUR as `quickshell-git` on systems tracking newer
Quickshell releases. FiraCode Nerd Font Propo is distributed separately; install
it with your font manager or distribution package. Other distributions provide
equivalent packages.

Check what the shell detected at runtime:

```bash
quickshell -c paraelio-shell ipc call capabilities status
```

The result lists each optional tool and the PipeWire, Bluetooth, networking and
UPower services as `true` or `false`.

## Install Paraelio Shell

The Quickshell configuration name is `paraelio-shell`. Clone the repository into
`~/.config/quickshell/paraelio-shell` so the directory name and the
`-c paraelio-shell` argument match:

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell
quickshell -c paraelio-shell
```

Paraelio Shell keeps its own files in XDG directories and does not need a build step:

| Purpose | Path |
|---------|------|
| Configuration | `${XDG_CONFIG_HOME:-~/.config}/paraelio-shell/config.json` (optional) |
| State | `${XDG_STATE_HOME:-~/.local/state}/paraelio-shell/` |
| Cache | `${XDG_CACHE_HOME:-~/.cache}/paraelio-shell/` |
| Data | `${XDG_DATA_HOME:-~/.local/share}/paraelio-shell/` |
| Runtime | `${XDG_RUNTIME_DIR}/paraelio-shell/` |
| Screenshots | `$XDG_PICTURES_DIR` or `~/Pictures` |
| Recordings | `$XDG_VIDEOS_DIR` or `~/Videos` |

## Start with Hyprland

Add Paraelio Shell to `~/.config/hypr/hyprland.conf`:

```ini
exec-once = quickshell -c paraelio-shell
```

Then reload Hyprland or log out and back in. Running `quickshell -c paraelio-shell`
manually in a terminal is useful while testing because diagnostics are printed
there.

## Keybindings

Paraelio Shell does not install keybindings. Bind the IPC actions in Hyprland:

```ini
bind = SUPER, Space, exec, quickshell -c paraelio-shell ipc call launcher toggle
bind = SUPER, C, exec, quickshell -c paraelio-shell ipc call controlcenter toggle
bind = SUPER, N, exec, quickshell -c paraelio-shell ipc call notifications toggle
bind = SUPER, M, exec, quickshell -c paraelio-shell ipc call overlay toggle
bind = SUPER, V, exec, quickshell -c paraelio-shell ipc call clipboard toggle
bind = SUPER, W, exec, quickshell -c paraelio-shell ipc call wallpaper toggle
bind = SUPER, B, exec, quickshell -c paraelio-shell ipc call btpicker toggle
bind = SUPER, I, exec, quickshell -c paraelio-shell ipc call wifipicker toggle
bind = SUPER, A, exec, quickshell -c paraelio-shell ipc call apihub toggle
bind = SUPER, X, exec, quickshell -c paraelio-shell ipc call powermenu toggle
bind = SUPER, slash, exec, quickshell -c paraelio-shell ipc call contextmenu toggle
bind = , Print, exec, quickshell -c paraelio-shell ipc call capture screenshot
```

Mouse bindings work the same way, for example a right click on the desktop for
the context menu:

```ini
bindm = SUPER, mouse:273, exec, quickshell -c paraelio-shell ipc call contextmenu toggle
```

The complete target and action list is in
[IPC and keyboard reference](ipc.md).

## Migrate from QuickMuse

Paraelio Shell replaces QuickMuse. Keep the old `~/.config/quickshell/muse`
checkout until the new configuration is validated.

1. Install the new repository as described above.
2. Replace `-c muse` with `-c paraelio-shell` in `exec-once`, keybindings and
   scripts.
3. Start the shell once. It automatically copies these legacy directories when
   they exist, without overwriting destination files and without deleting the
   originals:

   | Legacy | New |
   |--------|-----|
   | `$XDG_CONFIG_HOME/quickmuse` | `$XDG_CONFIG_HOME/paraelio-shell` |
   | `$XDG_STATE_HOME/quickmuse` | `$XDG_STATE_HOME/paraelio-shell` |
   | `$XDG_CACHE_HOME/quickmuse` | `$XDG_CACHE_HOME/paraelio-shell` |
   | `$XDG_DATA_HOME/quickmuse` | `$XDG_DATA_HOME/paraelio-shell` |

   The report is written to
   `$XDG_STATE_HOME/paraelio-shell/migration.log`. A file that already exists in
   the new directory is kept and reported as a conflict; user-defined values
   such as `wallpaper.applyCommand` are copied verbatim and never rewritten.

Preview or rerun the copy manually:

```bash
scripts/migrate-user-data.sh --dry-run
scripts/migrate-user-data.sh
```

The migration is idempotent. The old `quickmuse` directories are intentionally
kept as a recovery source; remove them manually only after checking the new
shell.

## Update

```bash
git -C ~/.config/quickshell/paraelio-shell pull
```

Quickshell reloads changed QML files, but restart the process if an update does
not take effect. Configuration, state and cache files are outside the repository
and survive updates.

## Remove Paraelio Shell

Stop the running shell, then remove the configuration directory:

```bash
rm -rf ~/.config/quickshell/paraelio-shell
```

Removing user data is optional:

```bash
rm -rf ~/.config/paraelio-shell ~/.local/state/paraelio-shell ~/.cache/paraelio-shell ~/.local/share/paraelio-shell
```

Do not remove those directories if you want to keep your configuration,
wallpaper selection, launcher history or clipboard cache.
