# Configuration

QuickMuse works without a configuration file. Optional overrides live in
`${XDG_CONFIG_HOME:-~/.config}/quickmuse/config.json`; shipped defaults are in
`src/services/config/Defaults.qml`. Unknown keys and invalid values are ignored
with a warning, and the file is never created automatically.

```json
{
  "version": 1,
  "theme": { "fontScale": 1.25, "barScale": 1.25, "externalPalettePath": "" },
  "modules": { "apiHub": false, "cava": "auto", "clipboard": "auto", "capture": "auto" },
  "launcher": { "shellHistory": true, "maxHistory": 200 },
  "wallpaper": { "directory": "", "applyCommand": "" },
  "capture": { "screenshotDirectory": "", "videoDirectory": "" }
}
```

`"auto"` enables a module only when its capability probe succeeds. Set it to
`false` to disable it or `true` to require it. The full schema and validation
rules are in `src/lib/config.js`.

## XDG directories

| Purpose | Path |
|---------|------|
| Config | `${XDG_CONFIG_HOME:-~/.config}/quickmuse/config.json` |
| State | `${XDG_STATE_HOME:-~/.local/state}/quickmuse/` |
| Cache | `${XDG_CACHE_HOME:-~/.cache}/quickmuse/` |
| Runtime | `${XDG_RUNTIME_DIR:-/tmp}/quickmuse/` (mode 0700) |
| Screenshots | `$XDG_PICTURES_DIR` or `~/Pictures` |
| Recordings | `$XDG_VIDEOS_DIR` or `~/Videos` |

## Native system services

Audio, Bluetooth, networking, power profiles and Hyprland dispatch use Quickshell's native `Pipewire`, `Bluetooth`, `Networking`, `UPower` and `Hyprland` modules. No `pactl`, `wpctl`, `nmcli`, `bluetoothctl` or `hyprctl` process is spawned by the shell.

CLI tools remain only where there is no native API: `cava` (spectrum), ImageMagick (palette and thumbnails), capture tools, `cliphist`/`wl-clipboard`, `brightnessctl`, `waypaper`, `kalker`, `fd`, and the ytm-player binary.

## Colors and theme

- `src/services/Colors.qml` reads the palette from `theme.externalPalettePath`
  when set, otherwise pywal's `~/.cache/wal/colors.json`. If neither exists, it
  falls back to built-in defaults.
- `src/services/Theme.qml` centralizes fonts, Nerd Font glyphs, sizes, and semantic colors. `fontScale` and `barScale` control density; both default to `1.25`.
- The shell requests the Papirus-Dark icon theme with `//@ pragma IconTheme Papirus-Dark` in `shell.qml`.
- Text uses FiraCode Nerd Font Propo for glyphs and Noto Sans for prose.

## CAVA

Two separate CAVA configs are used:

| Config | Consumer | Bars |
|--------|----------|------|
| `~/.config/cava/quickshell.ini` | `src/components/overlay/CavaRing.qml` | 64 |
| `~/.config/cava/quickmuse-bar.ini` | `src/components/overlay/MiniCava.qml` | 16 |

Both configs must produce raw ASCII frames with values separated by `;` in the 0–100 range. Minimal example:

```ini
[general]
bars = 64
framerate = 60
sensitivity = 100

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100

[input]
method = pipewire
source = auto
```

Set `bars = 16` in `quickmuse-bar.ini`. If the visualizer stays flat, run `cava -p <config>` in a terminal and adjust `[input] source` (inspect nodes with `pw-cli ls Node`).

## Music integration

- `src/components/overlay/ControlBar.qml` and `QueuePopup.qml` define `ytmBin`, the ytm-player executable.
- `src/services/media/MprisBridge.qml` defines `startScript` (`~/.config/hypr/scripts/start_ytm.sh`) for launching the player.
- Shuffle is toggled through `hyprctl dispatch sendshortcut` using `ytmWindowClass` (`com.reinhack.ytm` by default), because ytm-player does not expose shuffle over MPRIS.
- Queue navigation runs `ytm queue`, `ytm status`, and `ytm play-index`.

These paths and the window class are machine-specific.

## Wallpapers

`src/services/system/Wallpapers.qml`:

- Lists images from `~/.config/hypr/wallpapers`.
- Generates 440×248 thumbnails under `$XDG_CACHE_HOME/quickmuse/wallpaper-thumbs-v440`.
- Reads the current wallpaper from `~/.config/waypaper/config.ini`.
- Applies the selection with `waypaper --wallpaper <path>`.

## Capture

`src/services/media/CaptureService.qml` and `scripts/capture.sh` coordinate screenshots and recordings:

- `scripts/capture.sh` selects a region with `slurp`, captures it with `grim`, and writes the image path and geometry to `$XDG_RUNTIME_DIR/quickmuse/`.
- The popup then reads those files and offers save/copy actions.
- Screenshots are saved under `~/Pictures/quickmuse-*`; recordings under `~/Videos/quickmuse-*`.

## Clipboard

`src/services/system/Clipboard.qml` uses `cliphist` for history and `wl-copy` for copying. Decoded image entries are cached in `$XDG_RUNTIME_DIR/quickmuse/clipboard`.

## Persistent state

- Last played track: `$XDG_STATE_HOME/quickmuse/last-played.json` (default `~/.local/state/quickmuse`).
- Wallpaper thumbnails: `$XDG_CACHE_HOME/quickmuse`.
- Lyrics and cover colors are cached in memory per session.

## External scripts

Several actions call scripts outside this repository:

- `~/.config/waybar/scripts/performance-status.sh`
- `~/.config/waybar/scripts/performance-cycle.sh`
- `~/.config/waybar/scripts/bluetooth-toggle.sh`
- `~/.config/waybar/scripts/powermenu.sh`
- `~/.config/hypr/scripts/start_ytm.sh`

If a script is missing, the corresponding action is empty or falls back to a direct command where the QML defines one.

## API sources

- GitHub contributions: `GitHubService` queries `github-contributions-api.jogruber.de` for the configured username (`caetanoag` by default).
- Free games: `FreeGames` queries the GamerPower API.
- arXiv: `ArxivService` queries the arXiv Atom API for the configured category (`math.AG` by default).
- Project Euler: `EulerService` fetches a random problem page.

All of these require network access and use Qt's `XMLHttpRequest`; no `curl` or `python3` is needed. GitHub contributions also require `modules.gitHubContributions` to be set.
