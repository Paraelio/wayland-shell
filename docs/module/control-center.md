# Control center

Right-side panel implemented by `src/components/cc/ControlCenter.qml` as a `PanelWindow` with keyboard focus only while open.

## Sections

1. **Volume slider** (`Slider.qml`) with mute toggle, backed by `wpctl`.
2. **Sink selector** (`SinkDropdown.qml`) backed by `Audio`.
3. **Brightness slider** backed by `/sys/class/backlight` and `brightnessctl`.
4. **Quick toggles** (`Toggle.qml`): Wi-Fi (`nmcli`), Bluetooth (`bluetoothctl`), Do Not Disturb (`Notifs`), idle inhibitor (`Audio`).
5. **Per-application volume** (`AppVolumeRow.qml`) for `Audio.apps`.
6. **Picker shortcuts** (`PickButton.qml`): networks, devices, clipboard.
7. **RAM and disk rings** (`CircularStats.qml`) backed by `SystemMonitor`.
8. **GitHub contributions calendar** (`GitHubCalendar.qml`) backed by `GitHubService`.
9. **Lock and power actions** (`ActionButton.qml`): `hyprlock`/`loginctl`, or `~/.config/waybar/scripts/powermenu.sh`.

## Supporting components

| File | Responsibility |
|------|----------------|
| `Slider.qml` | Slider with icon, label, mute support |
| `Toggle.qml` | Square toggle with icon and state |
| `PickButton.qml` | Shortcut button |
| `ActionButton.qml` | Action button |
| `SinkDropdown.qml` | Audio sink menu |
| `AppVolumeRow.qml` | Per-application volume row |
| `CircularStats.qml` | Circular percentage indicator |
| `GitHubCalendar.qml` | Contribution heatmap |

## Behavior

- Opening the panel refreshes volume, brightness, Wi-Fi, Bluetooth, and audio state.
- `Esc` or a click outside closes it.
- Volume and brightness writes are debounced.
- `Audio.active` is set while the panel is open so audio polling only runs when needed.

## IPC

`controlcenter` exposes `toggle`, `open`, and `close`.
