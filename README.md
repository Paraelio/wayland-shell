# QuickMuse

**An immersive now-playing overlay for Hyprland, built with Quickshell.**

Turn whatever is playing into a full-screen stage: the current track's cover stretched and blurred as backdrop, synced lyrics with accent-colored outline, a radial CAVA visualizer around a circular cover, and media controls with keyboard navigation. Tuned for the [`ytm-player`](https://github.com/peternaame-boop/ytm-player) ecosystem on Hyprland, and compatible with any player that exposes MPRIS.

<!-- screenshot: once you have one, replace this comment with
     ![QuickMuse preview](docs/preview.png) -->

## Features

- **Full-screen backdrop** — current cover art stretched and blurred (`MultiEffect`, 64px blur radius, desaturated 85%) with a darkening layer for contrast. Falls back to a solid color while the cover loads.
- **Circular cover art** — up to 460px, with soft shadow. Source is upscaled to 720×720 on the fly by rewriting the CDN URL.
- **Radial CAVA visualizer** — 64 bars drawn around the cover, live from the audio sink. Runs only while the overlay is visible.
- **Synced lyrics** — fetched from [LRCLIB](https://lrclib.net) and matched against the current MPRIS playback position. Displayed with a text outline in the cover's dominant accent color.
- **Adaptive palette** — the overlay's accent color (buttons, lyrics outline, active-row highlight in the queue) is extracted from the current cover art via ImageMagick, with smooth 240ms color transitions between tracks.
- **Keyboard-driven controls** — `←`/`→` move the focus ring across five buttons (shuffle, previous, play/pause, next, queue); `Enter` activates. Focus starts on play/pause, so a bare `Enter` on open toggles playback.
- **Navigable queue** — the queue popup reads the ytm-player's actual queue, highlights the current track, dims tracks already played, and lets you jump to any position with `↑`/`↓` + `Enter` (via `ytm play-index`, see [Requirements](#requirements)).
- **High-DPI friendly** — cover and queue thumbnails are upscaled from the 120px MPRIS default to 720×720, removing the pixelation the stock ytm-player exhibits.

## Requirements

| Component | Minimum | Notes |
|-----------|---------|-------|
| **Quickshell** | 0.3.2 | Tested against 0.3.2 |
| **Qt** | 6.7 | `MultiEffect` for blur; tested on 6.12 |
| **Hyprland** | 0.56 | `sendshortcut` (used for shuffle) requires 0.35+ |
| **cava** | any recent | Fed via `~/.config/cava/quickshell.ini`, raw output |
| **ImageMagick** | any recent | Dominant-color extraction |
| **ytm-player** | v2.1.0 + patch | See [Patching ytm-player](#patching-ytm-player) |
| **jq, curl** | any recent | Fetch lyrics, inspect MPRIS |
| **PipeWire** or **PulseAudio** | any | With a monitor sink visible to CAVA |

On Arch Linux:

```bash
sudo pacman -S --needed quickshell cava imagemagick jq curl
```

> **Not Arch?** Quickshell ships for NixOS, Fedora, Debian/Ubuntu, openSUSE, Gentoo, Guix, and Void. Install via your distro's package manager and skip the `pacman` line above.

## Installation

### 1. Clone into the Quickshell config directory

QuickMuse follows Quickshell's named-config convention. The entry point must be named `shell.qml`:

```bash
git clone https://github.com/<you>/quickmuse.git ~/.config/quickshell/quickmuse
```

### 2. Patch ytm-player (one-time, until upstream merges it)

The queue navigation relies on a `ytm play-index <n>` subcommand that **ytm-player does not ship yet**. A pending upstream PR adds it in three small changes. See [`docs/ytm-player-patch.md`](docs/ytm-player-patch.md) for the exact diff.

Short version:

```bash
git clone https://github.com/peternaame-boop/ytm-player.git ~/Projects/ytm-player
cd ~/Projects/ytm-player
python -m venv .venv
./.venv/bin/pip install -e .
# apply the 3 edits from docs/ytm-player-patch.md
```

Then verify:

```bash
pkill -x ytm
./.venv/bin/ytm &
sleep 2
./.venv/bin/ytm play-index 4   # → "Playing track at index 4."
```

### 3. Point QuickMuse at the patched binary

The Quickshell process **does not inherit shell aliases**. If you rely on `alias ytm=...` in your `.zshrc`, the QML `Process` will not see it. Set an absolute path in `QueuePopup.qml` and `ControlBar.qml`:

```qml
property string ytmBin: "/home/<you>/Projects/ytm-player/.venv/bin/ytm"
```

Alternatively, install with `pipx` so a real symlink lands in `~/.local/bin/ytm` (inherited by Hyprland via the system PATH):

```bash
pipx install --force --editable ~/Projects/ytm-player
```

### 4. Start the TUI from the patched venv

The IPC server loads its command whitelist at startup — editing `ipc.py` while a TUI is running has no effect. Your launcher script (usually `~/.config/hypr/scripts/start_ytm.sh`) must invoke the **venv binary**, not `ytm` from `$PATH`:

```bash
#!/usr/bin/env bash
pkill -x ytm 2>/dev/null
sleep 0.3
exec ghostty --class=com.reinhack.ytm -e "$HOME/Projects/ytm-player/.venv/bin/ytm"
```

The `--class` value is used by the shuffle shortcut (`sendshortcut`) and can be anything — just keep it consistent with `ControlBar.qml`'s `ytmWindowClass`.

### 5. Start Quickshell

```bash
quickshell -c quickmuse
```

Add to `~/.config/hypr/hyprland.conf`:

```ini
exec-once = quickshell -c quickmuse
bind = SUPER, M, exec, quickshell -c quickmuse ipc call overlay toggle
```

## Usage

| Key | Action |
|-----|--------|
| `SUPER+M` | Toggle the overlay |
| `←` / `→` | Move the focus ring across the control buttons |
| `Enter` | Activate the focused button (default focus: play/pause) |
| `Esc` | Close the queue popup (if open), otherwise the overlay |

In the queue popup:

| Key | Action |
|-----|--------|
| `↑` / `↓` | Move the selection |
| `Enter` / click | Jump to the selected track (`ytm play-index <n>`) |
| `Esc` | Close the popup and return focus to the controls |

### IPC

QuickMuse exposes an `overlay` IPC target:

```bash
quickshell -c quickmuse ipc call overlay toggle
quickshell -c quickmuse ipc call overlay hide
quickshell -c quickmuse ipc call overlay status     # JSON
quickshell -c quickmuse ipc call overlay playpause
quickshell -c quickmuse ipc call overlay next
quickshell -c quickmuse ipc call overlay previous
quickshell -c quickmuse ipc call overlay shuffle
quickshell -c quickmuse ipc call overlay queue
```

Note: `ipc call overlay show` collides with the `show` subcommand of the Quickshell CLI. Use `--`:

```bash
quickshell -c quickmuse ipc call overlay -- show
```

`hide`, `toggle`, and the playback commands work without `--`.

## Configuration

### CAVA

QuickMuse reads `~/.config/cava/quickshell.ini`. Recommended:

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

If the bars stay flat, run `cava -p ~/.config/cava/quickshell.ini` in a terminal and adjust `[input] source` to the correct monitor (see `pactl list sources short`).

### Binary path and window class

In `QueuePopup.qml` and `ControlBar.qml`:

```qml
property string ytmBin: "/path/to/ytm-player/.venv/bin/ytm"
```

In `ControlBar.qml`:

```qml
property string ytmWindowClass: "com.reinhack.ytm"
property string shuffleShortcutMod: "CTRL"
property string shuffleShortcutKey: "S"
```

The window class must match the Ghostty (or other terminal) that runs `ytm`. Confirm with:

```bash
hyprctl clients | grep -i "class:"
```

## How it works

QuickMuse consumes MPRIS for metadata and basic controls, and talks to the ytm-player over its local Unix-socket IPC for queue and shuffle operations.

### Backdrop

The cover art is fetched at high resolution (720×720 via `services/Thumb.js`), stretched across the screen (`Image.PreserveAspectCrop`), blurred with `MultiEffect` (`blur: 1.0`, `blurMax: 64`, `saturation: 0.85`), and darkened with a 35% black layer for contrast. A solid `#0a0a11` `Rectangle` sits underneath as a fallback.

### Cover art

A `ClippingRectangle` with a `MultiEffect` shadow, scaled to 34% of the smaller screen dimension (capped at 460px).

### CAVA ring

`CavaRing.qml` spawns a `cava` process only while the overlay is visible and reads its raw output line-by-line via `SplitParser`. Bars are drawn radially around the cover. On hide, the process receives SIGTERM — no orphaned `cava` remains.

### Lyrics

`LyricsService.qml` queries `lrclib.net` with artist and title from MPRIS, caches the result per-track, and drives a `Timer` that matches the current playback position to the corresponding `[mm:ss.xx]` line. The active line is rendered with `style: Text.Outline` and `styleColor: controls.accent`, so the outline picks up the cover's dominant color.

### Palette

`ColorExtractor.qml` runs `magick <cover> -resize 1x1 txt:-` (via `Process`), caches the resulting color per URL, and derives:

- `dominant` — the raw color
- `accent` — the raw color, possibly adjusted
- `backgroundStart` / `backgroundEnd` — tonal gradient stops
- `contentColor` / `topContentColor` — text colors with contrast adaptation

Each color property transitions over 240ms with `ColorAnimation` when the track changes.

### Keyboard focus

The root `Item` in `Overlay.qml` captures key events and dispatches to `ControlBar.qml`:

- `moveFocus(±1)` updates `focusedIndex` with wrap-around
- `activateFocused()` dispatches to shuffle / previous / playPause / next / queue by index

`ControlButton.qml` renders a 2px white ring at `anchors.margins: -4` when `focused` is true. `focusedIndex` resets to 2 (play/pause) whenever the overlay opens.

When the queue popup closes, `Connections` on `queuePopup.onOpenedChanged` restores focus to the root `Item` — without it, the Qt focus is orphaned and keyboard navigation stops working until reopen.

### Queue

`QueuePopup.qml` fires two `Process` instances on open and every 2 seconds after:

- `ytm queue` → populates `queueItems` via a signature check (`length + video_ids`) so the `ListView` model isn't rebuilt on unchanged data
- `ytm status` → extracts `track.video_id` and matches it against `queueItems` to highlight the correct row

Enter/click dispatches `ytm play-index <n>`, followed by a 250ms delayed refresh so the status query catches up with the new current track.

### Shuffle

ytm-player does not expose `Shuffle` over MPRIS. QuickMuse reads state via `ytm status` (`shuffle: boolean`) and toggles via `hyprctl dispatch sendshortcut "CTRL, S, class:^(<class>)$"` — the `Ctrl+S` keybinding of the ytm TUI. `sendshortcut` does not steal focus.

If a future player publishes `Shuffle` via MPRIS, the code checks `player.shuffleSupported` first and uses the standard property when available.

## Project layout

```text
quickmuse/
├── shell.qml                 # ShellRoot, IpcHandler, LazyLoader
├── Overlay.qml               # PanelWindow, layout, backdrop, keyboard handlers
├── components/
│   ├── CavaRing.qml
│   ├── ControlBar.qml        # controls, focus ring, shuffle integration
│   ├── ControlButton.qml     # circular button with focus outline
│   ├── CoverArt.qml
│   ├── ShuffleIcon.qml
│   └── QueuePopup.qml
├── services/
│   ├── MprisBridge.qml       # reactive player selection
│   ├── ColorExtractor.qml
│   ├── LyricsService.qml
│   └── Thumb.js              # CDN thumbnail upscale helper
└── assets/
    └── placeholder.png
```

## Troubleshooting

Common issues are documented in [`docs/troubleshooting.md`](docs/troubleshooting.md), including:

- `unknown command: play_index` (stale TUI or wrong `ytmBin`)
- Arrow keys stop working after the queue popup closes
- `Enter` not toggling playback on open
- Flat CAVA bars
- Blurry covers
- Missing lyrics

## Limitations

- **Queue navigation requires the ytm-player patch.** Other MPRIS players do not expose `TrackList` in practice (Spotify, Firefox, mpv all skip it), so the queue popup will show "Queue unavailable" for them.
- **Shuffle depends on the ytm-player TUI's `Ctrl+S` binding** and `hyprctl sendshortcut`. If the keybinding ever changes upstream, update `ControlBar.qml`.
- **Lyrics depend on LRCLIB having a synced version** of the current track. If unavailable (or the network is down), the line is silently hidden.
- **The backdrop is intentionally opaque** — Hyprland's `layerrule = blur` has no effect on an opaque surface, and QuickMuse does not rely on it.
- **Remote thumbnails** require network access; on failure, the placeholder is used.

## Roadmap

- [ ] Abstract the queue provider (currently ytm-player-specific) so other players can supply a queue via plugin (e.g. SQLite for Limusic, `ytmusicapi` for any yt-client).
- [ ] Submit `play-index` upstream (PR pending) and drop the local patch requirement.
- [ ] Optional: package as Flatpak for users on non-Arch distros.
- [ ] Explore a native mpv-backed player built entirely in Quickshell — no external player dependency.

## Contributing

Bug reports and pull requests are welcome. Before opening a PR:

```bash
# From the patched ytm-player clone
ruff format src/ tests/
ruff check src/ tests/
pytest tests/
```

And for QuickMuse itself, manually test the changed surface on a Hyprland session with an active ytm-player queue.

## Acknowledgments

- [Quickshell](https://quickshell.org) — the QML shell framework everything runs on
- [ytm-player](https://github.com/peternaame-boop/ytm-player) — the YouTube Music TUI QuickMuse is tuned for
- [LRCLIB](https://lrclib.net) — free synced lyrics API
- [cava](https://github.com/karlstav/cava) — the audio visualizer behind the ring

## License

MIT — see [LICENSE](LICENSE).