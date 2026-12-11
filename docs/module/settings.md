# Settings panel

The settings panel is an exclusive floating window. It is a regular Wayland
toplevel, not a layer-shell overlay, so windows it spawns (such as the
fullscreen greeter preview) can be displayed above it. On Hyprland the shell
floats, sizes and centers the window when it opens; other compositors manage it
as a normal window. It hosts configuration sections that need more room than
the control center.

## Opening

```bash
quickshell -c paraelio-shell ipc call settings toggle
quickshell -c paraelio-shell ipc call settings open
quickshell -c paraelio-shell ipc call settings close
quickshell -c paraelio-shell ipc call settings status
```

`toggle` and `open` are no-ops when the login-theme section is disabled or SDDM
is not installed. `status` returns JSON with capability information, the
effective SDDM theme, conflicts, external overrides and the number of discovered
themes.

The surface is registered as `settings` in `src/lib/surfaces.js`, so opening it
closes any other exclusive surface. `Esc` or the compositor's close shortcut
clears the surface state.

## Layout

| Area | Contents |
|------|----------|
| Sidebar | Panel title and the **Tela de login** section |
| Header | Section title, active theme name/source and **Recarregar** |
| Banners | Missing helper, configuration conflicts/overrides, last error with details, last success |
| Theme grid | Discovered themes with asynchronous previews, source badge, active marker and warning marker |
| Details | Metadata, validity, warnings, apply/preview/install/remove actions and the third-party QML warning |

The panel is informational with respect to the effective SDDM configuration: it
shows the values actually read from `/usr/lib/sddm/sddm.conf.d`,
`/etc/sddm.conf.d` and `/etc/sddm.conf`, including files that win over the
managed file.

The panel is not kept above other windows. When the greeter preview opens
fullscreen, the panel stays behind it and is available again when the greeter
exits.

## States

| State | Behavior |
|-------|----------|
| SDDM missing | The whole content area shows an explanation; the shell and other surfaces keep working. |
| `sddm.enabled: false` | Same as missing, regardless of detection. |
| `sddm.enabled: "auto"` | The section is available only when `sddm`, `sddm-greeter-qt6` or `sddm-greeter-qt5` is detected. |
| Helper missing | Themes and configuration are listed; apply/install/remove stay disabled with a banner. |
| No themes | An empty state lists the scanned directories. |
| Invalid theme | The card shows an `inválido` label, the details explain why, and **Aplicar tema** is disabled. |
| Conflict | A red banner names the winning files; the helper also refuses to apply. |

## Keyboard

While the panel is open, `←` and `→` move the selection inside the current theme
row and `↑` and `↓` move by one row. The selection scrolls into view and updates
the details pane. `Esc` closes the panel.

## Actions

| Action | Effect |
|--------|--------|
| **Aplicar tema** | Calls `pkexec /usr/bin/paraelio-sddm-helper apply <id>`. Personal themes are installed first by the helper. Never restarts SDDM. |
| **Pré-visualizar** | Starts `sddm-greeter-qt6/5 --test-mode --theme <path>` unprivileged. The greeter opens fullscreen. Manual only. |
| **Instalar no sistema** | Calls `install <path>` for a personal theme and records it in the helper manifest. |
| **Remover tema** | Confirms, then calls `remove <id>`. The helper protects the active theme and package-owned themes. |

After a successful mutation the service re-reads the configuration and rescans
the theme directories. Errors are displayed with the helper's message and
detail lines.

## Delegation

All privileged work belongs to
[`tools/sddm-helper`](../../tools/sddm-helper). The QML layer never writes to
`/etc` or `/usr/share/sddm`, never invokes a root shell and never restarts
`sddm.service`. See [SDDM login themes](../sddm.md) for the metadata format,
precedence rules, helper contract and security model.
