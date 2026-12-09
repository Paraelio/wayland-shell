# QuickMuse

**A Quickshell desktop shell for Hyprland** — a top bar, control center, launcher, notification center, pickers, OSD, and a full-screen now-playing overlay, built as one cohesive QML interface.

QuickMuse turns a Hyprland session into a complete desktop: media controls and system status in the bar, a keyboard-driven launcher and control center, native-feeling panels for Wi-Fi, Bluetooth, clipboard and wallpapers, and an immersive MPRIS overlay with cover art, a radial CAVA visualizer and synced lyrics.

## Highlights

- **Top bar** with Hyprland workspaces, clock, MPRIS music widget, mini CAVA, volume, CPU, RAM, network, battery, Bluetooth, notification and power controls.
- **Now-playing overlay** with a blurred cover backdrop, circular cover, 64-bar radial visualizer, LRCLIB lyrics, adaptive palette and keyboard controls.
- **Control center** for audio, brightness, Wi-Fi, Bluetooth, DND, idle inhibition, per-app volume, RAM/disk rings, GitHub activity and lock/power actions.
- **Launcher** for applications, files, calculator expressions and shell commands with history.
- **Notification daemon** with action-aware toast popups, grouped history, Do Not Disturb and optional sound.
- **Pickers and menus** for Wi-Fi, Bluetooth, clipboard, wallpapers, power and context actions.
- **Extras**: volume/brightness OSD, API hub (Free Games, arXiv, Project Euler) and a screenshot/recording UI.

## Screenshots

Captured in an isolated session; the wallpaper picker shows sample images.

| | |
|---|---|
| ![Top bar](docs/screenshots/bar.png) | ![API hub](docs/screenshots/api-hub.png) |
| ![Power menu](docs/screenshots/power-menu.png) | ![Context menu](docs/screenshots/context-menu.png) |
| ![Clipboard](docs/screenshots/clipboard.png) | ![Wallpaper picker](docs/screenshots/wallpaper.png) |

## Quick start

Requirements: Quickshell 0.3.2+, Qt 6, Hyprland and PipeWire. NetworkManager, BlueZ and UPower enable the corresponding system features; `cava`, `cliphist`/`wl-clipboard`, `grim`/`slurp`/`wf-recorder`, `brightnessctl` and a screen locker are optional and degrade their own feature only.

```bash
git clone https://github.com/Caetanoag/QuickMuse.git ~/.config/quickshell/muse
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
| Hyprland | Workspaces, layer-shell placement |
| PipeWire | Audio, OSD |
| NetworkManager | Network status and Wi-Fi picker |
| BlueZ | Bluetooth status and picker |
| UPower / power-profiles-daemon | Battery and power profile |
| `cava` | Optional bar and overlay visualizers |
| `cliphist`, `wl-clipboard` | Optional clipboard history |
| `brightnessctl` | Optional control-center brightness |
| `grim`, `slurp`, `wf-recorder`, `wl-copy` | Optional screenshots and recording |
| `hyprlock` or `swaylock`, `systemctl`, `loginctl` | Optional lock, suspend, reboot, shutdown |
| FiraCode Nerd Font Propo, Noto Sans | Recommended text and glyphs |

On Arch Linux, the generic set is:

```bash
sudo pacman -S --needed quickshell pipewire networkmanager bluez bluez-utils upower \
  cava brightnessctl cliphist wl-clipboard grim slurp wf-recorder noto-fonts
```

Optional tools may live in the AUR or in separate packages depending on the distribution; the shell starts without them.

## Documentation

- [Architecture](docs/architecture.md) — entry point, surfaces, services, data flow.
- [Configuration](docs/configuration.md) — colors, CAVA, music, wallpapers, capture, scripts.
- [Configuration reference](docs/config/README.md) — every `config.json` field and its default.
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
├── scripts/           # validation, migration and capture helpers
├── assets/            # placeholder cover and bundled CAVA configs
├── docs/              # Technical documentation
└── README.md
```

## Limitations

- Queue browsing and shuffle are disabled unless the active MPRIS player exposes them; no player is required.
- Lyrics depend on LRCLIB having a synced version of the track.
- Optional tools are detected at runtime; when missing, only their feature is disabled.
- The wallpaper picker uses the built-in background surface. Set `wallpaper.applyCommand` to delegate to an external daemon if desired.
- The project targets Hyprland/Wayland; other compositors are not supported.

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
for the development setup and validation commands, [SECURITY.md](SECURITY.md)
for private vulnerability reports, and [CHANGELOG.md](CHANGELOG.md) for release
history.

## Acknowledgments

- [Quickshell](https://quickshell.org) for the QML shell framework
- [LRCLIB](https://lrclib.net) for synced lyrics
- [cava](https://github.com/karlstav/cava) for the visualizer

## License

MIT. See [LICENSE](LICENSE); third-party components are listed in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
