# Troubleshooting

Start with the runtime report:

```bash
quickshell -c paraelio-shell ipc call capabilities status
```

It returns JSON with the detected optional tools and the PipeWire, Bluetooth,
networking and UPower services. A `false` value explains most missing features.

Run the shell in a terminal to see diagnostics:

```bash
quickshell -c paraelio-shell
```

When it is started with `exec-once`, stop that instance before running it
manually so two notification servers do not compete for the same D-Bus name.

## The shell does not start

- Check the Quickshell version: `quickshell --version`. Paraelio Shell needs 0.3.2 or
  newer with Qt 6 and `QtQuick.Effects`.
- Confirm the repository is at `~/.config/quickshell/paraelio-shell` and that the
  directory contains `shell.qml`. Quickshell only discovers configurations as
  `<config dir>/quickshell/<name>/shell.qml`.
- Confirm the argument matches the directory: `quickshell -c paraelio-shell`.
- Read the QML errors printed on startup. A syntax error in one component
  prevents that surface from loading.

Paraelio Shell requires Hyprland on Wayland. It does not run on X11 or on a
compositor without layer-shell support.

## IPC commands do nothing

- The target must be one of the names in
  [IPC and keyboard reference](ipc.md#ipc).
- The configuration argument is required on every call:
  `quickshell -c paraelio-shell ipc call launcher toggle`.
- `overlay show` collides with the Quickshell CLI `show` subcommand. Separate
  the arguments: `quickshell -c paraelio-shell ipc call overlay -- show`.
- The API hub ignores `open` and `toggle` while `modules.apiHub` is `false`.

## Notifications do not appear

- Another daemon may own `org.freedesktop.Notifications`, for example `mako`,
  `dunst`, another Quickshell instance or a desktop environment's notification
  service. The log reports
  `Could not register notification server at org.freedesktop.Notifications`.
  Stop the other daemon and restart Paraelio Shell.
- Do Not Disturb may be on. Toggle it with
  `quickshell -c paraelio-shell ipc call notifications dnd`; critical notifications still
  appear while DND is enabled.
- `notifications.maxToasts` set to `0` disables toast popups but keeps history.
  Open the center with `quickshell -c paraelio-shell ipc call notifications toggle`.
- Notification sounds need `canberra-gtk-play` or `paplay`. Sound is skipped for
  low-urgency notifications.

## Optional features are missing

Install the tool for the feature you need; the shell does not start external
daemons on its own.

| Symptom | Check |
|---------|-------|
| No visualizer | `cava` is installed and `modules.cava` is not `false` |
| Clipboard picker is empty | `cliphist` and `wl-clipboard` are installed and `cliphist` has entries |
| Clipboard copy fails | `wl-copy` is installed |
| Brightness slider does nothing | `brightnessctl` is installed and the backlight is writable |
| Recording is unavailable | `wf-recorder` is installed |
| Screenshot copy fails | `wl-copy` is installed |
| Lock does nothing | `hyprlock`, `swaylock` or `loginctl` is available |
| Command mode has no terminal | Set `$TERMINAL` or install `xdg-terminal-exec`, `foot`, `kitty`, `alacritty` or `wezterm` |
| Files do not open from the launcher | `xdg-open` is installed |
| File search returns nothing | `find` is installed and the typed directory exists |

Legacy `scripts/capture.sh` additionally needs `grim` and `slurp`; the built-in
capture flow does not.

## Network, Bluetooth or battery are empty

These widgets are backed by system services:

- Wi-Fi needs NetworkManager running and accessible over D-Bus.
- Bluetooth needs BlueZ and an adapter. When there is no adapter, the picker and
  bar widget stay empty.
- Battery and power profile need UPower; the profile also needs
  power-profiles-daemon for values beyond the default.

`capabilities status` reports `networking`, `bluetooth` and `upower` separately.
The shell starts with all of them unavailable.

## Wallpaper does not change

- With `wallpaper.directory` empty, the picker reads your XDG Pictures
  directory. Point it at the right folder in `config.json` and reopen the picker.
- The picker scans for `.jpg`, `.jpeg`, `.png` and `.webp` files; other formats
  are ignored.
- The selection is persisted in `$XDG_STATE_HOME/paraelio-shell/wallpaper.json`.
  Setting `modules.wallpaper` to `false` hides the built-in background surface.
- When `wallpaper.applyCommand` is set, failures are logged with a
  `[Wallpapers]` prefix. The built-in wallpaper still applies; only the hook and
  its palette are skipped.

## Visualizer stays flat

- CAVA needs `cava` and a PipeWire monitor source. Check the source nodes with
  `pw-cli ls Node`.
- `modules.cava: false` disables both the bar and overlay visualizers.
- The bundled configurations are `assets/cava/paraelio-shell-bar.ini` (bar) and
  `assets/cava/quickshell.ini` (overlay). Test the bar config directly to see
  whether CAVA receives audio:

  ```bash
  cava -p assets/cava/paraelio-shell-bar.ini
  ```

## No lyrics or no media controls

- Lyrics come from LRCLIB. Tracks without a synced lyric entry show none.
- Media controls need an active MPRIS player. Start playback in any MPRIS-capable
  player; no player is required by Paraelio Shell itself.
- Queue browsing is intentionally unavailable. Shuffle is disabled when the
  player does not expose the MPRIS shuffle property.

## Configuration is ignored

- Invalid JSON is treated as an empty configuration, so everything falls back to
  defaults without an error dialog. Validate the file:

  ```bash
  python3 -m json.tool ~/.config/paraelio-shell/config.json
  ```

- Wrong types and out-of-range values fall back or clamp, with `[Config] ...`
  warnings in the log. Unknown keys are ignored with a warning.
- Version `1` is the only accepted schema version.
- The file is optional and is never created automatically. See the
  [configuration reference](config/README.md) and its
  [troubleshooting section](config/README.md#troubleshooting).

## Updates do not take effect

Quickshell watches its QML files, but a full update is more reliable with a
restart. Stop the running instance and start it again, or log out and back in
when it is started with `exec-once`. Configuration, state and cache live outside
the repository and survive updates.

## Harmless log messages

These warnings come from Qt or from the environment and do not indicate lost
QML state:

- `qt.qpa.wayland.textinput: ... Trying to disable ... but ... is focused` is
  emitted when a layer-shell surface releases keyboard focus.
- `qt.qpa.services: Failed to register with host portal ... Connection already
  associated with an application ID` appears when another process uses the same
  portal application ID. Running a single Quickshell instance avoids it.

Other warnings from Qt or PipeWire can still be relevant. Read the message with
its context instead of assuming every line is harmless.

## Resetting local data

If state is corrupted, remove only the affected directory:

| Directory | Contents |
|-----------|----------|
| `$XDG_STATE_HOME/paraelio-shell/` | Wallpaper selection, launcher history, last played track, migration log |
| `$XDG_CACHE_HOME/paraelio-shell/` | Clipboard image cache |
| `$XDG_DATA_HOME/paraelio-shell/` | Legacy data copied from QuickMuse (if any) |
| `$XDG_RUNTIME_DIR/paraelio-shell/` | Temporary capture files; recreated automatically |

Removing `$XDG_CONFIG_HOME/paraelio-shell/config.json` resets the configuration to
defaults. Back up the state directory first if the wallpaper selection or
launcher history matters.

## QuickMuse data was not migrated

The automatic migration copies `config`, `state`, `cache` and `data` from the
legacy `quickmuse` XDG directories. It never overwrites an existing destination
file and never deletes the source. Check
`$XDG_STATE_HOME/paraelio-shell/migration.log` for copied entries and conflicts.
Run a preview or a manual pass with:

```bash
scripts/migrate-user-data.sh --dry-run
scripts/migrate-user-data.sh
```

If the log reports a conflict, compare both files and merge the values you want
into `$XDG_CONFIG_HOME/paraelio-shell/config.json`; the old file is kept at
`$XDG_CONFIG_HOME/quickmuse/config.json`.

## Reporting a problem

Include the Quickshell version (`quickshell --version`), your Hyprland version,
the output of `capabilities status`, the relevant log lines, and the exact steps
that reproduce the issue. Open an issue at
<https://github.com/Paraelio/wayland-shell/issues>.
