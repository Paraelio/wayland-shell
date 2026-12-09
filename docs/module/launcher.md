# Launcher

Centered command palette implemented by `src/components/launcher/Launcher.qml`.

## Modes

| Query | Mode | Backend |
|-------|------|---------|
| *(empty or text)* | Application search | `Apps.search()` |
| `/`, `~`, `file://` | File search | `FileSearch.search()` |
| `=` | Calculator | built-in `src/lib/expression.js` |
| `>` | Command runner | `ShellHistory.search()` |

## Behavior

- Application search uses subsequence scoring over desktop entries.
- File search debounces input and runs `find` with an explicit argument list (no shell).
- Calculator evaluates locally without `eval()` and copies the result to the clipboard with `wl-copy` on `Enter`.
- Command mode lists the shell's own history plus `$HISTFILE` when set; `Shift+Enter` runs the command in a resolved terminal, otherwise it runs in the background and posts the output through the internal notification channel.
- Executed commands are recorded in `$XDG_STATE_HOME/paraelio-shell/launcher-history.json`.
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
- `wl-copy` for copying calculator results.
- A terminal for terminal mode: `xdg-terminal-exec`, `$TERMINAL`, or one of `foot`, `kitty`, `alacritty`, `wezterm`.

## IPC

`launcher` exposes `toggle`, `open`, and `close`.
