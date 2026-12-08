# Tests

Unit tests cover pure JavaScript modules under `src/lib/` and do not need a
compositor, network, or Quickshell install.

```bash
node --test tests/unit
```

QML integration and startup smoke tests are planned in QM-050 and require Qt 6
plus a disposable Hyprland session.
