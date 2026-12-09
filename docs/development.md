# Development

## Prerequisites

- Quickshell 0.3.2 (tested version)
- Qt 6 with `QtQuick.Effects`
- Hyprland for a real runtime session
- Qt 6 `qmllint` and `qmlformat` (on Arch, `/usr/lib/qt6/bin/`)
- Node.js 20+ for the pure-JS unit tests
- `shellcheck` for the shell scripts

## Validation

There is a small Qt Quick Test suite for non-visual QML logic. Run:

```bash
scripts/qml-lint.sh          # Qt 6 qmllint; import-only diagnostics are non-fatal
scripts/qml-test.sh          # Qt Quick tests (offscreen)
scripts/smoke-test.sh        # nested Hyprland smoke test (needs Hyprland)
node --test tests/unit       # pure-JS unit tests (config helpers and migration)
shellcheck scripts/*.sh
scripts/bench.sh             # only in a running Hyprland session
```

The `qmllint` on `PATH` may be Qt 5 (on Arch it comes from `qt5-declarative`)
and exits silently with code 255 on this project. Use the Qt 6 binary:

```bash
/usr/lib/qt6/bin/qmllint shell.qml
/usr/lib/qt6/bin/qmlformat -i path/to/File.qml
```

`qmllint` must run from the repository root so relative QML imports resolve.
The current baseline is 0 errors and 0 non-allowlisted warnings.
`.qmllint.ini` keeps the categories that stem from Quickshell's runtime-injected
API (`UnqualifiedAccess`, `UncreatableType`, `MissingProperty`, `ImportFailure`,
`UnresolvedType`) at `info`; those lines are still printed but do not fail the
build. Anything else remains a warning. `qmlformat` sorts imports by default;
pass `-n` to preserve their order.

CI (`.github/workflows/ci.yml`) runs ShellCheck, Gitleaks, Qt 6 QML lint, an
advisory formatting report, and the Node unit tests.

`PARAELIO_SHELL_SMOKE_INJECT_ERROR=1 scripts/smoke-test.sh` must fail: it injects a
broken QML file to prove the smoke test detects load errors.

Runtime changes need a Hyprland session with the relevant services running:

```bash
quickshell -c paraelio-shell
```

Useful IPC checks while the shell is running:

```bash
quickshell -c paraelio-shell ipc call overlay status
quickshell -c paraelio-shell ipc call launcher toggle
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
5. Set a `WlrLayershell.namespace` consistent with the existing `paraelio-shell-*` names.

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
