# Launcher

Centered command palette implemented by `src/components/launcher/Launcher.qml`.

## Modes

| Query | Mode | Backend |
|-------|------|---------|
| *(empty or text)* | Application search | `Apps.search()` |
| `/`, `~`, `file://` | File search | `FileSearch.search()` |
| `=` | Calculator | `kalker` |
| `>` | Command runner | `ShellHistory.search()` |

## Behavior

- Application search uses subsequence scoring over desktop entries.
- File search debounces input before querying the filesystem.
- Calculator shows the result and copies it to the clipboard with `wl-copy` on `Enter`.
- Command mode lists shell history; `Shift+Enter` runs the command in `ghostty`, otherwise it runs in the background and posts the output with `notify-send`.
- Clicking a result activates it; hovering updates the selection.

## Keys

| Key | Action |
|-----|--------|
| `↑` / `↓` | Move selection |
| `PageUp` / `PageDown` | Move by five |
| `Enter` | Launch |
| `Shift+Enter` | Run in terminal (command mode) |
| `Esc` | Close |

## Dependencies

- `xdg-open` for files.
- `kalker` for calculator mode.
- `ghostty` for terminal commands.
- `wl-copy` and `notify-send` for output handling.

## IPC

`launcher` exposes `toggle`, `open`, and `close`.
