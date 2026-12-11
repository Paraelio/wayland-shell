# IPC and keyboard reference

## IPC

All surfaces are controlled through the Quickshell IPC interface:

```bash
quickshell -c paraelio-shell ipc call <target> <action>
```

| Target | Actions | Surface |
|--------|---------|---------|
| `overlay` | `toggle`, `show`, `hide`, `next`, `previous`, `playpause`, `shuffle`, `queue`, `status` | Now-playing overlay |
| `capture` | `screenshot`, `record`, `open_screenshot`, `open_record` | Native region selection, or the legacy handshake popup |
| `apihub` | `toggle`, `open`, `close` | API hub |
| `notifications` | `toggle`, `open`, `close`, `clear`, `dnd` | Notification center |
| `controlcenter` | `toggle`, `open`, `close` | Control center |
| `launcher` | `toggle`, `open`, `close` | Launcher |
| `powermenu` | `toggle`, `open`, `close` | Power menu |
| `clipboard` | `toggle`, `open`, `close` | Clipboard picker |
| `wallpaper` | `toggle`, `open`, `close` | Wallpaper picker |
| `btpicker` | `toggle`, `open`, `close` | Bluetooth picker |
| `wifipicker` | `toggle`, `open`, `close` | Wi-Fi picker |
| `contextmenu` | `toggle`, `open`, `close` | Context menu |
| `settings` | `toggle`, `open`, `close`, `status` | Settings panel (SDDM login themes) |
| `capabilities` | `status` | Capability report (JSON) |

`overlay status` returns JSON with the current player, palette, CAVA state, and lyric state.

`settings status` returns JSON with SDDM detection, helper/preview availability,
the effective `Current`/`ThemeDir` and their source files, conflicts, external
overrides, theme count and the active theme. `settings toggle` and `open` do
nothing when the login-theme section is disabled.

`overlay show` collides with the Quickshell CLI `show` subcommand; separate the arguments:

```bash
quickshell -c paraelio-shell ipc call overlay -- show
```

## Keyboard navigation

### Now-playing overlay

| Key | Action |
|-----|--------|
| `←` / `→` | Move the focus ring across shuffle, previous, play/pause, next, queue |
| `Enter` | Activate the focused control |
| `Esc` | Close the queue popup if open, otherwise close the overlay |

Focus starts on play/pause when the overlay opens.

### Queue popup

| Key | Action |
|-----|--------|
| `Esc` | Close the popup |

The queue panel is informational: MPRIS has no portable queue API, so there is no track selection.

### Launcher

| Key | Action |
|-----|--------|
| `↑` / `↓` | Move selection |
| `PageUp` / `PageDown` | Move by five |
| `Enter` | Launch selection |
| `Shift+Enter` | Run command in a terminal (command mode) |
| `Esc` | Close |

Query prefixes:

| Prefix | Mode |
|--------|------|
| *(none)* | Application search |
| `/`, `~`, `file://` | File search |
| `=` | Calculator (built-in); `Enter` copies the result |
| `>` | Command runner with shell-history suggestions |

### Settings

| Key | Action |
|-----|--------|
| `↑` / `↓` | Select the theme one row above or below |
| `←` / `→` | Select the previous or next theme in the same row |
| `Enter` | Apply the selected theme through Polkit |
| `Backspace` | Start or stop the selected theme's preview while the panel has focus |
| `Esc` | Close the settings panel |

The settings panel opens fullscreen by default. The greeter preview takes
keyboard focus in its own fullscreen window. Closing the preview returns to
the settings panel.

### Pickers

| Surface | Keys |
|---------|------|
| Wi-Fi | `↑`/`↓`, `Enter` connect/disconnect, `Esc`; password field: `Enter` submit, `Esc` back |
| Bluetooth | `↑`/`↓`, `Enter` pair/connect/disconnect, `Esc` |
| Clipboard | `↑`/`↓`, `Enter` copy, `Delete` remove entry, `Esc` |
| Wallpaper | `←`/`→`, `Enter` apply, `Esc` |

### Other surfaces

| Surface | Keys |
|---------|------|
| Power menu | Arrows, `Enter`, `Esc`; reboot/shutdown require confirmation |
| Context menu | Arrows, `Enter`, `Esc` |
| API hub | `Tab`/`Shift+Tab` change category, `←`/`→` change API, `↑`/`↓` select item, `Enter` activate, `Esc` close |
| Control center | `Esc` |
| Notification center | `Esc` |
| Capture popup | `Esc` |

## Hyprland bind examples

```ini
bind = SUPER, Space, exec, quickshell -c paraelio-shell ipc call launcher toggle
bind = SUPER, C, exec, quickshell -c paraelio-shell ipc call controlcenter toggle
bind = SUPER, N, exec, quickshell -c paraelio-shell ipc call notifications toggle
bind = SUPER, M, exec, quickshell -c paraelio-shell ipc call overlay toggle
bind = SUPER, V, exec, quickshell -c paraelio-shell ipc call clipboard toggle
bind = SUPER, W, exec, quickshell -c paraelio-shell ipc call wallpaper toggle
```
