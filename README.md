# QuickMuse

**A Quickshell desktop shell for Hyprland** — a top bar, control center, launcher, notification center, pickers, OSD, and a full-screen now-playing overlay, built as one cohesive QML interface.

QuickMuse turns a Hyprland session into a complete desktop: media controls and system status in the bar, a keyboard-driven launcher and control center, native-feeling panels for Wi-Fi, Bluetooth, clipboard and wallpapers, and an immersive MPRIS overlay with cover art, a radial CAVA visualizer, synced lyrics and a queue browser.

## Highlights

- **Top bar** with Hyprland workspaces, clock, MPRIS music widget, mini CAVA, volume, CPU, RAM, network, battery, Bluetooth, notification and power controls.
- **Now-playing overlay** with a blurred cover backdrop, circular cover, 64-bar radial visualizer, LRCLIB lyrics, adaptive palette, keyboard controls and a ytm-player queue.
- **Control center** for audio, brightness, Wi-Fi, Bluetooth, DND, idle inhibition, per-app volume, RAM/disk rings, GitHub activity and lock/power actions.
- **Launcher** for applications, files, calculator expressions and shell commands with history.
- **Notification daemon** with toast popups, history, Do Not Disturb and optional sound.
- **Pickers and menus** for Wi-Fi, Bluetooth, clipboard, wallpapers, power and context actions.
- **Extras**: volume/brightness OSD, API hub (Free Games, arXiv, Project Euler) and a screenshot/recording UI.

## Quick start

Requirements: Quickshell 0.3.2+, Qt 6, Hyprland, PipeWire or PulseAudio, `cava`, ImageMagick and pywal. Individual surfaces also use NetworkManager, BlueZ, UPower, `cliphist`, `waypaper`, `kalker`, `grim`/`slurp`/`wf-recorder` and ytm-player.

```bash
git clone <repository-url> ~/.config/quickshell/muse
quickshell -c muse
```

To start it with Hyprland:

```ini
exec-once = quickshell -c muse
```

Example key bindings:

```ini
bind = SUPER, Space, exec, quickshell -c muse ipc call launcher toggle
bind = SUPER, C, exec, quickshell -c muse ipc call controlcenter toggle
bind = SUPER, N, exec, quickshell -c muse ipc call notifications toggle
bind = SUPER, M, exec, quickshell -c muse ipc call overlay toggle
```

The Quickshell config is named `muse`; the `-c muse` argument must match the directory name.

## Usage

Everything is driven through Quickshell IPC:

```bash
quickshell -c muse ipc call <target> <action>
```

Targets include `overlay`, `controlcenter`, `launcher`, `notifications`, `capture`, `apihub`, `powermenu`, `clipboard`, `wallpaper`, `btpicker`, `wifipicker` and `contextmenu`. The overlay also supports `next`, `previous`, `playpause`, `shuffle`, `queue` and `status`.

Keyboard highlights:

- Overlay: `←`/`→` move focus, `Enter` activates, `Esc` closes.
- Launcher: `↑`/`↓` select, `Enter` launches, `Shift+Enter` runs in a terminal, `Esc` closes.
- Launcher modes: `=` calculator, `>` command, `/` or `~` file search.
- Pickers: arrows to navigate, `Enter` to act, `Esc` to close.

## Requirements

| Component | Needed for |
|-----------|------------|
| Quickshell 0.3.2+, Qt 6 | Runtime |
| Hyprland | Workspaces, layer-shell placement, shuffle |
| PipeWire or PulseAudio (`pactl`, `wpctl`) | Audio, OSD |
| `cava` | Bar and overlay visualizers |
| ImageMagick (`magick`) | Cover palette, wallpaper thumbnails |
| pywal (`~/.cache/wal/colors.json`) | Color palette (fallbacks exist) |
| NetworkManager (`nmcli`) | Network status, Wi-Fi picker |
| BlueZ (`bluetoothctl`) | Bluetooth status and picker |
| UPower | Battery indicator |
| `cliphist`, `wl-clipboard` | Clipboard history |
| `brightnessctl` | Control-center brightness |
| `waypaper` | Wallpaper application |
| `kalker` | Launcher calculator |
| `grim`, `slurp`, `wf-recorder`, `wl-copy` | Screenshots and recording |
| `hyprlock`, `systemctl`, `loginctl`, `hyprctl` | Lock, suspend, reboot, shutdown |
| `curl`, `python3` | Lyrics and API hub |
| ytm-player | Queue and shuffle integration |
| FiraCode Nerd Font Propo, Noto Sans, Papirus-Dark | Text, glyphs, icons |

On Arch Linux, the generic set is:

```bash
sudo pacman -S --needed quickshell cava imagemagick curl \
  brightnessctl networkmanager bluez bluez-utils upower \
  cliphist wl-clipboard grim slurp wf-recorder \
  noto-fonts papirus-icon-theme
```

`waypaper`, `kalker`, `ghostty`, `ytm-player` and `hyprlock` may need separate installation.

## Documentation

- [Architecture](docs/architecture.md) — entry point, surfaces, services, data flow.
- [Configuration](docs/configuration.md) — colors, CAVA, music, wallpapers, capture, scripts.
- [IPC and keyboard reference](docs/ipc.md) — every target, action and shortcut.
- [Development](docs/development.md) — validation, conventions, adding services or surfaces.
- [Module documentation](docs/module/README.md) — bar, overlay, control center, launcher, notifications, pickers, system UI and services.

## Project layout

```text
muse/
├── shell.qml          # Quickshell entry point and IPC wiring
├── src/
│   ├── components/    # UI surfaces and widgets
│   └── services/      # QML service module (see src/services/qmldir)
├── scripts/           # capture.sh
├── assets/            # placeholder cover
├── docs/              # Technical documentation
└── README.md
```

## Limitations

- The queue popup requires a ytm-player build with `ytm play-index`.
- Shuffle depends on ytm-player's TUI key binding and `hyprctl sendshortcut`.
- Lyrics depend on LRCLIB having a synced version of the track.
- Several integrations use machine-specific paths (ytm-player binary, window class, waybar/hypr scripts, wallpaper directory).
- Missing external tools fail silently or leave the affected widget empty.
- The project targets Hyprland/Wayland; other compositors are not supported.

## Contributing

Bug reports and pull requests are welcome. Run `qmllint` on changed QML, format with `qmlformat`, and describe the Hyprland session used for manual testing.

## Acknowledgments

- [Quickshell](https://quickshell.org) for the QML shell framework
- [ytm-player](https://github.com/peternaame-boop/ytm-player) for the YouTube Music TUI
- [LRCLIB](https://lrclib.net) for synced lyrics
- [cava](https://github.com/karlstav/cava) for the visualizer
- [pywal](https://github.com/dylanaraps/pywal) for the color palette

## License

MIT.
