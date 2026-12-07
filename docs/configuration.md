# Configuration

QuickMuse has no central config file. Behavior is configured through QML properties and through the external tools it calls.

## Colors and theme

- `src/services/Colors.qml` reads pywal's `~/.cache/wal/colors.json`. If the file is missing, it falls back to built-in defaults.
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

Set `bars = 16` in `quickmuse-bar.ini`. If the visualizer stays flat, run `cava -p <config>` in a terminal and adjust `[input] source` (see `pactl list sources short`).

## Music integration

- `src/components/overlay/ControlBar.qml` and `QueuePopup.qml` define `ytmBin`, the ytm-player executable.
- `src/services/media/MprisBridge.qml` defines `startScript` (`~/.config/hypr/scripts/start_ytm.sh`) for launching the player.
- Shuffle is toggled through `hyprctl dispatch sendshortcut` using `ytmWindowClass` (`com.reinhack.ytm` by default), because ytm-player does not expose shuffle over MPRIS.
- Queue navigation runs `ytm queue`, `ytm status`, and `ytm play-index`.

These paths and the window class are machine-specific.

## Wallpapers

`src/services/system/Wallpapers.qml`:

- Lists images from `~/.config/hypr/wallpapers`.
- Generates 440×248 thumbnails under `~/.cache/quickmuse/wallpaper-thumbs-v440`.
- Reads the current wallpaper from `~/.config/waypaper/config.ini`.
- Applies the selection with `waypaper --wallpaper <path>`.

## Capture

`src/services/media/CaptureService.qml` and `scripts/capture.sh` coordinate screenshots and recordings:

- `scripts/capture.sh` selects a region with `slurp`, captures it with `grim`, and writes the image path and geometry to `/tmp/quickmuse_image_path` and `/tmp/quickmuse_geometry`.
- The popup then reads those files and offers save/copy actions.
- Screenshots are saved under `~/Pictures/quickmuse-*`; recordings under `~/Videos/quickmuse-*`.

## Clipboard

`src/services/system/Clipboard.qml` uses `cliphist` for history and `wl-copy` for copying. Decoded image entries are cached in `/tmp/quickmuse-clipboard`.

## Persistent state

- Last played track: `~/.local/share/quickmuse/last-played.json` (or `$XDG_DATA_HOME/quickmuse`).
- Wallpaper thumbnails: `~/.cache/quickmuse`.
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

All of these require network access and `curl`; arXiv and Project Euler also run `python3`.
