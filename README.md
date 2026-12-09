<div align="center">

<img src="docs/screenshots/overview.png" alt="Paraelio Shell desktop with the top bar and control center open" width="100%">

# Paraelio Shell

**Your entire Hyprland desktop, in one shell.**

A Quickshell desktop shell for Hyprland: top bar, control center, launcher, notification daemon, pickers, OSD and a full-screen now-playing overlay, written in QML.

[![Release](https://img.shields.io/github/v/release/Paraelio/wayland-shell?style=flat-square)](https://github.com/Paraelio/wayland-shell/releases/latest)
[![License](https://img.shields.io/github/license/Paraelio/wayland-shell?style=flat-square)](LICENSE)
![Hyprland](https://img.shields.io/badge/compositor-Hyprland-58E1FF?style=flat-square)
![Quickshell](https://img.shields.io/badge/built%20with-Quickshell-6C5CE7?style=flat-square)

[Getting started](#getting-started) · [Features](#features) · [Screenshots](#screenshots) · [Documentation](docs/README.md)

</div>

## Overview

Paraelio Shell turns a Hyprland session into a complete desktop. It provides the bar, panels, menus and popups that would otherwise be assembled from separate tools, all sharing one theme and one event model.

Every panel and popup is opened through Quickshell IPC, so Hyprland keybindings can reach all of it; the bar, OSD and notification toasts appear on their own. Audio, networking, Bluetooth, power and workspace actions use Quickshell's native PipeWire, NetworkManager, BlueZ, UPower and Hyprland APIs instead of shelling out to `pactl`, `nmcli`, `bluetoothctl` or `hyprctl`.

Paraelio Shell works without a configuration file. Optional overrides live in `$XDG_CONFIG_HOME/paraelio-shell/config.json` and are validated at runtime.

## Getting started

Paraelio Shell runs as a Quickshell configuration named `paraelio-shell` and requires Hyprland on Wayland, Quickshell 0.3.2 or newer with Qt 6, and PipeWire. NetworkManager, BlueZ and UPower enable the network, Bluetooth and battery features; the shell starts without them.

1. Install Quickshell and the optional tools you need. The [installation guide](docs/installation.md) lists every dependency.
2. Clone the repository into the Quickshell configuration directory:

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell
```

3. Start the shell:

```bash
quickshell -c paraelio-shell
```

The directory name and the `-c paraelio-shell` argument must match.

4. Start Paraelio Shell with Hyprland by adding this line to `~/.config/hypr/hyprland.conf`:

```ini
exec-once = quickshell -c paraelio-shell
```

5. Bind the surfaces you use:

```ini
bind = SUPER, Space, exec, quickshell -c paraelio-shell ipc call launcher toggle
bind = SUPER, C, exec, quickshell -c paraelio-shell ipc call controlcenter toggle
bind = SUPER, N, exec, quickshell -c paraelio-shell ipc call notifications toggle
bind = SUPER, M, exec, quickshell -c paraelio-shell ipc call overlay toggle
bind = SUPER, V, exec, quickshell -c paraelio-shell ipc call clipboard toggle
bind = SUPER, W, exec, quickshell -c paraelio-shell ipc call wallpaper toggle
```

The full dependency table, optional tools, updates and removal steps are in [Installation](docs/installation.md).

## Migrating from QuickMuse

Paraelio Shell is the successor of QuickMuse. The old Quickshell configuration
directory is not modified, so both can coexist during the transition.

1. Clone Paraelio Shell next to the old checkout:

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell
```

2. Replace `-c muse` with `-c paraelio-shell` in Hyprland autostart and keybinding
   commands.
3. Start the new shell. On first launch it copies `~/.config/quickmuse`,
   `~/.local/state/quickmuse`, `~/.cache/quickmuse` and `~/.local/share/quickmuse`
   into the matching XDG `paraelio-shell` directories. Existing destination
   files win, the legacy directories are kept, and a report is written to
   `${XDG_STATE_HOME:-~/.local/state}/paraelio-shell/migration.log`.
4. Delete the old `~/.config/quickshell/muse` directory only after verifying the
   new shell and your migrated data.

Preview the data migration without writing anything:

```bash
scripts/migrate-user-data.sh --dry-run
```

There is no alias for `quickshell -c muse`; the Quickshell configuration name is
the directory name. Keep the old directory until all autostart entries and
keybindings point to `paraelio-shell`.

## Features

| Feature | Description |
| --- | --- |
| Top bar | Hyprland workspaces, music widget with mini visualizer, clock, volume, CPU, RAM, network, battery, Bluetooth, notifications and power controls. |
| Control center | Volume, per-application volume, sink selection, brightness, Wi-Fi, Bluetooth, Do Not Disturb, idle inhibition, RAM and disk usage, optional GitHub contributions, lock and power actions. |
| Launcher | Applications, files, calculator expressions and shell commands, with history. |
| Notifications | Notification daemon with actions, grouped history, Do Not Disturb, urgency-aware expiration and optional sound. |
| Now-playing overlay | Blurred cover backdrop, circular cover, radial CAVA visualizer, synced LRCLIB lyrics, adaptive palette and keyboard controls. |
| Pickers and menus | Wi-Fi, Bluetooth, clipboard and wallpaper pickers, plus power and context menus. |
| Screen capture | Native region selection for screenshots and recordings, with copy/save and audio/mouse toggles. |
| OSD | Volume and brightness pill shown on change, hidden automatically. |
| Configuration | Optional JSON in XDG config with validation, a JSON Schema and an opt-in migration helper. |

Queue browsing is not available because MPRIS has no portable queue API; shuffle appears only when the player exposes it. Media controls require an MPRIS player, and the API hub stays empty until its modules are enabled.

## Screenshots

### Control center and launcher

<p align="center">
  <img src="docs/screenshots/command_center.png" alt="Control center with audio, brightness, toggles, RAM and disk" width="32%">
  <img src="docs/screenshots/launcher.png" alt="Launcher with application search" width="42%">
</p>

Manage audio, brightness, connectivity, system state and power from one panel, or search applications, files and commands from the launcher.

### Now playing

<p align="center">
  <img src="docs/screenshots/overlay.png" alt="Now-playing overlay with circular cover and radial visualizer" width="100%">
</p>

A full-screen MPRIS overlay with cover art, a radial visualizer, synced lyrics and a palette extracted from the cover.

### Wallpapers

<p align="center">
  <img src="docs/screenshots/wallpapers.png" alt="Wallpaper picker carousel" width="100%">
</p>

The wallpaper picker applies images through Paraelio Shell's own background surface and remembers the selection across sessions.

### Power and shortcuts

<p align="center">
  <img src="docs/screenshots/power_menu.png" alt="Power menu with lock, suspend, reboot, shutdown, logout and cancel" width="49%">
  <img src="docs/screenshots/context_menu.png" alt="Context menu with shortcuts to every surface" width="49%">
</p>

Destructive power actions ask for confirmation, and the context menu reaches every surface with the keyboard.

## Architecture

```mermaid
flowchart TD
    A[Hyprland] --> B[Quickshell runtime]
    B --> C[QML surfaces]
    B --> D[QML services]
    C --> E[Bar, control center, launcher, pickers, overlay]
    D --> F[PipeWire, NetworkManager, BlueZ, UPower, MPRIS]
    A -->|IPC| C
```

| Layer | Technology |
| --- | --- |
| Surface UI | QML and Qt Quick on Wayland layer-shell |
| System integration | Quickshell native PipeWire, Networking, Bluetooth, UPower and Hyprland APIs |
| Media | MPRIS, LRCLIB lyrics and the CAVA visualizer |
| Configuration | JSON in `$XDG_CONFIG_HOME/paraelio-shell`, validated by `src/lib/config.js` |
| Packaging | A Quickshell configuration; no build step |

## Development

Clone the repository and run the checks that apply to your change:

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell
cd ~/.config/quickshell/paraelio-shell

scripts/qml-lint.sh          # Qt 6 qmllint
scripts/qml-test.sh          # Qt Quick tests
node --test tests/unit       # pure-JavaScript tests
shellcheck scripts/*.sh
```

Runtime behavior is checked in a Hyprland session with `quickshell -c paraelio-shell`. See [Development](docs/development.md) for conventions, known warnings and how to add a service or surface, and [CONTRIBUTING.md](CONTRIBUTING.md) for pull request expectations.

## Troubleshooting

Check what the shell detected before changing anything:

```bash
quickshell -c paraelio-shell ipc call capabilities status
```

Common causes are a Quickshell version older than 0.3.2, another notification daemon owning `org.freedesktop.Notifications`, a missing optional tool, invalid JSON in `config.json`, or Do Not Disturb being enabled.

See [Troubleshooting](docs/troubleshooting.md) for symptoms, log messages and fixes.

## Documentation

- [Installation](docs/installation.md) — dependencies, autostart, keybindings, updates and removal.
- [Usage](docs/usage.md) — what each surface does and how to operate it.
- [Troubleshooting](docs/troubleshooting.md) — diagnostics and known issues.
- [Configuration](docs/configuration.md) and the [configuration reference](docs/config/README.md) — palette, CAVA, wallpapers and every `config.json` field.
- [IPC and keyboard reference](docs/ipc.md) — all targets, actions and shortcuts.
- [Architecture](docs/architecture.md) and [module documentation](docs/module/README.md) — internal structure and per-surface details.
- [Documentation index](docs/README.md) — all guides in one place.

## Feedback and contributions

Report bugs or propose improvements through [GitHub Issues](https://github.com/Paraelio/wayland-shell/issues). Security reports are handled privately as described in [SECURITY.md](SECURITY.md), and release history is in [CHANGELOG.md](CHANGELOG.md).

## License

Paraelio Shell is distributed under the [MIT License](LICENSE). Third-party components are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

<div align="center">

Built for Hyprland with <a href="https://quickshell.org">Quickshell</a>.

</div>
