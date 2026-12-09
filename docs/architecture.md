# Architecture

Paraelio Shell is a Quickshell configuration, not a compiled application. Quickshell loads `shell.qml`, evaluates the QML tree, and hosts the resulting Wayland layer-shell surfaces.

## Entry point

`shell.qml` is a `ShellRoot` and owns the application state:

- Boolean properties for each surface (`controlCenterOpen`, `launcherOpen`, `notificationCenterOpen`, …).
- One `IpcHandler` per surface, exposing `toggle`, `open`, `close`, and surface-specific actions.
- A `LazyLoader` for the now-playing overlay, created on first use and reused afterwards.
- Instances of every surface and service-backed window.

Surfaces communicate upwards with signals such as `closeRequested` and `wifiPickRequested`; `shell.qml` handles those signals and updates the booleans. There is no global router or state container beyond this root object.

## Surfaces

Each directory under `src/components/` owns one UI area:

| Directory | Surface |
|-----------|---------|
| `bar/` | Top bar and its widgets |
| `overlay/` | Full-screen now-playing overlay and queue |
| `cc/` | Control center |
| `launcher/` | Application, file, calculator, and command launcher |
| `notifications/` | Toast popups and notification history |
| `pickers/` | Wi-Fi, Bluetooth, clipboard, and wallpaper pickers |
| `osd/` | Volume/brightness on-screen display |
| `menus/` | Power menu and context menu |
| `apihub/` | API browser and its widgets |
| `printsc/` | Screenshot/recording popup |

Most top-level surfaces are `PanelWindow`s created with `Quickshell.Wayland`. They set:

- `WlrLayershell.layer` (`Top` for the bar, `Overlay` for popups).
- `WlrLayershell.keyboardFocus`, enabled only while the surface is open.
- `WlrLayershell.namespace`, used by Hyprland window rules. Namespaces are mostly `paraelio-shell-*`; the overlay uses `quickshell-overlay`.

The overlay is the exception to lazy visibility: it is loaded on demand by `shell.qml`, sets its own `screen` from the focused Hyprland monitor, and closes when the focused workspace changes.

## Services

`src/services/` is a QML module declared by `src/services/qmldir`. Components import it with a relative path (`import "../../services"`), and `shell.qml` imports `"src/services"`.

The module contains:

- Singletons for shared state: `Config`, `Defaults`, `Capabilities`,
  `IconSource`, `Theme`, `Colors`, `Audio`, `MprisBridge`, `Notifs`, `OSD`,
  `SystemMonitor`, `Apps`, `FileSearch`, `ShellHistory`, `WifiNetworks`,
  `BTDevices`, `Clipboard`, `Wallpapers`, `LastPlayed`, `GitHubService`,
  `FreeGames`, `ArxivService`, `EulerService`, and `CaptureService`.
- Plain QML types: `LyricsService` and `ColorExtractor`.

Adding a file to `src/services/` is not enough; it must also be registered in `src/services/qmldir`.

## External processes

There is no backend service. Quickshell's native `Pipewire`, `Bluetooth`,
`Networking`, `UPower` and `Hyprland` APIs handle audio, Bluetooth, networking,
power and compositor actions, so the shell does not spawn `pactl`, `wpctl`,
`nmcli`, `bluetoothctl` or `hyprctl`.

QML `Process` objects invoke external tools only where no native API exists:
`cava`, `cliphist`/`wl-copy`, `brightnessctl`, `wf-recorder`, `xdg-open`,
`find`, a terminal, a screen locker and notification-sound players. The legacy
capture helper additionally uses `grim` and `slurp`.

Consequences:

- `Process` does not inherit shell aliases. Binaries must be on `PATH` or
  referenced by absolute path.
- A missing tool disables only the feature that depends on it, and
  `Capabilities` reports what was detected.
- State is kept in QML properties, with small JSON caches on disk for launcher
  history, wallpaper selection, the last-played track, lyrics and colors.

## Data flow examples

- IPC: `quickshell -c paraelio-shell ipc call launcher toggle` → `IpcHandler.toggle()` → `root.launcherOpen` → `Launcher.opened` → `PanelWindow.visible`.
- MPRIS: `MprisBridge` selects the active player → `BarMusicWidget` and `Overlay` read title, artist, art URL, and playback state.
- Palette: `ColorExtractor` samples the cover with an offscreen Canvas → `ControlBar` and `BarMusicWidget` use the resulting accent colors.
- Lyrics: `LyricsService` queries LRCLIB, caches per track, and matches the current playback position to the active line.

## Constraints

- Hyprland is required for the Hyprland QML API and layer-shell integration.
- There is no build step. Validation combines static checks (`qmllint`,
  `qmlformat`), pure-JavaScript unit tests, a Qt Quick test suite and manual
  runtime testing in Hyprland.
