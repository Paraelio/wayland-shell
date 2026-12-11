# Services

`src/services/` is a QML module declared by `src/services/qmldir`. Components import it with `import "../../services"`; `shell.qml` uses `import "src/services"`.

## Singletons

| Service | Responsibility |
|---------|----------------|
| `Theme` | Sizes, fonts, glyphs, semantic colors |
| `Config` | Validated user configuration and XDG paths |
| `Defaults` | Immutable shipped defaults |
| `Capabilities` | Runtime availability of optional tools and services |
| `Colors` | Shipped palette with optional external palette file |
| `IconSource` | Icon names and paths converted to valid `Image.source` values |
| `Audio` | Sinks, per-app volume, idle inhibitor |
| `MprisBridge` | Active MPRIS player selection and controls |
| `Notifs` | Notification server, history, DND, sound |
| `OSD` | Volume/brightness state for the OSD |
| `SystemMonitor` | RAM and disk percentages |
| `Apps` | Desktop-entry search |
| `FileSearch` | Filesystem search |
| `ShellHistory` | Shell-history search for command mode |
| `WifiNetworks` | NetworkManager Wi-Fi list and actions |
| `BTDevices` | BlueZ device list and actions |
| `Clipboard` | `cliphist` history and actions |
| `Wallpapers` | Wallpaper list, thumbnails, application |
| `LastPlayed` | Persisted last-played track |
| `GitHubService` | GitHub contribution calendar data |
| `FreeGames` | GamerPower free-game feed |
| `ArxivService` | arXiv Atom API |
| `EulerService` | Project Euler problem fetch |
| `CaptureService` | Screenshot/recording state |
| `SddmService` | SDDM theme discovery, effective configuration, preview and privileged actions |

## Plain types

| Type | Responsibility |
|------|----------------|
| `LyricsService` | LRCLIB fetch, bounded cache, and position matching |
| `ColorExtractor` | Cover-art dominant color via offscreen Canvas sampling |

## Registration

Every type must be listed in `src/services/qmldir`:

```text
singleton Theme Theme.qml
LyricsService media/LyricsService.qml
```

Without the entry, the import resolves the directory but not the type.
