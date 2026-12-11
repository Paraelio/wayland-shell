# Usage

Paraelio Shell runs as a Quickshell configuration named `paraelio-shell`. Every surface is
opened with IPC, so the same action works from a keybinding, a mouse binding, a
script or a terminal:

```bash
quickshell -c paraelio-shell ipc call <target> <action>
```

Most targets accept `toggle`, `open` and `close`. This page describes what each
surface does and how to operate it; the exhaustive action and key tables are in
[IPC and keyboard reference](ipc.md).

## Top bar

The bar is always visible and groups its widgets by function.

| Area | Interaction |
|------|-------------|
| Music widget | Previous, play/pause and next buttons; cover, title and mini visualizer |
| Workspaces | Click to switch; mouse wheel cycles through workspaces |
| Clock | Click to toggle between time and date |
| Volume | Click opens the control center; right-click mutes; wheel changes volume |
| CPU, RAM, profile | System status; the profile comes from power-profiles-daemon |
| Network | Click opens the Wi-Fi picker |
| Battery | UPower status |
| Bluetooth | Click opens the Bluetooth picker; right-click toggles the adapter |
| Notifications | Click opens the notification center; right-click toggles Do Not Disturb |
| Power | Opens the power menu |

The music widget only appears while an MPRIS player is available.

## Control center

```bash
quickshell -c paraelio-shell ipc call controlcenter toggle
```

The right-side panel contains:

- Volume slider with mute and output-device selection.
- Per-application volume rows.
- Brightness slider (requires `brightnessctl` and a backlight device).
- Wi-Fi, Bluetooth and Do Not Disturb toggles.
- Idle inhibition ("Idle off") while you need the session to stay awake.
- Shortcuts to the network, device and clipboard pickers.
- RAM and disk rings.
- A GitHub contributions calendar when `modules.gitHubContributions` is set.
- Lock and power buttons.

`Esc` or a click outside closes it.

## Settings

```bash
quickshell -c paraelio-shell ipc call settings toggle
```

The panel is an exclusive floating window with a sidebar. Its first section,
**Tela de login**, manages SDDM themes: it lists system and personal themes with
previews, shows the effective `Current`/`ThemeDir` and any configuration
conflict, and offers apply, manual greeter preview, install and remove actions.
Privileged actions use the optional `paraelio-sddm-helper` through Polkit. On
Hyprland the window is floated, sized and centered when it opens.

`Esc` or the compositor's close shortcut closes the panel. The greeter preview
opens fullscreen above it and is not hidden by an always-on-top panel. When
SDDM is not installed the section explains that and the rest of the shell is
unaffected. See [SDDM login themes](sddm.md) for setup and the security model.

## Launcher

```bash
quickshell -c paraelio-shell ipc call launcher toggle
```

| Query | Mode | Notes |
|-------|------|-------|
| Text or empty | Applications | Subsequence search over desktop entries |
| `/`, `~`, `file://` | Files | Searches below the typed directory |
| `=` | Calculator | Evaluates locally; `Enter` copies the result |
| `>` | Commands | Suggests commands from shell history |

Keys: `↑`/`↓` select, `PageUp`/`PageDown` move by five, `Enter` launches, `Esc`
closes. In command mode, `Shift+Enter` runs the command in a terminal; without
it the command runs in the background and its output arrives as a notification.
Executed commands are kept in the launcher history.

File search needs `find`. Opening a file needs `xdg-open`. Copying a calculator
result needs `wl-copy`.

## Notifications

Paraelio Shell is the notification daemon. Toasts appear in the top-right corner;
hovering a toast pauses its expiration. Clicking a card invokes the sender's
default action, or dismisses the notification when there is none. Action buttons
appear when the sender provides them.

Open the history:

```bash
quickshell -c paraelio-shell ipc call notifications toggle
```

The center groups notifications by application. Click a group to expand or
collapse it, use the group close button to dismiss that application's
notifications, and `Clear all` to dismiss everything and clear the history. The
bell button toggles Do Not Disturb, which archives non-critical notifications
silently; critical ones still appear. `Esc` closes the center.

```bash
quickshell -c paraelio-shell ipc call notifications dnd    # toggle Do Not Disturb
quickshell -c paraelio-shell ipc call notifications clear  # clear archived history
```

Toast lifetime, count and animation are configured under `notifications` in
`config.json`; see the [configuration reference](config/README.md#notifications).

## Pickers

| Picker | IPC target | Keys |
|--------|------------|------|
| Wi-Fi | `wifipicker` | `↑`/`↓`, `Enter` connect or disconnect, `Esc`; password field: `Enter` submits, `Esc` goes back |
| Bluetooth | `btpicker` | `↑`/`↓`, `Enter` pair, connect or disconnect, `Esc` |
| Clipboard | `clipboard` | `↑`/`↓`, `Enter` copies, `Delete` removes an entry, `Esc` |
| Wallpaper | `wallpaper` | `←`/`→`, `Enter` applies, `Esc` |

Wi-Fi and Bluetooth use NetworkManager and BlueZ through Quickshell. Clipboard
history requires `cliphist` and `wl-clipboard`.

## Wallpaper picker

```bash
quickshell -c paraelio-shell ipc call wallpaper toggle
```

The picker shows a carousel of images from `wallpaper.directory`. When the
setting is empty it uses your XDG Pictures directory. The selection is drawn by
Paraelio Shell's own background layer-shell surface and persisted across sessions.

To integrate an external wallpaper daemon or palette generator, set
`wallpaper.applyCommand`; it receives the chosen path as `$1` and can run in
parallel with the crossfade or after it. See
[Configuration](configuration.md#wallpapers).

## Now-playing overlay

```bash
quickshell -c paraelio-shell ipc call overlay toggle
```

The overlay shows the current MPRIS track with a blurred cover backdrop, circular
cover, radial CAVA visualizer, synced lyrics and a palette extracted from the
cover. `←`/`→` move the focus ring, `Enter` activates the focused control, and
`Esc` closes the queue popup first and then the overlay. The overlay closes when
the focused Hyprland workspace changes.

- `overlay next`, `previous`, `playpause` and `shuffle` control playback.
- `overlay queue` explains that MPRIS has no portable queue API.
- `overlay status` returns JSON with the player, palette, CAVA and lyric state.

## Screen capture

```bash
quickshell -c paraelio-shell ipc call capture screenshot
quickshell -c paraelio-shell ipc call capture record
```

Both open a full-screen region selector. After selecting a region, a popup
offers `Copy` and `Save` for screenshots, or `Record` with microphone, system
audio and mouse-capture toggles. Recordings use `wf-recorder`; screenshots need
only `wl-copy` to be copied. Output goes to `$XDG_PICTURES_DIR` or
`$XDG_VIDEOS_DIR` with a `paraelio-shell-` prefix.

## OSD

The bottom-center pill shows volume or brightness changes. It needs no
interaction and hides automatically; mute state changes its icon and color.
Brightness detection uses `/sys/class/backlight`, so it does not require
`brightnessctl` to display.

## Power and context menus

```bash
quickshell -c paraelio-shell ipc call powermenu toggle
quickshell -c paraelio-shell ipc call contextmenu toggle
```

The power menu offers lock, suspend, reboot, shutdown, logout and cancel with
arrow keys and `Enter`; reboot and shutdown ask for confirmation. Lock uses
`hyprlock`, then `swaylock`, then `loginctl lock-session`.

The context menu is a grid of shortcuts to the launcher, control center,
notifications, Wi-Fi, Bluetooth, wallpaper, clipboard, API hub and power menu.

## API hub

```bash
quickshell -c paraelio-shell ipc call apihub toggle
```

The API hub is empty by default. Enable one or more modules in `config.json`:

```json
{
  "modules": {
    "freeGames": true,
    "arxiv": true,
    "euler": true
  }
}
```

Free Games uses the GamerPower feed, arXiv uses its Atom API and Project Euler
fetches a random problem. Keys: `Tab`/`Shift+Tab` switch category, `←`/`→`
switch API, `↑`/`↓` select an item, `Enter` activates and `Esc` closes.

## Related documentation

- [Installation](installation.md) — dependencies, autostart, updates.
- [Troubleshooting](troubleshooting.md) — when a surface or tool does not work.
- [Configuration](configuration.md) — palettes, CAVA, wallpapers, persistence.
- [IPC and keyboard reference](ipc.md) — every target, action and shortcut.
