# AGENTS.md

Quickshell desktop shell written in QML for Hyprland/Wayland. There is no build system, package manifest, or test suite: `shell.qml` is the entry point and behavior is checked by running it.

## Run and validate

- Run: `quickshell -c muse` (this repo is `~/.config/quickshell/muse`; the config name is `muse`, not `quickmuse`).
- IPC: `quickshell -c muse ipc call <target> <action>`. Targets are the `IpcHandler`s in `shell.qml`: `overlay`, `capture`, `apihub`, `notifications`, `controlcenter`, `launcher`, `powermenu`, `clipboard`, `wallpaper`, `btpicker`, `wifipicker`, `contextmenu`. Example: `quickshell -c muse ipc call controlcenter toggle`.
- Validate QML with `qmllint <file>` from the repo root (relative imports resolve there; currently clean).
- Format changed files with `qmlformat -i <file>` (the project uses qmlformat; it sorts imports unless `-n` is passed).
- No automated tests exist. Runtime behavior must be checked manually in a Hyprland session.

## Architecture

- `shell.qml` is the `ShellRoot`: it declares the open/visible booleans, all `IpcHandler`s, the lazy overlay loader, and instantiates every surface (`BarWindow`, `ControlCenter`, `NotificationCenter`, `Launcher`, pickers, `OSDWindow`, `ApiHub`, `CapturePopUp`, menus).
- `src/components/<surface>/` groups one UI feature per directory (`bar`, `cc`, `launcher`, `notifications`, `overlay`, `pickers`, `menus`, `osd`, `printsc`, `apihub`). Top-level components are usually `PanelWindow`s exposing `opened`/`visible` and a `closeRequested` signal.
- `src/services/` is a QML module declared by `src/services/qmldir`. It holds singletons (`Theme`, `Colors`, `Audio`, `SystemMonitor`, `MprisBridge`, `Notifs`, …) plus non-singleton services (`LyricsService`, `ColorExtractor`). Components import it as `import "../../services"`; `shell.qml` uses `import "src/services"`.
- Adding a service file is not enough: register it in `src/services/qmldir` (as `singleton` or a plain type) or imports will not resolve.
- Use `Theme.*` and `Colors.*` instead of hardcoding sizes, fonts, glyphs, or colors.

## Gotchas

- `README.md` is stale: it describes an earlier overlay-only "QuickMuse" launched with `quickshell -c quickmuse` and an outdated project layout. The actual config is `muse` and this is a full shell. Trust `shell.qml` and the code over the README.
- Layer-shell namespaces are hardcoded as `quickmuse-*` (the overlay uses `quickshell-overlay`) even though the config is `muse`. Hyprland rules may match them; do not rename casually.
- QML `Process` does not inherit shell aliases. External binaries are referenced by absolute path or PATH lookup; for example `ytmBin` is configured in `src/components/overlay/ControlBar.qml` and `QueuePopup.qml`.
- Runtime depends on external CLIs, so missing tools fail silently or leave UI empty: `wpctl`/`pactl`, `cava`, ImageMagick `magick`, `hyprctl`, `grim`/`slurp`/`wf-recorder` (capture), `cliphist`, `nmcli`, `bluetoothctl`, and the ytm-player binary.
- Colors come from pywal's `~/.cache/wal/colors.json` (fallbacks live in `src/services/Colors.qml`); CAVA reads `~/.config/cava/quickmuse-bar.ini`.
- `auto_commit.sh` and `.opencode/memory/` are intentionally gitignored and local-only. Do not commit them.
- Fonts/icons assume FiraCode Nerd Font Propo and the Papirus-Dark icon theme (`//@ pragma IconTheme Papirus-Dark` in `shell.qml`).
- Comments and some strings mix Portuguese and English. Match the surrounding file instead of normalizing language.

## Git

Commits use Conventional Commits with component scopes, e.g. `fix(BarSystem): compute CPU usage from /proc/stat deltas`, `chore(BarWindow): format with qmlformat`.
