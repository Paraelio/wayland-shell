# Contributing

Paraelio Shell is a Quickshell configuration for Hyprland, written in QML and
JavaScript. There is no build system and no package manifest.

## Development setup

- Quickshell 0.3.2 (tested) and Qt 6 with `QtQuick.Effects`
- Hyprland for a real runtime session
- Node.js 20+ for the pure-JavaScript unit tests
- `shellcheck` for the shell scripts

Install the repository as the `paraelio-shell` configuration:

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell
quickshell -c paraelio-shell
```

The Quickshell config name is `paraelio-shell`, so the directory name and the
`-c paraelio-shell` argument must match.

## Validation

Run the checks that apply to your change:

```bash
scripts/qml-lint.sh          # Qt 6 qmllint (0 errors baseline)
scripts/qml-test.sh          # Qt Quick tests (offscreen)
node --test tests/unit       # pure-JS tests
shellcheck scripts/*.sh
/usr/lib/qt6/bin/qmlformat -i path/to/Changed.qml
```

The `qmllint` on `PATH` can be Qt 5 and fails silently; use
`/usr/lib/qt6/bin/qmllint`, or the script above. Runtime behavior must be
checked in a Hyprland session and described in the pull request.

## Pull requests

- Keep one feature, fix or roadmap item per pull request.
- Use Conventional Commits, for example `fix(BarSystem): compute CPU usage from /proc/stat deltas`.
- Explain what changed, why, how it was validated, and which Hyprland session
  was used for manual testing.
- Do not include personal configuration, secrets or generated caches.
- Update the documentation when a user-visible behavior changes.

See `AGENTS.md` for the repository layout and `ROADMAP.md` for planned work.
