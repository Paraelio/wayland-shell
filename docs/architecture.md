# Architecture

QuickMuse is a Quickshell configuration, not a compiled application. Quickshell loads `shell.qml`, evaluates the QML tree, and hosts the resulting Wayland layer-shell surfaces.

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
- `WlrLayershell.namespace`, used by Hyprland window rules. Namespaces are mostly `quickmuse-*`; the overlay uses `quickshell-overlay`.

The overlay is the exception to lazy visibility: it is loaded on demand by `shell.qml`, sets its own `screen` from the focused Hyprland monitor, and closes when the focused workspace changes.

## Services

`src/services/` is a QML module declared by `src/services/qmldir`. Components import it with a relative path (`import "../../services"`), and `shell.qml` imports `"src/services"`.

The module contains:

- Singletons for shared state: `Theme`, `Colors`, `Audio`, `MprisBridge`, `Notifs`, `OSD`, `SystemMonitor`, `Apps`, `FileSearch`, `ShellHistory`, `WifiNetworks`, `BTDevices`, `Clipboard`, `Wallpapers`, `LastPlayed`, `GitHubService`, `FreeGames`, `ArxivService`, `EulerService`, and `CaptureService`.
- Plain QML types: `LyricsService` and `ColorExtractor`.

Adding a file to `src/services/` is not enough; it must also be registered in `src/services/qmldir`.

## External processes

There is no backend service. QML `Process` objects invoke system tools directly (`pactl`, `wpctl`, `nmcli`, `bluetoothctl`, `magick`, `cava`, `curl`, `python3`, `hyprctl`, `grim`, `wf-recorder`, …).

Consequences:

- `Process` does not inherit shell aliases. Binaries must be on `PATH` or referenced by absolute path (for example `ytmBin`).
- A missing tool usually fails silently or leaves the affected widget empty.
- State is kept in QML properties, with small JSON caches on disk for lyrics, colors, last-played tracks, and wallpaper thumbnails.

## Data flow examples

- IPC: `quickshell -c muse ipc call launcher toggle` → `IpcHandler.toggle()` → `root.launcherOpen` → `Launcher.opened` → `PanelWindow.visible`.
- MPRIS: `MprisBridge` selects the active player → `BarMusicWidget` and `Overlay` read title, artist, art URL, and playback state.
- Palette: `ColorExtractor` runs ImageMagick on the cover → `ControlBar` and `BarMusicWidget` use the resulting accent colors.
- Lyrics: `LyricsService` queries LRCLIB, caches per track, and matches the current playback position to the active line.

## Constraints

- Hyprland is required for the Hyprland QML API, layer-shell integration, and the shuffle shortcut.
- There is no build step and no automated test suite; validation is static (`qmllint`, `qmlformat`) plus manual runtime testing.
