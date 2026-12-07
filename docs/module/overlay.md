# Now-playing overlay

Full-screen MPRIS overlay under `src/components/overlay/`. It is loaded lazily by `shell.qml` and shown with `quickshell -c muse ipc call overlay toggle`.

## Files

| File | Responsibility |
|------|----------------|
| `Overlay.qml` | `PanelWindow`, backdrop, layout, keyboard handling, lyrics, toast |
| `ControlBar.qml` | Shuffle/previous/play/next/queue controls and palette |
| `ControlButton.qml` | Circular control with focus ring |
| `CoverArt.qml` | Circular cover with fallback |
| `CavaRing.qml` | 64-bar radial CAVA visualizer |
| `MiniCava.qml` | 16-bar linear CAVA visualizer used by the bar |
| `QueuePopup.qml` | ytm-player queue browser |
| `ShuffleIcon.qml` | Shuffle glyph |

## Behavior

- Backdrop uses the current cover, `MultiEffect` blur (max 64), 0.85 saturation, and a 35% black overlay.
- Cover size is 34% of the smaller screen dimension, capped at 460 px.
- Palette comes from `ColorExtractor` and animates over 240 ms.
- Lyrics come from `LyricsService` (LRCLIB) and follow the playback position.
- The overlay closes when the focused Hyprland workspace changes.
- `Esc` closes the queue first, then the overlay.

## Keyboard

`←`/`→` move focus across five controls; `Enter` activates; focus starts on play/pause. In the queue popup, `↑`/`↓` select and `Enter` jumps to the track.

## Queue

`QueuePopup.qml` runs:

- `ytm queue` to populate the list (signature check avoids rebuilding unchanged models).
- `ytm status` to identify the current track.
- `ytm play-index <n>` to jump to a track.

It refreshes every two seconds while open. Queue navigation requires a ytm-player build with `play-index`.

## Shuffle

`ControlBar.qml` reads `ytm status` and toggles shuffle through `hyprctl dispatch sendshortcut` using the configured window class, because ytm-player does not expose shuffle over MPRIS. If a player exposes `shuffleSupported`, the standard MPRIS property is used instead.

## IPC

`overlay` exposes `toggle`, `show`, `hide`, `next`, `previous`, `playpause`, `shuffle`, `queue`, and `status`. `status` returns JSON with player, palette, CAVA, and lyric state.
