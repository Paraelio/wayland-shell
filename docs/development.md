# Development

## Prerequisites

- Quickshell 0.3.2 (tested version)
- Qt 6 with `QtQuick.Effects`
- Hyprland for a real runtime session
- `qmllint` and `qmlformat` from the Qt tooling package

## Validation

There is no automated test suite. Static checks:

```bash
qmllint shell.qml
qmllint src/components/bar/BarWindow.qml
qmlformat -i path/to/File.qml
```

`qmllint` must run from the repository root so relative QML imports resolve. `qmlformat` sorts imports by default; pass `-n` to preserve their order.

Runtime changes need a Hyprland session with the relevant services running:

```bash
quickshell -c muse
```

Useful IPC checks while the shell is running:

```bash
quickshell -c muse ipc call overlay status
quickshell -c muse ipc call launcher toggle
```

## Known runtime warnings

Some warnings originate in Qt or in the environment rather than in the configuration:

- `qt.qpa.wayland.textinput: ... Trying to disable ... but ... is focused` is emitted by the Qt Wayland text-input plugin when a layer-shell surface loses or releases keyboard focus. It does not mean that QML state was lost.
- `qt.qpa.services: Failed to register with host portal ... Connection already associated with an application ID` appears when another process using the same portal application ID is already registered. Running a single Quickshell instance avoids it.
- `quickshell.service.notifications: Could not register notification server at org.freedesktop.Notifications` means another notification daemon or Quickshell instance already owns the D-Bus name. Stop the other daemon or keep using the existing instance.

## Adding a service

1. Create the QML file under `src/services/system`, `src/services/media`, or `src/services/apis`.
2. Register it in `src/services/qmldir` as `singleton Name File.qml` or `Name File.qml`.
3. Use `pragma Singleton` in the file if it is a singleton.
4. Import the module from a component with `import "../../services"`.

## Adding a surface

1. Create a `PanelWindow` under `src/components/<area>/`.
2. Expose `property bool opened` and `signal closeRequested()` (or equivalent signals for sub-actions).
3. Add a boolean and an `IpcHandler` in `shell.qml`.
4. Instantiate the surface in `shell.qml` and wire `opened`/`closeRequested`.
5. Set a `WlrLayershell.namespace` consistent with the existing `quickmuse-*` names.

## Conventions

- Use `Theme.*` for sizes, fonts, glyphs, and colors; use `Colors.*` for raw palette values.
- Keep one surface per directory and one service per file.
- Comments and some strings mix Portuguese and English; match the surrounding file.
- External commands are invoked through `Process` with argument arrays, not shell interpolation, where practical.

## Git

Commits use Conventional Commits with component scopes, for example:

```text
fix(BarSystem): compute CPU usage from /proc/stat deltas
chore(BarWindow): format with qmlformat
```

The repository follows a one-file-per-commit policy; bulk migrations require explicit approval.
