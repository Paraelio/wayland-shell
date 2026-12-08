# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
While the major version is `0`, a minor release may contain breaking changes.

## [Unreleased]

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
