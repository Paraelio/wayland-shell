# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
While the major version is `0`, a minor release may contain breaking changes.

## [Unreleased]

### Added

- Automatic, idempotent migration of legacy QuickMuse user data from the
  `quickmuse` XDG config, state, cache and data directories into the new
  `paraelio-shell` directories. Existing destination files are preserved, the
  legacy directories are kept, and conflicts are logged.
- `tests/unit/migration.test.mjs`, covering fresh installs, conflicts,
  idempotency, dry runs and symlink preservation.

### Changed

- Rebranded the project as Paraelio Shell (`paraelio-shell`). Presentation uses
  `Paraelio Shell`; identifiers, XDG paths, the Quickshell configuration name,
  layer-shell namespaces, scripts and documentation use `paraelio-shell`.
- The Quickshell configuration is now `quickshell -c paraelio-shell`, installed
  at `~/.config/quickshell/paraelio-shell`.
- Distribution URLs now target `Paraelio/wayland-shell`.
- The bundled CAVA bar profile is `assets/cava/paraelio-shell-bar.ini`.
- `PARAELIO_SHELL_WALLPAPER_TRACE` and
  `PARAELIO_SHELL_SMOKE_INJECT_ERROR` replace the old environment variables;
  the old names remain accepted as temporary aliases.

### Breaking changes

- Hyprland `exec-once` and keybinding commands must replace `-c muse` with
  `-c paraelio-shell`.
- Layer-shell namespaces changed from `quickmuse-*` to `paraelio-shell-*`.
  Hyprland window rules that match the old names must be updated.

## [1.1.0] - 2026-12-08

### Added

- Screenshots of the main surfaces in the README.
- Notification actions, the Freedesktop default action, urgency-aware
  expiration and native `resident`/`transient` handling.
- Shared `NotificationCard` with plain, avatar, content-image and action
  layouts for toasts and the notification center.
- Grouped notification history with per-group expansion, per-app and global
  dismissal, timestamps and preserved expired entries.
- `notifications.expireTimeout`, `maxToasts`, `historyLimit` and
  `animationDuration` configuration fields, validation, JSON Schema and
  documentation.

### Changed

- `Notifs` now owns the full notification lifecycle, including expiration,
  deduplication by id, Do Not Disturb and history retention; visual components
  only render records and forward user intent.
- The notification server advertises only the capabilities the UI implements.
- Toasts and notification groups animate entry/exit, and hover pauses a toast's
  remaining lifetime.

### Fixed

- The wallpaper picker now applies the visually selected wallpaper instead of
  the stale service state.

### Removed

- `NotificationToast.qml`, replaced by the shared `NotificationCard.qml`.

## [1.0.0] - 2026-12-08

### Added

- XDG-compliant configuration (`Config`, `Defaults` and `src/lib/config.js`)
  with validation, documented defaults and an opt-in migration script.
- Runtime capability detection for optional tools and services, exposed
  through `quickshell -c muse ipc call capabilities status`.
- Pure-JavaScript unit tests, a Qt Quick test suite and GitHub Actions CI
  (QML lint, ShellCheck, Gitleaks, unit tests).
- Native wallpaper surface and picker.
- Generic external palette support through `theme.externalPalettePath`.

### Changed

- Audio, Bluetooth, networking, power profiles, idle inhibition and Hyprland
  actions use Quickshell's native services instead of `pactl`, `bluetoothctl`,
  `nmcli`, `hyprctl` and helper scripts.
- Media controls use generic MPRIS capabilities; no player is required or
  special-cased. Queue browsing shows an explicit unsupported state.
- Cover-art palette extraction samples the image with Qt Canvas instead of
  invoking ImageMagick.
- Lyrics and cover caches are bounded.
- HTTP requests share one helper with timeouts, capped retry backoff,
  cancellation, a bounded LRU cache and a JSON guard.

### Removed

- Personal paths, player-specific media logic, the default pywal palette path
  and the tracked local auto-commit helper.

## Versioning

- `MAJOR` for incompatible configuration or IPC changes.
- `MINOR` for new features and new roadmap items.
- `PATCH` for backward-compatible fixes.

Configuration fields are documented in `docs/config/README.md` and the JSON
schema in `docs/config/config.schema.json`.
