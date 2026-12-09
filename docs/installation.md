# Installation

QuickMuse is a Quickshell configuration, not a compiled package. Installing it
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
quickshell -c muse ipc call capabilities status
```

The result lists each optional tool and the PipeWire, Bluetooth, networking and
UPower services as `true` or `false`.

## Install QuickMuse

The Quickshell configuration name is `muse`. Clone the repository into
`~/.config/quickshell/muse` so the directory name and the `-c muse` argument
match:

```bash
git clone https://github.com/Caetanoag/QuickMuse.git ~/.config/quickshell/muse
quickshell -c muse
```

QuickMuse keeps its own files in XDG directories and does not need a build step:

| Purpose | Path |
|---------|------|
| Configuration | `${XDG_CONFIG_HOME:-~/.config}/quickmuse/config.json` (optional) |
| State | `${XDG_STATE_HOME:-~/.local/state}/quickmuse/` |
| Cache | `${XDG_CACHE_HOME:-~/.cache}/quickmuse/` |
| Runtime | `${XDG_RUNTIME_DIR}/quickmuse/` |
| Screenshots | `$XDG_PICTURES_DIR` or `~/Pictures` |
| Recordings | `$XDG_VIDEOS_DIR` or `~/Videos` |

## Start with Hyprland

Add QuickMuse to `~/.config/hypr/hyprland.conf`:

```ini
exec-once = quickshell -c muse
```

Then reload Hyprland or log out and back in. Running `quickshell -c muse`
manually in a terminal is useful while testing because diagnostics are printed
there.

## Keybindings

QuickMuse does not install keybindings. Bind the IPC actions in Hyprland:

```ini
bind = SUPER, Space, exec, quickshell -c muse ipc call launcher toggle
bind = SUPER, C, exec, quickshell -c muse ipc call controlcenter toggle
bind = SUPER, N, exec, quickshell -c muse ipc call notifications toggle
bind = SUPER, M, exec, quickshell -c muse ipc call overlay toggle
bind = SUPER, V, exec, quickshell -c muse ipc call clipboard toggle
bind = SUPER, W, exec, quickshell -c muse ipc call wallpaper toggle
bind = SUPER, B, exec, quickshell -c muse ipc call btpicker toggle
bind = SUPER, I, exec, quickshell -c muse ipc call wifipicker toggle
bind = SUPER, A, exec, quickshell -c muse ipc call apihub toggle
bind = SUPER, X, exec, quickshell -c muse ipc call powermenu toggle
bind = SUPER, slash, exec, quickshell -c muse ipc call contextmenu toggle
bind = , Print, exec, quickshell -c muse ipc call capture screenshot
```

Mouse bindings work the same way, for example a right click on the desktop for
the context menu:

```ini
bindm = SUPER, mouse:273, exec, quickshell -c muse ipc call contextmenu toggle
```

The complete target and action list is in
[IPC and keyboard reference](ipc.md).

## Update

```bash
git -C ~/.config/quickshell/muse pull
```

Quickshell reloads changed QML files, but restart the process if an update does
not take effect. Configuration, state and cache files are outside the repository
and survive updates.

## Remove QuickMuse

Stop the running shell, then remove the configuration directory:

```bash
rm -rf ~/.config/quickshell/muse
```

Removing user data is optional:

```bash
rm -rf ~/.config/quickmuse ~/.local/state/quickmuse ~/.cache/quickmuse
```

Do not remove those directories if you want to keep your configuration,
wallpaper selection, launcher history or clipboard cache.
