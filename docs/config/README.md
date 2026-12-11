# Paraelio Shell configuration reference

Paraelio Shell reads one optional JSON file at:

```
${XDG_CONFIG_HOME:-~/.config}/paraelio-shell/config.json
```

The path is computed by `src/lib/config.js` (`paths()`) and loaded by
`src/services/config/Config.qml`. The file is optional: the shell never creates
it, and a missing file is the normal first-run state. Shipped defaults live in
`src/services/config/Defaults.qml`, which delegates to `defaults()` in
`src/lib/config.js`.

The canonical machine-readable description is
[`config.schema.json`](config.schema.json); a complete valid document is
[`example-config.json`](example-config.json).

## XDG directories

`Config.paths` derives every runtime location from the environment. When a
variable is unset, its home-based fallback becomes an empty string;
`XDG_RUNTIME_DIR` has no fixed fallback, so runtime-file features are disabled
when it is missing.

| Purpose | Path |
|---------|------|
| Config directory | `${XDG_CONFIG_HOME:-~/.config}/paraelio-shell` |
| Config file | `${XDG_CONFIG_HOME:-~/.config}/paraelio-shell/config.json` |
| State | `${XDG_STATE_HOME:-~/.local/state}/paraelio-shell` |
| Cache | `${XDG_CACHE_HOME:-~/.cache}/paraelio-shell` |
| Runtime | `${XDG_RUNTIME_DIR}/paraelio-shell` (created at startup when set, mode `0700`) |
| Pictures | `$XDG_PICTURES_DIR` or `~/Pictures` |
| Videos | `$XDG_VIDEOS_DIR` or `~/Videos` |

The runtime directory is created by `Config.qml` on startup with `umask 077`.
State and cache directories are created lazily by the services that use them.
The config directory is never created automatically.

## Precedence and loading

1. Shipped defaults from `src/lib/config.js` (`defaults()`).
2. Values from `config.json`, field by field.

`validate()` starts from a fresh copy of the defaults and only overwrites known
fields that are present in the file. The result is effectively a deep merge of
known keys; there is no separate "profile" or include mechanism.

`Config.qml` watches the file (`FileView.watchChanges`), so edits are picked up
while the shell is running.

## Validation behavior

Validation is implemented by `validate()` in `src/lib/config.js`. It is
deliberately tolerant:

| Situation | Result |
|-----------|--------|
| File missing or empty | All defaults, no error. |
| Invalid JSON | Treated as an empty object: all defaults. `Config.qml` does not report a parse error; check the shell log if a value seems ignored. |
| Root value is not a JSON object | Defaults, with `config: expected a JSON object; using defaults`. |
| Section is not an object (e.g. `"theme": 1`) | That whole section uses defaults, with a warning. |
| Wrong type for a field | That field uses its default, with a warning. |
| Number outside its range | Clamped to the nearest bound, with a warning. |
| Invalid enum or `"auto"` value | That field uses its default, with a warning. |
| `version` is not `1` | Warning `version: unsupported value ...`; the runtime still applies the other fields and forces `version` to `1`. |
| Unknown key | Ignored, with `<section>.<key>: unknown key ignored`. |

Warnings are printed as `[Config] ...` on the shell's stderr/log. They are
deduplicated per message so a watched file does not spam the same warning.
Nothing is ever written back to `config.json`: invalid input is never repaired
on disk.

The JSON Schema in this directory is intentionally stricter than the runtime:
it sets `additionalProperties: false`, so unknown keys fail schema validation
even though the runtime only warns about them. Use the schema to catch typos;
use the runtime behavior to understand what the shell actually does.

## Schema reference

All fields are optional. Types and defaults below are exactly those in
`src/lib/config.js`.

### `version`

| Type | Default | Accepted | Effect |
|------|---------|----------|--------|
| integer | `1` | `1` | Documents the schema generation. Any other value produces a warning, is not honored, and the effective version is always `1`. |

### `theme`

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `palette` | string | `"default"` | Any string | Validated and exposed as `Config.theme.palette`; not read by the shell in this revision. |
| `externalPalettePath` | string | `""` | Any string; `~`, `$VAR` and `${VAR}` are expanded | Palette JSON to load. Empty means "use the shipped palette" (see [Colors and external palettes](#colors-and-external-palettes)). |
| `fontFamily` | string | `""` | Any string | Glyph font used by `Theme.nerdFont`; empty falls back to `FiraCode Nerd Font Propo`. |
| `fontScale` | number | `1.25` | `0.75`–`2.0` | Validated and exposed as `Config.theme.fontScale`. In this revision `Theme.qml` keeps its own `fontScale` property and does not bind it to the config value. |
| `barScale` | number | `1.25` | `0.75`–`2.0` | Validated and exposed as `Config.theme.barScale`. In this revision `Theme.qml` keeps its own `barScale` property and does not bind it to the config value. |
| `transitionDuration` | integer | `500` | `0`–`5000` ms | Palette interpolation duration. `0` disables the animation. Runtime changes apply to the next transition, never to one already running. |

### `modules`

Boolean modules accept only `true` or `false`. `clipboard`, `cava` and
`capture` also accept the string `"auto"` (see ["auto" semantics](#auto-semantics)).

| Field | Type | Default | Effect |
|-------|------|---------|--------|
| `bar` | boolean | `true` | Validated; not consulted by the current bar implementation. |
| `controlCenter` | boolean | `true` | Validated; not consulted by the current control center. |
| `launcher` | boolean | `true` | Validated; not consulted by the current launcher. |
| `notifications` | boolean | `true` | Validated; not consulted by the current notification center. |
| `media` | boolean | `true` | Validated; not consulted by the current media integration. |
| `wallpaper` | boolean | `true` | `WallpaperWindow.visible` requires it (together with an applied wallpaper path). |
| `apiHub` | boolean | `true` | Gates the API hub in `shell.qml`; when false the `apihub` IPC actions do nothing. |
| `freeGames` | boolean | `false` | Shows the Free Games widget in the API hub and enables its network request. |
| `arxiv` | boolean | `false` | Shows the arXiv widget in the API hub and enables its network request. |
| `euler` | boolean | `false` | Shows the Project Euler widget in the API hub and enables its network request. |
| `clipboard` | boolean or `"auto"` | `"auto"` | Validated; the clipboard service currently derives availability from `cliphist` and `wl-copy` directly. |
| `cava` | boolean or `"auto"` | `"auto"` | Enables the CAVA visualizers: they run when the value is `true` or `"auto"` **and** `cava` is detected. `false` disables them. |
| `capture` | boolean or `"auto"` | `"auto"` | Validated; screenshot/recording availability currently comes from `grim`+`slurp` and `wf-recorder` directly. |
| `gitHubContributions` | string | `""` | GitHub username queried by `GitHubService`; empty hides the contributions calendar. |

### `launcher`

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `terminal` | string | `"auto"` | Any string | Validated and exposed as `Config.launcher.terminal`; the launcher currently resolves a terminal from detected capabilities instead. |
| `shellHistory` | boolean | `true` | `true`, `false` | Validated; `ShellHistory` currently loads `$HISTFILE` unconditionally. |
| `maxHistory` | integer | `200` | `0`–`10000` | Maximum number of Paraelio Shell-owned launcher history entries kept. The runtime validates it as a number and rounds it (`readInt`), so `1.5` becomes `2`; the schema requires an integer. `0` keeps none. |

### `wallpaper`

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `directory` | string | `""` | Any string; `~`, `$VAR`, `${VAR}` expanded | Directory scanned for images. Empty falls back to `Config.paths.picturesDir` (XDG Pictures). |
| `applyCommand` | string | `""` | Any command string | When non-empty, run through `sh -c` with the wallpaper path as `$1`. By default it starts when the wallpaper crossfade starts, so palette generation overlaps the transition; one invocation at a time, latest request wins, 15 s timeout. Empty means Paraelio Shell only displays and persists the choice. The command is user-owned; Paraelio Shell does not validate it. |
| `applyCommandPhase` | string | `"transition"` | `"transition"`, `"display"` | When `applyCommand` starts: `"transition"` runs it in parallel with the crossfade; `"display"` preserves the previous behaviour of running it only after the wallpaper is fully applied. |
| `transitionDuration` | integer | `720` | `0`–`5000` ms | Wallpaper crossfade duration. `0` disables the animation but still completes the state machine. Runtime changes apply to the next transition, never to one already running. |

### `media`

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `playerDesktopEntry` | string | `""` | Any string | Validated and exposed as `Config.media.playerDesktopEntry`; not read by the current MPRIS integration. |

### `capture`

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `screenshotDirectory` | string | `""` | Any string | Validated and exposed as `Config.capture.screenshotDirectory`; `CaptureService` currently saves screenshots to `Config.paths.picturesDir`. |
| `videoDirectory` | string | `""` | Any string | Validated and exposed as `Config.capture.videoDirectory`; `CaptureService` currently saves recordings to `Config.paths.videosDir`. |

### `sddm`

Optional SDDM login-theme manager. The section never affects shell startup: when
`enabled` is `false`, or `"auto"` on a system without SDDM, the settings panel
shows an explanatory empty state or the section is not exposed.

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `enabled` | boolean or `"auto"` | `"auto"` | `true`, `false`, `"auto"` | `true` always exposes the login-screen section, `false` hides it, and `"auto"` exposes it only when `sddm`, `sddm-greeter-qt6` or `sddm-greeter-qt5` is detected by `Capabilities`. |
| `themeDirectories` | array of strings | `[]` | Up to 16 paths; `~`, `$VAR` and `${VAR}` expanded | Extra personal theme directories, scanned after `/usr/share/sddm/themes`, `~/.local/share/sddm/themes` and `~/.themes/sddm`. Empty, duplicate and control-character entries are ignored with a warning. |

See [SDDM login themes](../sddm.md) for discovery, precedence, the privileged
helper and the apply/install/remove workflow.

### `notifications`

These values are applied at runtime by the `Notifs` service. A running shell
picks up edits because `Config.qml` watches the file.

| Field | Type | Default | Accepted | Effect |
|-------|------|---------|----------|--------|
| `expireTimeout` | integer | `8000` | `0`–`60000` ms | Fallback toast lifetime when a sender does not supply `expire_timeout`. `0` disables automatic expiry for normal notifications. Critical notifications without an explicit timeout never expire. The runtime rounds a number and clamps it to the range. |
| `maxToasts` | integer | `3` | `0`–`10` | Maximum toast cards shown simultaneously. Notifications beyond the limit stay in the center until they expire or are dismissed. `0` disables toast popups without dropping history. The runtime rounds and clamps. |
| `historyLimit` | integer | `100` | `0`–`1000` | Maximum expired notifications retained. Live toasts are always kept, so `0` keeps no archived history while toasts still work. The runtime rounds and clamps. |
| `animationDuration` | integer | `180` | `0`–`5000` ms | Toast entry/exit, group expansion and notification center transitions. `0` disables the animations. Non-integers and out-of-range values fall back to `180`. |

The sender still wins where the Freedesktop specification gives it control:
`expire_timeout` in seconds overrides `expireTimeout`, `-1` means "use the
configured default", `0` means "never expire", `resident` notifications stay
until dismissed, and `transient` notifications skip the history entirely.

## "auto" semantics

`modules.clipboard`, `modules.cava` and `modules.capture` accept `true`,
`false` or the exact, case-sensitive string `"auto"` (the default).

- `Config.moduleEnabled(name)` is true only for an explicit `true`.
- `Config.moduleAuto(name)` is true only for `"auto"`.
- The intended meaning of `"auto"` is "enable when the capability probe
  succeeds", while `true`/`false` is an explicit user choice.

In this revision only CAVA consumes the setting: its visualizers are enabled
when the module is `true` or `"auto"` **and** `cava` is detected. The clipboard
and capture services do not consult `Config.modules`; they expose availability
from `Capabilities.clipboardAvailable`, `Capabilities.screenshotAvailable` and
`Capabilities.recordingAvailable` instead. Setting those two modules to `false`
therefore has no runtime effect yet, although it validates cleanly.

Capability detection is in `src/services/config/Capabilities.qml`: it probes a
fixed allowlist of executables (`cava`, `cliphist`, `wl-copy`,
`wl-paste`, `grim`, `slurp`, `wf-recorder`, `hyprlock`, `swaylock`,
`brightnessctl`, `canberra-gtk-play`, `paplay`, `powerprofilesctl`, terminals,
`sddm`, `sddm-greeter-qt6`, `sddm-greeter-qt5`, `pkexec`,
`paraelio-sddm-helper`)
and checks Quickshell services (PipeWire, Bluetooth, networking, UPower).
Inspect them with:

```sh
quickshell -c paraelio-shell ipc call capabilities status
```

## Path expansion

The following fields and entries are expanded through `Config.expandPath()`:

- `theme.externalPalettePath`
- `wallpaper.directory`
- each entry of `sddm.themeDirectories`

`src/lib/config.js` (`expandPath()`) supports:

| Form | Result |
|------|--------|
| `~` | `$HOME` |
| `~/...` | `$HOME/...` |
| `$VAR`, `${VAR}` | Value of `VAR` from the shell environment |

Variable names must start with `A`–`Z` and contain only `A`–`Z`, `0`–`9` and
`_`; lowercase names are not expanded. An unknown variable expands to an empty
string. Only the variables passed in `Config.env` are available: `HOME`,
`XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME`, `XDG_RUNTIME_DIR`,
`XDG_PICTURES_DIR` and `XDG_VIDEOS_DIR`. Other environment variables are not
visible to expansion even if they exist in the compositor environment.

No other string field is path-expanded, and no field checks that the path
exists.

## Colors and external palettes

No external palette generator is required. `src/services/Colors.qml` behaves
as follows:

1. If `theme.externalPalettePath` is non-empty, load that file (after path
   expansion).
2. If the file is missing or invalid, use the shipped fallback palette
   hardcoded in `Colors.qml`.

Any JSON with pywal's shape works: a `special` object with `background`,
`foreground` (and optionally `cursor`), and a `colors` object with
`color0`–`color15`. A document missing any of those values is treated as
incomplete and ignored, so a half-written file never replaces the last valid
palette. Pointing `externalPalettePath` at `~/.cache/wal/colors.json` keeps the
old pywal behavior without requiring pywal to be installed.
A palette change is interpolated once in `Theme.qml`; components do not animate
their own theme colors.

## Migration from legacy locations

`scripts/migrate-config.sh` is an opt-in helper. It never runs automatically
and never copies personal files into the repository. It inspects known legacy
locations (waypaper's wallpaper directory, pywal's palette, and the CAVA config
paths, which it only reports) and writes a minimal `config.json` with
`version`, `theme.externalPalettePath` and `wallpaper.directory`.

```sh
scripts/migrate-config.sh --dry-run   # print the result without writing
scripts/migrate-config.sh --yes       # write without prompting
scripts/migrate-config.sh --force     # overwrite an existing config.json
```

Without `--force` it refuses to overwrite an existing file. Without `--yes` it
asks for confirmation. The generated file is a starting point, not a copy of
your old configuration.

## Complete example

```json
{
  "version": 1,
  "theme": {
    "palette": "default",
    "externalPalettePath": "~/.cache/wal/colors.json",
    "fontFamily": "",
    "fontScale": 1.25,
    "barScale": 1.25,
    "transitionDuration": 500
  },
  "modules": {
    "bar": true,
    "controlCenter": true,
    "launcher": true,
    "notifications": true,
    "media": true,
    "wallpaper": true,
    "apiHub": true,
    "clipboard": "auto",
    "cava": "auto",
    "capture": "auto",
    "gitHubContributions": ""
  },
  "launcher": {
    "terminal": "auto",
    "shellHistory": true,
    "maxHistory": 200
  },
  "wallpaper": {
    "directory": "~/Pictures/Wallpapers",
    "applyCommand": "",
    "applyCommandPhase": "transition",
    "transitionDuration": 720
  },
  "media": {
    "playerDesktopEntry": ""
  },
  "capture": {
    "screenshotDirectory": "",
    "videoDirectory": ""
  },
  "notifications": {
    "expireTimeout": 8000,
    "maxToasts": 3,
    "historyLimit": 100,
    "animationDuration": 180
  }
}
```

The same document, without comments, is in
[`example-config.json`](example-config.json). Every key is optional; a file
containing only `{"theme": {"fontFamily": "JetBrainsMono Nerd Font"}}` is valid.

## Troubleshooting

**My file seems to be ignored.** Check JSON syntax first. Invalid JSON is
silently treated as an empty config, so everything falls back to defaults:

```sh
python3 -m json.tool ~/.config/paraelio-shell/config.json
```

**A value is rejected or changed.** Look for `[Config] ...` warnings in the
shell log. Wrong types fall back to defaults; out-of-range numbers are
clamped, not rejected. Remember that `maxHistory` is rounded.

**Unsupported version.** Only `version: 1` is accepted. Other values produce a
warning; the rest of the file is still applied, with version forced to `1`.

**Unknown key warnings.** Compare the key with the tables above or with
`config.schema.json`. The runtime ignores unknown keys; the schema rejects
them.

**A module does nothing.** Install the optional tool and check capability
status with `quickshell -c paraelio-shell ipc call capabilities status`. CAVA needs
`cava`; clipboard needs `cliphist` and `wl-copy`; screenshots need `grim` and
`slurp`; recording needs `wf-recorder`. Some module flags are validated but not
consulted in this revision (see [`modules`](#modules)).

**Colors do not change.** pywal is optional: set `theme.externalPalettePath`
explicitly, or ensure `~/.cache/wal/colors.json` exists and is a complete
palette. A palette produced by `wallpaper.applyCommand` is adopted only when
that command succeeds for the newest wallpaper request; a failed or obsolete
command keeps the last valid palette. The shipped palette is the final fallback.

**Config file does not exist.** That is expected. Create
`~/.config/paraelio-shell/config.json` yourself, or run
`scripts/migrate-config.sh` to generate a starting point.
