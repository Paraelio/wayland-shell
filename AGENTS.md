# AGENTS.md

Quickshell desktop shell written in QML for Hyprland/Wayland. There is no build system, package manifest, or test suite: `shell.qml` is the entry point and behavior is checked by running it.

## Run and validate

- Run: `quickshell -c muse` (this repo is `~/.config/quickshell/muse`; the config name is `muse`, not `quickmuse`).
- IPC: `quickshell -c muse ipc call <target> <action>`. Targets are the `IpcHandler`s in `shell.qml`: `overlay`, `capture`, `apihub`, `notifications`, `controlcenter`, `launcher`, `powermenu`, `clipboard`, `wallpaper`, `btpicker`, `wifipicker`, `contextmenu`, `capabilities`. Example: `quickshell -c muse ipc call controlcenter toggle`.
- Validate QML with the Qt 6 binary from the repo root: `/usr/lib/qt6/bin/qmllint <file>` or `scripts/qml-lint.sh`. The `qmllint` on `PATH` may be Qt 5 and exits 255 silently. Baseline: 0 errors, 363 warnings.
- Format changed files with `/usr/lib/qt6/bin/qmlformat -i <file>` (it sorts imports unless `-n` is passed).
- Run pure-JS tests with `node --test tests/unit`.
- Run Qt Quick tests with `scripts/qml-test.sh` (offscreen). Runtime behavior must still be checked manually in a Hyprland session.

## Architecture

- `shell.qml` is the `ShellRoot`: it declares the open/visible booleans, all `IpcHandler`s, the lazy overlay loader, and instantiates every surface (`BarWindow`, `ControlCenter`, `NotificationCenter`, `Launcher`, pickers, `OSDWindow`, `ApiHub`, `CapturePopUp`, menus).
- `src/components/<surface>/` groups one UI feature per directory (`bar`, `cc`, `launcher`, `notifications`, `overlay`, `pickers`, `menus`, `osd`, `printsc`, `apihub`). Top-level components are usually `PanelWindow`s exposing `opened`/`visible` and a `closeRequested` signal.
- `src/services/` is a QML module declared by `src/services/qmldir`. It holds singletons (`Theme`, `Colors`, `Audio`, `SystemMonitor`, `MprisBridge`, `Notifs`, …) plus non-singleton services (`LyricsService`, `ColorExtractor`). Components import it as `import "../../services"`; `shell.qml` uses `import "src/services"`.
- Adding a service file is not enough: register it in `src/services/qmldir` (as `singleton` or a plain type) or imports will not resolve.
- Use `Theme.*` and `Colors.*` instead of hardcoding sizes, fonts, glyphs, or colors.
- Use `Config.paths` for XDG config/state/cache/runtime paths and `Capabilities` for optional tools or services. Do not add new hardcoded `~/.cache`, `~/.local/share`, or `/tmp` paths.

## Gotchas

- The Quickshell config name is `muse` even though the project is called QuickMuse. Trust `shell.qml` and the code over prose when they disagree.
- Layer-shell namespaces are hardcoded as `quickmuse-*` (the overlay uses `quickshell-overlay`) even though the config is `muse`. Hyprland rules may match them; do not rename casually.
- Audio, Bluetooth, networking, power profiles and Hyprland dispatch use Quickshell's native services (`Pipewire`, `Bluetooth`, `Networking`, `UPower`, `Hyprland`). Do not reintroduce `pactl`, `wpctl`, `nmcli`, `bluetoothctl`, or `hyprctl` calls.
- QML `Process` does not inherit shell aliases. Remaining external tools are referenced by absolute path or PATH lookup.
- Remaining optional tools: `cava`, ImageMagick `magick`, `grim`/`slurp`/`wf-recorder` (capture), `cliphist`/`wl-clipboard`, `brightnessctl`, a terminal (`xdg-terminal-exec`, `$TERMINAL`, `foot`, `kitty`, `alacritty`, `wezterm`), and a screen locker.
- Media integration is generic MPRIS: never add a mandatory player or a player-specific queue/shuffle shortcut.
- Colors come from pywal's `~/.cache/wal/colors.json` (fallbacks live in `src/services/Colors.qml`); CAVA reads `~/.config/cava/quickmuse-bar.ini`.
- `auto_commit.sh` and `.opencode/memory/` are intentionally gitignored and local-only. Do not commit them.
- Fonts/icons assume FiraCode Nerd Font Propo and the Papirus-Dark icon theme (`//@ pragma IconTheme Papirus-Dark` in `shell.qml`).
- Comments and some strings mix Portuguese and English. Match the surrounding file instead of normalizing language.

## Git

Commits use Conventional Commits with component scopes, e.g. `fix(BarSystem): compute CPU usage from /proc/stat deltas`, `chore(BarWindow): format with qmlformat`.
