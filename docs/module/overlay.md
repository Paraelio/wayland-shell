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
| `QueuePopup.qml` | Explicit "queue unsupported" panel |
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

MPRIS does not expose a portable playback queue, so `QueuePopup.qml` no longer shells out to a player. It shows the current track and an explicit "queue browsing is not supported" message. Playback controls and metadata remain available.

## Shuffle

`ControlBar.qml` uses the standard MPRIS `shuffle` property when `shuffleSupported` is true. Otherwise the shuffle control reports that the player does not support it; no compositor shortcut or player-specific binding is used.

## IPC

`overlay` exposes `toggle`, `show`, `hide`, `next`, `previous`, `playpause`, `shuffle`, `queue`, and `status`. `status` returns JSON with player, palette, CAVA, and lyric state.
