# Bar

Top panel implemented by `src/components/bar/BarWindow.qml` as a `PanelWindow` anchored to the top edge. It uses `Theme.barHeight` and the `quickmuse-bar` layer namespace.

## Layout

- **Left:** `BarMusicWidget` when an MPRIS player is available.
- **Center:** workspace pill with `BarWorkspaces`.
- **Right:** clock, system status, connectivity, notifications, and power pills.

## Widgets

| File | Responsibility |
|------|----------------|
| `BarWindow.qml` | Panel layout and signals to `shell.qml` |
| `BarPill.qml` | Rounded pill container |
| `BarWorkspaces.qml` | Hyprland workspaces, click to switch, wheel to cycle |
| `BarClock.qml` | Time; click toggles the date |
| `BarMusicWidget.qml` | Cover, title/artist, mini CAVA, previous/play/next |
| `BarSystem.qml` | Volume, CPU, RAM, performance profile |
| `BarConnect.qml` | Network, battery (UPower), Bluetooth |
| `BarNotificationButton.qml` | Opens the notification center; right-click toggles DND |
| `BarPowerButton.qml` | Opens the power menu |
| `BarControlButton.qml` | Reusable icon button |
| `BarTray.qml` | System tray component (not currently instantiated by `BarWindow`) |

## Data sources

- `Hyprland` QML API for workspaces.
- `MprisBridge` for media metadata and controls.
- `/proc/stat` and `/proc/meminfo` for CPU and memory.
- `pactl` for volume and sink type.
- `nmcli` for network state.
- `bluetoothctl` for Bluetooth state.
- `UPower` for battery.
- `~/.config/waybar/scripts/performance-status.sh` and `performance-cycle.sh` for the performance profile.

## Interactions

- Volume: click opens `pavucontrol`, right-click mutes, wheel changes volume.
- Workspaces: click switches, wheel cycles.
- Clock: click toggles time/date.
- Network: click opens the Wi-Fi picker.
- Bluetooth: left-click opens the picker, right-click toggles Bluetooth.
- Notifications: left-click opens the center, right-click toggles DND.
- Power: opens the power menu.
