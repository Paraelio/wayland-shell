# System UI

This page covers the remaining surfaces: OSD, menus, API hub, and capture.

## OSD

`src/components/osd/OSDWindow.qml` + `src/services/system/OSD.qml`

- Bottom-center pill showing volume or brightness.
- Volume changes come from `Pipewire.defaultAudioSink` signals; no polling or `pactl` subscription.
- Brightness changes are detected from `/sys/class/backlight`.
- Muted state changes the icon and color.
- No keyboard focus; hides automatically after a short timeout.

## Power menu

`src/components/menus/PowerMenu.qml`

- Actions: lock, suspend, reboot, shutdown, logout, cancel.
- Reboot and shutdown require a confirmation step.
- Uses `hyprlock`/`loginctl` for session locking and `systemctl`
  for suspend, reboot, and shutdown.
- Logout supports both legacy and Lua-based Hyprland dispatchers:
  - Legacy: `Hyprland.dispatch("exit")`.
  - Lua: `Hyprland.dispatch("hl.dsp.exit()")`.
- The dispatcher syntax is selected at runtime using `Hyprland.usingLua`,
  preserving compatibility with both configuration modes.
- Keys: arrows, `Enter`, `Esc`.

## Context menu

`src/components/menus/ContextMenu.qml`

- Three-column action grid for shell surfaces: launcher, control center, notifications, Wi-Fi, Bluetooth, wallpaper, clipboard and power menu.
- Each action is an array executed with `Quickshell.execDetached`.
- Keys: arrows, `Enter`, `Esc`.
- Currently opened through IPC (`contextmenu`), not by a pointer binding.

## API hub

`src/components/apihub/ApiHub.qml` with `FreeGamesWidget.qml`, `ArxivWidget.qml`, and `EulerWidget.qml`.

- Categories: Games, Math, Dev (placeholder).
- APIs: Free Games, arXiv, Project Euler.
- Data comes from `FreeGames`, `ArxivService`, and `EulerService`.
- Keys: `Tab`/`Shift+Tab` category, `←`/`→` API, `↑`/`↓` item, `Enter` activate, `Esc` close.

## Capture

`src/components/printsc/CapturePopUp.qml`, `RegionSelector.qml` and
`src/services/media/CaptureService.qml`

- `capture screenshot` and `capture record` open a full-screen region selector
  backed by `ScreencopyView`; the selected frame is saved to
  `$XDG_RUNTIME_DIR/paraelio-shell/`.
- The popup previews the capture and offers `Copy`/`Save` for screenshots or
  `Record` with microphone, system audio and mouse toggles.
- Recording uses `wf-recorder`; copying uses `wl-copy`.
- Output goes to `$XDG_PICTURES_DIR/paraelio-shell-*` or `$XDG_VIDEOS_DIR/paraelio-shell-*`.
- `scripts/capture.sh` is the legacy fallback: it selects a region with `slurp`,
  captures it with `grim`, writes a handshake file and calls
  `capture open_screenshot` / `capture open_record`.
- `Esc` closes the popup.
