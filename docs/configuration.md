# Configuration

Paraelio Shell works without a configuration file. Optional overrides live in
`${XDG_CONFIG_HOME:-~/.config}/paraelio-shell/config.json`; shipped defaults are in
`src/services/config/Defaults.qml`. Unknown keys and invalid values are ignored
with a warning, and the file is never created automatically.

```json
{
  "version": 1,
  "theme": { "fontScale": 1.25, "barScale": 1.25, "externalPalettePath": "", "transitionDuration": 500 },
  "modules": { "apiHub": true, "cava": "auto", "clipboard": "auto", "capture": "auto" },
  "launcher": { "shellHistory": true, "maxHistory": 200 },
  "wallpaper": { "directory": "", "applyCommand": "", "applyCommandPhase": "transition", "transitionDuration": 720 },
  "capture": { "screenshotDirectory": "", "videoDirectory": "" },
  "notifications": { "expireTimeout": 8000, "maxToasts": 3, "historyLimit": 100, "animationDuration": 180 }
}
```

`"auto"` enables a module only when its capability probe succeeds. Set it to
`false` to disable it or `true` to require it. The full schema and validation
rules are in `src/lib/config.js`.

## XDG directories

| Purpose | Path |
|---------|------|
| Config | `${XDG_CONFIG_HOME:-~/.config}/paraelio-shell/config.json` |
| State | `${XDG_STATE_HOME:-~/.local/state}/paraelio-shell/` |
| Cache | `${XDG_CACHE_HOME:-~/.cache}/paraelio-shell/` |
| Data | `${XDG_DATA_HOME:-~/.local/share}/paraelio-shell/` |
| Runtime | `${XDG_RUNTIME_DIR}/paraelio-shell/` (mode 0700) |
| Screenshots | `$XDG_PICTURES_DIR` or `~/Pictures` |
| Recordings | `$XDG_VIDEOS_DIR` or `~/Videos` |

Legacy QuickMuse data in the matching `quickmuse` directories is copied
automatically before the configuration is read. Existing destination files are
kept, the legacy directories are not deleted, and conflicts are logged in
`${XDG_STATE_HOME:-~/.local/state}/paraelio-shell/migration.log`.

## Native system services

Audio, Bluetooth, networking, power profiles and Hyprland dispatch use Quickshell's native `Pipewire`, `Bluetooth`, `Networking`, `UPower` and `Hyprland` modules. No `pactl`, `wpctl`, `nmcli`, `bluetoothctl` or `hyprctl` process is spawned by the shell.

CLI tools remain only where there is no native API: `cava` (spectrum), capture tools, `cliphist`/`wl-clipboard` and `brightnessctl`.

## Colors and theme

- `src/services/Colors.qml` ships a default palette. If `theme.externalPalettePath`
  is set, it reads that JSON file instead (pywal or any file with the same shape).
- `src/services/Theme.qml` centralizes fonts, Nerd Font glyphs, sizes, and semantic colors. `fontScale` and `barScale` control density; both default to `1.25`.
- `theme.fontFamily` overrides the glyph font; the fallback is FiraCode Nerd Font Propo.
- The shell uses the system icon theme through `Quickshell.iconPath()`; no icon theme is forced.
- Text uses the configured glyph font and Noto Sans for prose.

## CAVA

CAVA is optional. Two configs ship with the project:

| Config | Consumer | Bars |
|--------|----------|------|
| `assets/cava/quickshell.ini` | `src/components/overlay/CavaRing.qml` | 64 |
| `assets/cava/paraelio-shell-bar.ini` | `src/components/overlay/MiniCava.qml` | 16 |

No file in `~/.config/cava` is required. Both configs produce raw ASCII frames with values separated by `;` in the 0–100 range. Tune `sensitivity` or `[input] source` in the bundled files if the visualizer stays flat (inspect nodes with `pw-cli ls Node`).

## Music integration

- `src/services/media/MprisBridge.qml` uses the generic Quickshell MPRIS API. Any MPRIS player is treated equally.
- No player is required or launched by the shell. Play/pause/next/previous and metadata are enabled by the player's MPRIS capabilities.
- Shuffle is available only when the player exposes `shuffleSupported`.
- Queue browsing is not implemented because MPRIS does not expose a portable queue; the queue popup explains this instead of depending on a specific player.
- `LastPlayed` restores the last track's metadata when no player is active; its writes are coalesced.

## Wallpapers

`src/services/system/Wallpapers.qml` and `src/components/background/WallpaperWindow.qml`:

- List images from `wallpaper.directory`, defaulting to `$XDG_PICTURES_DIR`.
- Show the selected image on a background layer-shell surface. The crossfade starts only after the next image is ready, and a failed image leaves the previous wallpaper in place. `wallpaper.transitionDuration` (default 720 ms, `0`–`5000`) controls the fade; `0` completes the swap instantly.
- Persist the applied wallpaper in `$XDG_STATE_HOME/paraelio-shell/wallpaper.json`; the persisted value always matches the wallpaper that was actually displayed.
- Optionally delegate palette generation to `wallpaper.applyCommand`, which receives the path as `$1`. By default it starts as soon as the crossfade starts, so palette generation and the wallpaper transition run in parallel. Set `wallpaper.applyCommandPhase` to `"display"` for hooks that must run only after the wallpaper is fully applied.
- The command runs asynchronously, one invocation at a time, with pending requests collapsed to the latest wallpaper and a 15 s timeout. When the executor is idle the command starts immediately; there is no fixed debounce.
- The picker keeps a fixed set of five cards and loads only the selected preview and its immediate neighbours; no thumbnail cache is generated.
- A valid external palette is preserved when the palette file is temporarily empty or malformed. A palette is adopted only when its command succeeded and it still belongs to the newest wallpaper request; late writes from an obsolete request are ignored. `theme.transitionDuration` (default 500 ms, `0`–`5000`) controls the single palette interpolation in `Theme`, shortened to the remaining crossfade time when possible. Changing either duration at runtime affects the next transition, not one already running.

## Capture

`src/services/media/CaptureService.qml` coordinates screenshots and recordings:

- Native region selection (preferred): `quickshell -c paraelio-shell ipc call capture screenshot` or `capture record` opens a full-screen selector backed by `ScreencopyView` (`src/components/printsc/RegionSelector.qml`). The selected region is captured in-process and saved to `$XDG_RUNTIME_DIR/paraelio-shell/native-*.png`; the popup then offers save/copy for a screenshot or start/stop for a recording.
- The selected geometry is passed to `wf-recorder` as an argument, so no handshake file is needed for recordings.
- `scripts/capture.sh` remains the legacy fallback: it selects a region with `slurp`, captures it with `grim`, writes the image path and geometry to `$XDG_RUNTIME_DIR/paraelio-shell/`, and calls the `open_screenshot`/`open_record` IPC actions.
- Screenshots are saved under `~/Pictures/paraelio-shell-*`; recordings under `~/Videos/paraelio-shell-*`.

## Clipboard

`src/services/system/Clipboard.qml` uses `cliphist` for history and `wl-copy` for copying. Decoded image entries are cached in `$XDG_CACHE_HOME/paraelio-shell/clipboard`.

## Persistent state

- Last played track: `$XDG_STATE_HOME/paraelio-shell/last-played.json`.
- Launcher command history: `$XDG_STATE_HOME/paraelio-shell/launcher-history.json`.
- Applied wallpaper: `$XDG_STATE_HOME/paraelio-shell/wallpaper.json`.
- Lyrics and cover colors are cached in memory per session.

## External scripts

No external script is required. `wallpaper.applyCommand` is an optional user-provided command, and the launcher runs commands only when the user explicitly asks for them.

## API sources

- GitHub contributions: `GitHubService` queries `github-contributions-api.jogruber.de` for `modules.gitHubContributions` (empty by default, which hides the calendar).
- Free games: `FreeGames` queries the GamerPower API.
- arXiv: `ArxivService` queries the arXiv Atom API for the configured category (`math.AG` by default).
- Project Euler: `EulerService` fetches a random problem page.

All of these require network access and use Qt's `XMLHttpRequest`; no `curl` or `python3` is needed. GitHub contributions also require `modules.gitHubContributions` to be set.
