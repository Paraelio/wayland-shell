# paraelio-sddm-helper

Privileged half of the Paraelio Shell SDDM theme manager. Standard library only;
no shell is executed by the helper.

```bash
go test ./...
go build -o paraelio-sddm-helper .
sudo ./install.sh            # install binary, Polkit policy and state directory
sudo ./install.sh --uninstall
```

The helper prints one JSON document on stdout and uses stable exit codes. The
QML side calls it as `pkexec /usr/bin/paraelio-sddm-helper <command> <argument>`
with structured arguments.

Commands:

| Command | Privilege | Effect |
|---------|-----------|--------|
| `status` | unprivileged | SDDM detection, effective configuration and conflicts |
| `version` | unprivileged | Helper version |
| `apply <theme-id>` | root | Install a personal theme if needed, write and verify `/etc/sddm.conf.d/99-paraelio-shell.conf` |
| `install <absolute-path>` | root | Validate and copy a theme as a root-owned system theme |
| `remove <theme-id>` | root | Remove a non-active, non-package-owned theme |

Security properties:

- Refuses privileged commands unless `euid == 0` and its own executable is
  root-owned and not group/world-writable.
- Validates identifiers as one safe path component and paths as absolute,
  control-character-free and symlink-free.
- Rejects symlinks and special files inside themes; never executes theme
  scripts; copies files with `root:root` ownership.
- Writes only the managed configuration file, preserving unrelated sections and
  keys, with a temporary file, `fsync` and atomic rename.
- Refuses the active theme and package-owned themes on removal.
- Never restarts SDDM.

See [`docs/sddm.md`](../../docs/sddm.md) for the full contract, precedence rules,
Polkit actions and troubleshooting.

Policy actions live in `polkit/io.github.paraelio.sddm.policy`:
`io.github.paraelio.sddm.apply`, `.install` and `.remove`, bound to
`/usr/bin/paraelio-sddm-helper` and the corresponding `argv1`.
