# System UI

This page covers the remaining surfaces: OSD, menus, API hub, and capture.

## OSD

`components/osd/OSDWindow.qml` + `services/system/OSD.qml`

- Bottom-center pill showing volume or brightness.
- Volume changes are detected through `pactl subscribe` and read with `wpctl`.
- Brightness changes are detected from `/sys/class/backlight`.
- Muted state changes the icon and color.
- No keyboard focus; hides automatically after a short timeout.

## Power menu

`components/menus/PowerMenu.qml`

- Actions: lock, suspend, reboot, shutdown, logout, cancel.
- Reboot and shutdown require a confirmation step.
- Uses `hyprlock`/`loginctl`, `systemctl`, and `hyprctl dispatch exit`.
- Keys: arrows, `Enter`, `Esc`.

## Context menu

`components/menus/ContextMenu.qml`

- Three-column action grid: browser, files, music, recording, color picker, Wi-Fi, Bluetooth, power menu, notifications.
- Each action is an array executed with `Quickshell.execDetached`.
- Keys: arrows, `Enter`, `Esc`.
- Currently opened through IPC (`contextmenu`), not by a pointer binding.

## API hub

`components/apihub/ApiHub.qml` with `FreeGamesWidget.qml`, `ArxivWidget.qml`, and `EulerWidget.qml`.

- Categories: Games, Math, Dev (placeholder).
- APIs: Free Games, arXiv, Project Euler.
- Data comes from `FreeGames`, `ArxivService`, and `EulerService`.
- Keys: `Tab`/`Shift+Tab` category, `←`/`→` API, `↑`/`↓` item, `Enter` activate, `Esc` close.

## Capture

`components/printsc/CapturePopUp.qml` + `services/media/CaptureService.qml`

- `scripts/capture.sh` selects a region with `slurp`, captures it with `grim`, and stores the geometry and image path in `/tmp`.
- The popup previews the capture and offers save/copy actions.
- Recording uses `wf-recorder`; microphone, system audio, and mouse capture can be toggled.
- Output goes to `~/Pictures/quickmuse-*` or `~/Videos/quickmuse-*`.
- IPC: `capture open_screenshot`, `capture open_record`.
- `Esc` closes the popup.
