# SDDM login themes

Paraelio Shell can list, preview, apply, install and remove SDDM login themes
from the **Configurações → Tela de login** panel. The integration is optional:
without SDDM the shell starts normally and the panel explains that no login
manager was detected.

Scope: SDDM only. There is no marketplace, no automatic download, no generic
theme-configuration editor, no screenshot generation, no wallpaper/pywal sync
and no support for other display managers.

## Components

| Path | Responsibility |
|------|----------------|
| `src/lib/sddm.js` | Pure metadata, INI, precedence, conflict and scan parsing. No QML imports; covered by Node tests. |
| `src/services/system/SddmService.qml` | Unprivileged discovery, effective configuration, selected theme, preview process and pkexec calls. |
| `src/components/settings/SettingsPanel.qml` | Settings surface (`settings` surface), a fullscreen toplevel that hosts the section. |
| `src/components/settings/sddm/` | Theme grid, theme card, details pane and actions. |
| `tools/sddm-helper/` | Go helper, Polkit policy, installer and Go tests. |

The helper is a separate binary because changing the login theme requires root.
The QML side never writes to `/etc` or `/usr/share/sddm` and never invokes a
shell as root.

## Requirements

| Requirement | Needed for |
|-------------|------------|
| SDDM with `sddm-greeter-qt6` or `sddm-greeter-qt5` | Listing, applying and previewing themes |
| `pkexec` and a Polkit authentication agent | Authenticating apply/install/remove |
| `paraelio-sddm-helper` and its Polkit policy | Writing the managed configuration and installing themes |
| Go 1.21 or newer | Building the helper from source |
| `base64`, GNU `find`, `sh` | Theme and configuration discovery (present on any typical Linux system) |

Without the helper the panel still lists themes and shows the effective
configuration; the mutation buttons remain disabled and explain why.

## Theme discovery

Directories are scanned in this order:

1. `/usr/share/sddm/themes` (system themes)
2. `~/.local/share/sddm/themes` (personal themes)
3. `~/.themes/sddm` (personal themes)
4. Each entry of `sddm.themeDirectories`, in configuration order

An unreadable or missing directory is skipped silently. A directory that is a
symbolic link is skipped; files inside a theme that are symbolic links are not
added to the manifest. When the same directory name exists more than once, the
system copy wins and the panel reports that the personal copies are shadowed.

### Metadata

`metadata.desktop` is parsed with `[SddmGreeterTheme]` taking precedence over
the legacy `[Sddm]` group and top-level keys. Supported fields are `Name`,
`Description`, `Author`, `Version`, `Theme-Id`, `MainScript`, `ConfigFile`,
`Screenshot`, `QtVersion` and `Type`. Desktop-entry escapes (`\s`, `\n`, `\t`,
`\r`, `\\`) are decoded for display.

A missing `metadata.desktop` is not fatal: the directory name is used as the
display name and a warning is shown. A missing `Name` behaves the same way. A
`Theme-Id` that differs from the directory name produces a warning, but the
directory name remains the identifier used by SDDM.

### Validation

- The directory name must be a safe identifier: 1–64 characters, starting with
  a letter or digit, then letters, digits, `.`, `_` or `-`, and it must not
  contain `..` or end with `.`.
- `MainScript` defaults to `Main.qml` when absent. It must be a relative path
  without `..`, backslashes or control characters, and the file must exist as a
  regular, non-symlink file inside the theme. A theme without a readable entry
  point is listed but cannot be applied.
- A declared `ConfigFile` that is missing or unsafe is a warning; the theme
  remains applicable because SDDM does not require it.
- A declared `Screenshot` that is missing or unsafe is a warning and falls back
  to conventional previews.

### Thumbnails

Preview candidates are tried in this order:

1. `Screenshot` from `metadata.desktop`
2. `preview.png`
3. `preview.jpg`
4. `screenshot.png`
5. `screenshot.jpg`

Images are loaded asynchronously and the card advances to the next candidate
when decoding fails. Themes without any preview show a placeholder; a missing
thumbnail never blocks selection or application.

## Effective configuration and precedence

SDDM reads, in ascending precedence:

1. `/usr/lib/sddm/sddm.conf.d/*.conf` (vendor defaults)
2. `/etc/sddm.conf.d/*.conf`, sorted by filename
3. `/etc/sddm.conf`

Paraelio Shell reads the same files in that order and computes the effective
`[Theme] Current` and `ThemeDir`, including the file responsible for each value.
Symbolic links are ignored by the read-only scan.

The panel always reports the effective value, even when the shell did not write
it. If a file read after `/etc/sddm.conf.d/99-paraelio-shell.conf` sets
`Current` or `ThemeDir`, the panel shows a conflict banner with the responsible
paths. The shell never edits those files.

## Managed configuration

The helper owns exactly one file:

```ini
# Managed by Paraelio Shell. Unrelated settings are preserved.
[Theme]
Current=amadeus
ThemeDir=/usr/share/sddm/themes
```

`/etc/sddm.conf.d/99-paraelio-shell.conf` is read, the `[Theme]` keys are
updated in place, and every other section, key and comment is preserved.
Writes go to a temporary file in the same directory (`0644`, root-owned),
followed by `fsync` and an atomic rename. Duplicate managed keys are collapsed
to the last effective value. If the target is a symbolic link or not a regular
file, the helper refuses to write.

After writing, the helper re-reads every configuration file and verifies that
the selected theme and theme directory are effective **and** that the managed
file is the winning source. A later file with the same value still produces a
warning because it can change independently. If the effective value differs,
the helper returns a `conflict` error with the winning file; it never reports
success.

SDDM is never restarted automatically. The new theme appears on the next login
screen. Restarting the display manager closes the current session and is left
to the user.

## Applying, installing and removing

All mutations are executed by `pkexec /usr/bin/paraelio-sddm-helper`:

```bash
paraelio-sddm-helper apply <theme-id>
paraelio-sddm-helper install <absolute-source-path>
paraelio-sddm-helper remove <theme-id>
paraelio-sddm-helper status
paraelio-sddm-helper version
```

`status` and `version` are unprivileged. `apply`, `install` and `remove` require
`euid == 0`; the helper refuses to run them directly as a normal user.

**apply** validates the identifier and theme structure, then:

1. Uses the system theme directory when the theme already exists there.
2. Otherwise looks for a personal theme in the user's two personal directories,
   validates it, copies it as a root-owned system theme and records it in the
   helper manifest.
3. Rejects blocking higher-precedence configuration before writing anything.
4. Writes and verifies the managed configuration.

**install** validates the source directory and every file, refuses symlinks,
special files, oversized trees (10 000 files, 256 MiB total, 64 MiB per file)
and existing destinations. It copies into a temporary directory below
`/usr/share/sddm/themes` and renames it into place, so a failure never leaves a
half-installed theme. Ownership is `root:root`; directories are `0755` and files
`0644`. Theme-supplied install scripts are never executed.

**remove** refuses the active theme (or `breeze` when `Current` is unset),
directories that are not direct children of the system theme directory,
symlinks and package-owned themes. Package ownership is checked with `pacman
-Qo`, `dpkg-query -S` or `rpm -qf`. If ownership cannot be determined, removal
is allowed only for themes recorded in `/var/lib/paraelio-sddm/installed.json`.
The directory is renamed into `/var/lib/paraelio-sddm/trash` before deletion.

Personal theme copies are tracked in
`/var/lib/paraelio-sddm/installed.json`. The manifest is advisory: it never
grants permission to remove a package-owned theme.

### JSON response and exit codes

Every command prints exactly one JSON document on stdout, including failures:

```json
{
  "ok": true,
  "command": "apply",
  "theme": {"id": "amadeus", "name": "Amadeus", "valid": true},
  "effective": {
    "current": "amadeus",
    "themeDir": "/usr/share/sddm/themes",
    "currentSource": "/etc/sddm.conf.d/99-paraelio-shell.conf"
  },
  "warnings": []
}
```

Errors use `{"ok": false, "error": {"code": "...", "message": "...", "details": []}}`.
Exit codes are stable:

| Code | Meaning |
|------|---------|
| `0` | Success |
| `2` | Usage error |
| `3` | Validation error (invalid id, unsafe path, invalid theme) |
| `4` | Configuration conflict or protected active theme |
| `5` | Not found |
| `6` | Permission denied or failed integrity check |
| `7` | Package-owned theme or unknown ownership |
| `8` | I/O error or internal failure |

`pkexec` adds its own codes: `126` means the authentication dialog was
dismissed and `127` means authorization failed or `pkexec` was unavailable. The
QML side maps both to user-facing messages and prefers the helper's structured
error when stdout contains one.

## Security model

- The helper and policy live in protected directories (`/usr/bin`,
  `/usr/share/polkit-1/actions`) and are installed `root:root`; the helper is
  `0755` and the policy `0644`.
- The helper refuses privileged work when its own executable is not root-owned
  or is writable by group or others.
- Polkit actions are `io.github.paraelio.sddm.apply|install|remove`, bound to
  the absolute helper path and to `argv1` (`apply`, `install`, `remove`).
  `auth_admin_keep` is used for active sessions so the install + apply sequence
  does not prompt twice; inactive and remote sessions always authenticate.
- Arguments are passed as a structured `argv`, never interpolated into a shell.
  Identifiers are re-validated as root, paths must be absolute and are resolved
  with symlink checks.
- Theme scripts and configuration are never executed. Only file contents are
  copied.
- Configuration writes are limited to the single managed file; unrelated
  settings and other packages' files are never modified.
- The helper refuses to remove the active theme or a package-owned theme.

The panel warns that QML themes are third-party code: the SDDM greeter executes
their QML with the greeter's privileges. Only apply themes you trust.

## Preview

The preview button starts the installed greeter in test mode, unprivileged:

```bash
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/amadeus
```

`sddm-greeter-qt5` is used when Qt 6 is unavailable. The greeter opens its own
fullscreen window above the settings panel; the panel leaves fullscreen while
the preview runs and is restored when the greeter exits. The preview never runs
automatically, including after installing a personal theme. Stopping the preview
or closing the panel terminates that child process; the real greeter service is
not touched. A missing greeter, a non-zero exit or an invalid theme is reported
in the panel.

## Installing the helper

Build and install from the repository:

```bash
cd tools/sddm-helper
go test ./...
go build -o paraelio-sddm-helper .
sudo ./install.sh
```

`install.sh` installs:

- `/usr/bin/paraelio-sddm-helper` (`root:root`, `0755`)
- `/usr/share/polkit-1/actions/io.github.paraelio.sddm.policy` (`root:root`, `0644`)
- `/var/lib/paraelio-sddm` (`root:root`, `0755`)

Remove the helper and policy with `sudo ./install.sh --uninstall`. The managed
configuration, installed themes and the manifest are intentionally kept; remove
them manually after reviewing them. The installer never modifies
`/etc/sddm.conf*` and never restarts SDDM.

After upgrading the binary, rerun `sudo ./install.sh`; the policy usually does
not change between minor versions but is reinstalled idempotently.

## Personal theme development

1. Create `~/.local/share/sddm/themes/<theme-id>/` with `Main.qml` and, ideally,
   `metadata.desktop`, `theme.conf` and `preview.png`.
2. Follow the [SDDM theme documentation](https://github.com/sddm/sddm/wiki) for
   the QML entry point and the configuration file.
3. Open **Configurações → Tela de login** and press **Recarregar**.
4. Use **Pré-visualizar** to run the greeter in test mode. This is a manual
   action; the panel never previews imported themes automatically.
5. Use **Instalar no sistema** to copy the theme as a root-owned system theme,
   or **Aplicar tema** to copy and activate it in one step.

Personal copies remain the source of truth while editing. Reinstalling after a
change is intentional: the helper refuses to overwrite an existing system theme
with the same identifier, so remove the old copy first or use a new identifier.

## Troubleshooting

| Symptom | Cause and resolution |
|---------|----------------------|
| The section says SDDM was not found | Install SDDM and a greeter, check `Capabilities`/`capabilities status`, or set `sddm.enabled` to `true` to inspect the panel anyway. |
| Mutation buttons are disabled | `pkexec` or `paraelio-sddm-helper` is missing, or the theme is invalid/already active. Build and install the helper. |
| Authentication is cancelled immediately | No Polkit agent is running in the session, or the policy is missing. Check the desktop's Polkit agent and `/usr/share/polkit-1/actions/io.github.paraelio.sddm.policy`. |
| Applying reports a conflict | A file read after the managed configuration sets `Current` or `ThemeDir`. The banner names it; adjust that file manually. |
| The theme is not visible on reboot | SDDM may not have been restarted, or another configuration file wins. Check `ipc call settings status` and the conflict banner. |
| A personal theme is shadowed | A system theme with the same directory name exists. Rename the personal theme or remove the system copy when it is safe. |
| Removal is refused | The theme is active, package-owned, or ownership could not be determined and it is not in the helper manifest. |

## Validation

```bash
node --test tests/unit
cd tools/sddm-helper && go test ./...
scripts/qml-lint.sh
/usr/lib/qt6/bin/qmllint src/components/settings/SettingsPanel.qml \
  src/components/settings/sddm/*.qml src/services/system/SddmService.qml
```

The Node tests cover metadata parsing, missing metadata and previews, missing
QML, identifiers, traversal, symlink manifests, precedence and conflicts,
managed-config generation, base64 scan transport, helper output and
no-SDDM detection. Go tests use temporary directories and cover INI updates,
precedence, conflict blocking, atomic writes, validation, install/remove,
symlinks, ownership rules and unprivileged status. Runtime behavior in a real
SDDM session is still checked manually.
