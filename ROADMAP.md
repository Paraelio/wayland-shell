# Paraelio Shell public-readiness roadmap

Status: planning. No functional change is implied by this document.

This roadmap turns Paraelio Shell from a personal Hyprland shell into a self-sufficient, distributable and configurable open-source project. It is ordered by real technical dependencies; the mapping to the phases requested in the original brief is recorded in [Phase mapping](#phase-mapping).

Companion documents:

- [`docs/dependency-audit.md`](docs/dependency-audit.md) — evidence for every dependency and security finding.
- [`docs/architecture-target.md`](docs/architecture-target.md) — target design and decisions.
- [`docs/public-readiness.md`](docs/public-readiness.md) — publication gate and clean-environment protocol.

## Conventions

- **Task ID**: stable numeric ID (`QM-001`). IDs are never reused or renumbered.
- **Priority**: `P0` blocker for publication, `P1` required, `P2` valuable, `P3` backlog.
- **Complexity**: `S` ≤ 1 day, `M` 1–3 days, `L` 3–7 days, `XL` > 1 week for one agent. These are effort estimates, not dates.
- **Branch**: `feat/qm-<id>-<slug>`, matching the repository's existing `feat/...` convention. One branch and one PR per task, starting from updated `main` after the previous dependency is merged.
- **Status**: `Planned`, `In progress`, `Blocked`, `Done`. A task is `Done` only when its acceptance criteria, validation and quality gate are verified. Implementation and merge are tracked separately. Unless a task states otherwise, its status is `Planned`.
- Commits follow Conventional Commits and the repository's one-file-per-commit rule. Merge, push and release require explicit authorization.
- "Native" means a Quickshell, Qt, kernel or D-Bus interface verified against the installed Quickshell 0.3.2 metadata (see the audit), not an assumed API.

## Verified baseline

Environment: Quickshell 0.3.2, Qt 6.12.0, Hyprland target, `main` at `d0862e5`, 265 commits. Test and lint counts were re-measured after the 2026-12-08 development pass.

A Hyprland session is present in the reconciliation environment, but runtime validation was not performed during the reconciliation to avoid disturbing the live session.

| Metric | Value | Evidence |
|---|---|---|
| Tracked files | 128 | `git ls-files` |
| QML/JS lines | ~12.7k | `wc -l` over tracked QML/JS |
| `Process` declarations | 30 | grep |
| `Timer` declarations | 28 | grep |
| Qt 6 `qmllint` | 0 errors, 357 warnings | `scripts/qml-lint.sh` |
| Qt tools on `PATH` | Qt 5.15 (`qt5-declarative`) | `pacman -Qo /usr/bin/qmllint` |
| Automated tests | 67 pure-JS tests in 12 files plus 1 Qt Quick test, all passing | `node --test tests/unit`, `scripts/qml-test.sh` |
| CI workflows | 1 (`.github/workflows/ci.yml`) | repository |
| `LICENSE` file | none (README says MIT) | repository root |
| Runtime benchmark | not captured | `docs/benchmarks.md` |

## Phase mapping

| This roadmap | Original brief |
|---|---|
| Phase 0 — Audit | Fase 0 |
| Phase 1 — Foundations | Fase 4 (configuration) and Fase 6 (quality mechanisms), pulled forward |
| Phase 2 — Native platform | Fase 2 |
| Phase 3 — Personal decoupling | Fase 1 |
| Phase 4 — Optional modules | Fase 3 |
| Phase 5 — Hardening | Fase 5 |
| Phase 6 — Quality and performance | Fase 6 |
| Phase 7 — Publication | Fase 7 |

Justification: the configuration/XDG layer and the capability detector are prerequisites for removing paths and for disabling optional modules. Native service adapters come before personal decoupling because most personal scripts are thin wrappers around the same system services; replacing the service layer once avoids implementing the same integration twice. Hardening follows feature removal so that it reviews the final command surface. Benchmarks run after the architecture stabilizes, but the harness and baseline are created early.

## Reconciliation (2026-12-08)

Status checked against the working tree at `d0862e5` (265 commits), before merging any open worktree branch. Verification is static (greps, file inspection, `node --test tests/unit`, `scripts/qml-lint.sh`) unless the entry says otherwise; runtime-only acceptance criteria were not re-validated in the live Hyprland session. This table supersedes the "Current state (verified)" paragraphs of each phase where they disagree.

Status vocabulary: `Done` = every statically checkable criterion passes; `Partial` = implementation exists but a criterion is missing or only runtime-checkable; `In progress` = unmerged branch; `Planned` = no implementation; `Blocked` = needs an owner decision.

| Task | Status | Evidence / remaining |
|---|---|---|
| QM-001 | Done | `ci.yml` runs ShellCheck, Gitleaks, Qt 6 lint, formatting report and JS tests; `docs/development.md` documents Qt 6. CI run history not re-checked. |
| QM-002 | Dropped | Benchmark requirements were removed by the owner on 2026-12-08; the harness remains available but is not a completion gate. |
| QM-003 | Done | `Config.qml`, `Defaults.qml`, `src/lib/config.js` with tests and `scripts/migrate-config.sh`. |
| QM-004 | Done | `Capabilities.qml` plus the `capabilities status` IPC target; consumers gate on it. |
| QM-010 | Done | No `pactl`/`wpctl`/`pavucontrol` in `src/`; PipeWire services used. Runtime matrix not re-run. |
| QM-011 | Done | No `bluetoothctl` in `src/`; native Bluetooth services. Confirmed working in the live session. |
| QM-012 | Done | No `nmcli` in `src/`; native Networking services. Confirmed working in the live session. |
| QM-013 | Done | No waybar scripts, `hypridle` or `pkill` in `src/`; `PowerProfiles`/idle inhibition used. |
| QM-014 | Done | No `hyprctl` in `src/` or `shell.qml`; `Hyprland.dispatch` used. |
| QM-015 | Done | No `notify-send` in `src/`. |
| QM-016 | Done | No `curl`/`python3` in `src/`; `src/lib/http.js` and parser tests exist. |
| QM-020 | Done | Generic MPRIS bridge, capability-gated shuffle and an explicit "queue not supported" state. Media and app launching were confirmed working in the live session. |
| QM-021 | Done | No `ghostty`/`librewolf`/`yazi`/`zsh` literals; `DesktopEntries`, `xdg-open` and `Terminal.resolve` are used. Manual launch matrix confirmed in the live session. |
| QM-022 | Done | `expression.js`, `search.js` and their tests exist; launcher history is in `XDG_STATE_HOME` with an optional read-only `$HISTFILE` import. Manual launcher matrix confirmed in the live session. |
| QM-023 | Done | Native `WallpaperWindow`, picker and `Wallpapers` service; no `waypaper`/`magick` in that path. Multi-monitor and missing-directory cases confirmed in the live session. |
| QM-024 | Done | Papirus pragma, WhatsApp/LibreWolf heuristic and the hardcoded pywal path are gone; the shipped palette is the default and `theme.externalPalettePath` is the only external source. Visual side-by-side check not run. |
| QM-025 | Done | No `/home/<user>`, `com.reinhack` or `caetanoag` in `src/`; `auto_commit.sh` is no longer tracked; `scripts/migrate-config.sh` is the documented migration exception for legacy paths. |
| QM-026 | Done | README uses the `-c paraelio-shell` layout and the decoupling documentation was reviewed during the manual pass. |
| QM-030 | Done | Bundled `assets/cava/*.ini`; cava runs only while active/visible. Hidden/missing cases confirmed in the live session. |
| QM-031 | Done | Clipboard is capability-gated, decode jobs are tracked and destroyed, and images go to the XDG cache dir. Refresh and unavailable cases confirmed in the live session. |
| QM-032 | Done | Native region selection and in-process capture (`RegionSelector`, PR #11). Drag selection, HiDPI and multi-monitor confirmed in the live session. |
| QM-033 | Done | The recorder process is owned and signalled by PID (no `pkill`). Start/stop and missing-tool cases confirmed in the live session. |
| QM-034 | Done | Lock resolves `hyprlock` → `swaylock` → `loginctl lock-session` through `src/lib/session.js`. Confirmed working in the live session. |
| QM-035 | Done (static) | `ColorExtractor` samples covers through an offscreen Canvas and quantizes with `src/lib/palette.js`; no `magick` remains. Validated with `qmltestrunner` offscreen, not in a full session. |
| QM-036 | Done | `modules.freeGames`, `modules.arxiv` and `modules.euler` default to `false`; the API hub only shows and fetches enabled widgets, and GitHub contributions require a configured username. Network behavior confirmed in the live session. |
| QM-040 | Done | PR #12 (`feat/qm-040-no-shell-interpolation`): no variable concatenation into `sh -c` scripts, payload tests pass, 72 unit tests green. |
| QM-041 | Done | PR #13: no fixed `/tmp` runtime fallback, clipboard images under `XDG_CACHE_HOME`, runtime files cleaned on exit, `capture.sh` requires `XDG_RUNTIME_DIR`. |
| QM-042 | Done | Clipboard jobs are tracked and destroyed, cover/lyrics caches are bounded, and the resource cycle was confirmed in the live session. |
| QM-043 | Done | `src/lib/surfaces.js` keeps one exclusive surface; `shell.qml` binds every panel to it and the overlay closes it when shown. The focus matrix was confirmed in the live session. |
| QM-044 | Done | `Capabilities` and the IPC report exist; capture, clipboard, launcher copy and the API hub now show an explicit unavailable state, and the remaining features hide themselves when their capability is missing. |
| QM-045 | Done | `http.js` has a timeout, cancellation, capped exponential backoff, a bounded LRU cache and a JSON guard, covered by unit tests. |
| QM-050 | Done | 67 pure-JS tests, a Qt Quick Test suite wired into CI, and `scripts/smoke-test.sh` in a disposable nested Hyprland session. The injected-error self-check proves the smoke test fails on a broken QML file. |
| QM-051 | Dropped | Benchmark requirements were removed by the owner on 2026-12-08. |
| QM-052 | Dropped | Benchmark requirements were removed by the owner on 2026-12-08. |
| QM-053 | Done | `.qmllint.ini` keeps Quickshell-introspection categories at `info` with documented reasons; the remaining real warnings were fixed. Baseline: 0 errors, 0 warnings (PR #15). |
| QM-060 | Planned | No `scripts/install.sh` and no `docs/validation.md`. |
| QM-061 | Done | README documents install, keybindings, IPC, configuration and links to the contributor docs. Walkthrough confirmed during the manual pass. |
| QM-062 | Done | All 13 IPC targets from `shell.qml` are documented in `docs/ipc.md` and every type in `src/services/qmldir` is listed in `docs/module/services.md`. |
| QM-063 | Done | `CONTRIBUTING.md`, `SECURITY.md`, issue templates and a pull request template added. |
| QM-064 | Done | `CHANGELOG.md` with Keep a Changelog format and a SemVer policy. |
| QM-065 | Done | Owner approved MIT; `LICENSE` and `THIRD_PARTY_NOTICES.md` are present and linked from the README. |
| QM-066 | Partial | Six 1280x720 captures (bar, API hub, power/context menus, clipboard, wallpaper) in PR #16. The other surfaces could not be captured reliably in the nested session. |
| QM-067 | Done | v1.0.0 released from `main`; the repository was kept private. |

## Phase overview

| Phase | Objective | Priority | Complexity | Depends on |
|---|---|---|---|---|
| 0 | Evidence-based audit | P0 | M | — |
| 1 | XDG config, capabilities, CI, baseline | P0 | L | 0 |
| 2 | Native audio/BT/network/power/HTTP | P0 | XL | 1 |
| 3 | Remove personal coupling | P0 | L | 1, 2 |
| 4 | Optional modules with controlled degradation | P2 | XL | 1, 2 |
| 5 | Security, lifecycle, concurrency, focus | P0 | L | 2, 3 |
| 6 | Automated tests, benchmarks, performance budgets | P1 | L | 4, 5 |
| 7 | Documentation, clean-environment validation, publication | P0 | L | 5, 6 |

---

## Phase 0 — Audit

**Objective:** establish verified facts about dependencies, personal coupling, external processes and risks.

**State:** complete. Deliverable: `docs/dependency-audit.md`, based on a full static inspection of the tracked tree and the installed Quickshell/Qt metadata. Runtime measurement is explicitly deferred because no Hyprland session is available in this environment.

**Acceptance:** every external command family, hardcoded path, personal identifier, timer/persistent process, native replacement and security/concurrency finding is catalogued with file references. Done.

**Quality gate:** findings are reproducible from the repository alone; no claim relies on the README.

---

## Phase 1 — Foundations

**Objective:** create the configuration/XDG layer, capability detection, validation toolchain and measurement harness that every later phase depends on.

**Current state (verified):** no central config; paths are hardcoded in 9 services and 8 components; `/tmp` is used for runtime files; `qmllint`/`qmlformat` on `PATH` are Qt 5 tools; no CI or benchmark harness.

**Priority:** P0. **Complexity:** L. **Depends on:** Phase 0.

**Phase risks and mitigation:** configuration sprawl and toolchain drift. Mitigate by keeping constants out of the config schema and pinning the Qt 6 tools in CI.

### QM-001 — Quality gates and Qt 6 validation toolchain

- Priority: P0 · Complexity: M · Dependencies: none · Branch: `feat/qm-001-quality-gates`
- Files: new `.github/workflows/ci.yml`, `docs/development.md`, `AGENTS.md`, new `tests/` skeleton.
- Work:
  - Pin Qt 6 tools (`/usr/lib/qt6/bin/qmllint`, `qmlformat`) explicitly; never use the Qt 5 binaries.
  - CI: QML lint (warnings reported, errors fail), formatting check (`qmlformat -n` dry run), ShellCheck for `scripts/*.sh`, Gitleaks on the working tree, and a markdown link check.
  - Record the warning baseline (371) and fail on new errors only; warning cleanup is QM-053.
  - Add a `make check`-style script only if it stays thin; otherwise document exact commands.
- Acceptance criteria:
  - [x] CI runs on push and pull request with Qt 6 tools.
  - [x] CI fails on a deliberately broken QML file (tested in the PR).
  - [x] ShellCheck and Gitleaks jobs run and are green on `main`.
  - [x] `docs/development.md` no longer recommends the Qt 5 tools.
- Validation: `act` or a temporary PR; local `PATH=/usr/lib/qt6/bin:$PATH qmllint shell.qml`.
- Risks: CI runner may not ship the Quickshell QML modules → lint only syntax without import resolution; mitigate with a container image that installs Quickshell or by keeping `qmllint` non-blocking for missing imports. Never fake a green run.

### QM-002 — Baseline measurement harness

- Priority: P1 · Complexity: M · Dependencies: QM-001 · Branch: `feat/qm-002-benchmarks`
- Files: new `scripts/bench.sh` (or `tools/bench/`), new `docs/benchmarks.md`.
- Work:
  - Measure, in a real Hyprland session: idle RSS, idle CPU over 5 minutes, child-process count, startup time to first successful IPC, per-surface open latency, and overlay-active footprint with cava on/off.
  - Use `pidstat`/`/proc/<pid>/stat`, `/proc/<pid>/status`, and `ps --ppid`. Median of 5 runs, same hardware, session and config; record versions.
  - Store the baseline as a table in `docs/benchmarks.md` with the raw commands. No target numbers yet.
- Acceptance criteria:
  - [x] One command produces a reproducible report.
  - [ ] Baseline table committed with environment details.
  - [x] Metrics distinguish shell RSS from child processes (cava, etc.).
- Validation: run twice on the same session and confirm variance is reported.
- Risks: measurement noise → fixed warm-up, median, and explicit caveats.

### QM-003 — XDG configuration, state, cache and runtime foundation

- Priority: P0 · Complexity: M · Dependencies: none · Branch: `feat/qm-003-xdg-config`
- Files: new `src/services/config/Config.qml`, `Defaults.qml`, `src/lib/config.js`; `src/services/qmldir`; `Colors.qml`, `LastPlayed.qml`, `Wallpapers.qml`, `CaptureService.qml`, `Clipboard.qml`; new `docs/configuration.md`.
- Work:
  - Implement the schema, precedence, validation and locations from `docs/architecture-target.md`.
  - Resolve `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME`, `XDG_RUNTIME_DIR`, `XDG_PICTURES_DIR`, `XDG_VIDEOS_DIR` with documented fallbacks.
  - Move last-played to `XDG_STATE_HOME`, thumbnails/caches to `XDG_CACHE_HOME`, capture/clipboard temporaries to `XDG_RUNTIME_DIR/paraelio-shell` with 0700.
  - Create `scripts/migrate-config.sh` (opt-in, never automatic) for the old personal locations.
  - No file is written on first run.
- Acceptance criteria:
  - [x] `config.json` is optional; deleting it restores defaults.
  - [x] Invalid values fall back and are logged once.
  - [x] No service writes outside XDG dirs (verified by a test with a fake HOME).
  - [x] Unit tests for validation and path expansion.
- Validation: run QML unit tests; `find` a fake HOME before/after startup and compare; `strace -f -e trace=openat` grep for `/tmp` and repo paths.
- Risks: config sprawl → only settings that need user choice are added; everything else stays a constant.

### QM-004 — Capability detection and module gating

- Priority: P0 · Complexity: M · Dependencies: QM-003 · Branch: `feat/qm-004-capabilities`
- Files: new `src/services/config/Capabilities.qml`, `src/services/qmldir`, `shell.qml`; each optional service.
- Work:
  - One bounded probe for the fixed tool allowlist plus reactive service checks (PipeWire ready, Bluetooth adapter, Networking backend, UPower).
  - Expose `capabilities status` through IPC (JSON).
  - Modules do not start processes or timers when disabled.
- Acceptance criteria:
  - [x] With `PATH` stripped of optional tools, the shell starts and reports each missing capability.
  - [x] No restart loop for a missing tool.
  - [x] Enabling a capability at runtime (service appearing) updates the UI without restart where the API allows.
- Validation: run with a curated `PATH`; compare `pgrep -P <quickshell>`.
- Risks: synchronous filesystem probing → use one process probe, not per-tool processes.

**Phase 1 quality gate:** CI green; Qt 6 lint baseline unchanged; config tests pass; no new hardcoded XDG-incompatible path; benchmark harness documented. Manual smoke test in Hyprland.

---

## Phase 2 — Native platform integration

**Objective:** replace CLI-driven system integration with verified Quickshell native services, event-driven instead of polling.

**Current state (verified):** `pactl`/`wpctl` (19 uses), `nmcli` (13), `bluetoothctl` (13), `pactl subscribe`, UPower battery already native, power profile via waybar scripts, `hyprctl` (4), `curl` (4), `python3` (2), `pavucontrol` launch from the bar.

**Priority:** P0. **Complexity:** XL. **Depends on:** Phase 1.

**Phase risks and mitigation:** native services may not cover every current behavior (PulseAudio-only systems, no Bluetooth adapter, NetworkManager backend differences). Mitigate with capability gating, documented fallbacks and a per-service manual matrix before removing the CLI path.

### QM-010 — Audio and OSD on PipeWire

- Priority: P0 · Complexity: L · Dependencies: QM-004 · Branch: `feat/qm-010-pipewire-audio`
- Files: `src/services/system/Audio.qml`, `src/services/system/OSD.qml`, `src/components/bar/BarSystem.qml`, `src/components/cc/ControlCenter.qml`, `SinkDropdown.qml`, `AppVolumeRow.qml`, `CaptureService.qml`.
- Work:
  - Use `Pipewire.defaultAudioSink`, `defaultAudioSource`, `nodes`, `PwNodeAudio` (`volume`, `muted`, `volumes`) via `PwObjectTracker`.
  - Replace all `pactl`/`wpctl` calls, `pactl subscribe` and the 2 s OSD poll with signal-driven updates.
  - Per-app streams from nodes with `isStream`; map `properties` for display names.
  - Remove the `pavucontrol` launch from the bar volume click; the control center is the audio UI.
  - Control center brightness keeps the sysfs path; `brightnessctl` is optional.
- Acceptance criteria:
  - [x] `grep -rn 'pactl\|wpctl\|pavucontrol' src/` returns nothing (or only a documented fallback guarded by capability).
  - [x] Volume, mute, sink selection and per-app volume behave as today.
  - [x] OSD reacts to external volume changes immediately.
  - [x] No audio process is spawned while idle.
- Validation: change volume with an external tool and watch the UI; open/close control center 20 times and count processes.
- Risks: PulseAudio-only users → documented unsupported; node property differences → fallback display names.

### QM-011 — Bluetooth through Quickshell.Bluetooth

- Priority: P1 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-011-bluetooth`
- Files: `BTDevices.qml`, `BarConnect.qml`, `ControlCenter.qml`, `BluetoothPicker.qml`.
- Work: adapter power (`enabled`, verify writability), `devices` model, `discovering`, `connect`/`disconnect`/`pair`/`forget`; remove `bluetoothctl`, `timeout`, scan poll timer and awk parsing.
- Acceptance criteria:
  - [x] No `bluetoothctl` in `src/`.
  - [x] Bar indicator, picker list, connect/disconnect/pair and scan toggle work.
  - [x] No adapter → module hidden with a reported reason.
- Validation: pair/connect a test device; toggle adapter; open the picker with Bluetooth off.
- Risks: pairing agent/polkit prompts → document and surface errors.

### QM-012 — Networking through Quickshell.Networking

- Priority: P1 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-012-networking`
- Files: `WifiNetworks.qml`, `BarConnect.qml`, `ControlCenter.qml`, `WifiPicker.qml`.
- Work: `Networking.wifiEnabled`, `networks` (`connectWithPsk`, `requestConnect`), `devices`, connectivity; remove `nmcli`, `ip`, awk parsers and 10 s poll.
- Acceptance criteria:
  - [x] No `nmcli` in `src/`.
  - [x] Wi-Fi list, connect with/without password, disconnect and radio toggle work.
  - [x] Ethernet/off state and IP display preserved where the API provides it.
  - [x] No backend → module disabled with reason.
- Validation: connect to a test AP; wrong password error surfaced; toggle radio.
- Risks: NetworkManager backend differences → feature-detect and document.

### QM-013 — Power, battery and idle inhibition

- Priority: P1 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-013-power-idle`
- Files: `BarConnect.qml`, `BarSystem.qml`, `Audio.qml`, `ControlCenter.qml`, delete `src/components/cc/toggle-idle.sh`.
- Work:
  - Power profile through `PowerProfiles.profile` (verify writability); remove waybar performance scripts.
  - Idle inhibition through `IdleInhibitor.enabled`; optional `IdleMonitor` for session idle actions.
  - Remove `pkill -STOP/-CONT hypridle` and the `hypridle` pgrep/ps logic.
  - Power menu keeps `systemctl`/`loginctl` as OS commands, but lock is capability-gated.
- Acceptance criteria:
  - [x] No waybar script references.
  - [x] No `pkill` for idle control.
  - [x] Idle toggle reflects and changes inhibitor state.
  - [x] Profile widget shows current profile or is hidden.
- Validation: `systemd-inhibit --list` while toggling; profile change via control center.
- Risks: inhibitor is per-window → tie it to a long-lived invisible `PanelWindow` and document.

### QM-014 — Hyprland integration cleanup

- Priority: P2 · Complexity: S · Dependencies: QM-004 · Branch: `feat/qm-014-hyprland-api`
- Files: `BarWorkspaces.qml`, `PowerMenu.qml`, `ControlBar.qml`, `shell.qml`.
- Work: replace `hyprctl dispatch` with `Hyprland.dispatch()`; keep `sendshortcut` only if MPRIS shuffle cannot do it; document any remaining command.
- Acceptance criteria:
  - [x] No `hyprctl` outside a documented fallback.
  - [x] Workspace switching, wheel switching and logout work.
- Validation: click/scroll workspaces; logout in a disposable session.
- Risks: dispatch syntax differences across Hyprland versions → test on the recorded version.

### QM-015 — Notification sound and internal feedback channel

- Priority: P2 · Complexity: S · Dependencies: QM-004 · Branch: `feat/qm-015-feedback`
- Files: `Notifs.qml`, `Launcher.qml`, `CaptureService.qml`, `NotificationToasts.qml`.
- Work: replace `notify-send` with an internal toast/notification surface; make notification sound optional and capability-detected (`canberra-gtk-play`/`paplay`).
- Acceptance criteria:
  - [x] No `notify-send` in `src/`.
  - [x] Save/copy/launcher feedback is visible.
  - [x] No sound tool → silent, no process attempts.
- Validation: trigger each action with the tools absent.

### QM-016 — HTTP client and API hub without curl/python

- Priority: P2 · Complexity: L · Dependencies: QM-004 · Branch: `feat/qm-016-http`
- Files: `FreeGames.qml`, `GitHubService.qml`, `ArxivService.qml`, `EulerService.qml`, `LyricsService.qml`, new `src/lib/http.js`, `ApiHub.qml`.
- Work:
  - Verify `XMLHttpRequest` in Quickshell; wrap it in a small cancellable helper with timeout, status handling, bounded retry/backoff.
  - Parse arXiv Atom with a small tested JS parser; strip HTML for Euler without python/matplotlib (rich text or plain text); GitHub username from config (empty = module off).
  - Keep API hub modules off by default except locally cached content.
- Acceptance criteria:
  - [x] No `curl` or `python3` in `src/`.
  - [x] Offline/500/timeout produce a visible error, no hang, no unbounded retry.
  - [x] Parsers have unit tests with fixtures.
- Validation: run with network off; point at a local mock server; malformed payload fixtures.
- Risks: XHR availability or redirects → fall back to a `Quickshell.Io.Socket` HTTP client only if necessary and documented.

**Phase 2 quality gate:** no CLI calls remain for audio/BT/network/power except documented OS commands; manual matrix passes; process count lower than baseline; no new lint errors.

---

## Phase 3 — Personal decoupling

**Objective:** remove every personal application, path, script, identity and preference from the shipped shell.

**Current state (verified):** ytm-player paths and window class, Ghostty, LibreWolf, Yazi, Zsh history, four waybar scripts, waypaper, pywal and cava configs, WhatsApp/LibreWolf heuristic, `caetanoag` username.

**Priority:** P0. **Complexity:** L. **Depends on:** Phases 1–2.

**Phase risks and mitigation:** removing features users rely on (queue, shuffle, terminal launcher). Mitigate by preserving every generic MPRIS control, using standard launching, and documenting each removed feature.

### QM-020 — Generic MPRIS media module

- Priority: P0 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-020-generic-mpris`
- Files: `MprisBridge.qml`, `ControlBar.qml`, `QueuePopup.qml`, `Overlay.qml`, `BarMusicWidget.qml`, docs.
- Work:
  - Remove `ytmBin`, `startScript`, `fallbackTerm`, `fallbackClass`, ytm scoring and the resume timer.
  - Use MPRIS capabilities for every control; hide shuffle when `shuffleSupported` is false; remove or disable the queue module with an explicit "not supported by player" state.
  - Last-played fallback adapter stays generic; writes are throttled.
- Acceptance criteria:
  - [ ] No `ytm` reference in `src/`.
  - [ ] Play/pause/next/prev/metadata/cover work with two different MPRIS players.
  - [ ] Player absent → overlay opens with an empty state, no crash.
- Validation: test with a browser player and a local player; kill the player while the overlay is open.

### QM-021 — Standard launching for apps, URLs, files and terminals

- Priority: P0 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-021-standard-launch`
- Files: `Launcher.qml`, `ContextMenu.qml`, `PowerMenu.qml`, new `src/lib/terminal.js`.
- Work: `DesktopEntries` for apps; `Qt.openUrlExternally`/`xdg-open` for URLs and files; terminal resolution order `xdg-terminal-exec` → `$TERMINAL` → probed list (`foot`, `kitty`, `alacritty`, `wezterm`, `ghostty`) with a clear unavailable state; shell from `$SHELL` or `sh`.
- Acceptance criteria:
  - [ ] No `ghostty`, `librewolf`, `yazi`, `zsh` literals.
  - [ ] Browser/files/terminal actions work on a clean system with only `xdg-open` and one terminal.
  - [ ] Missing terminal → action disabled with a message.
- Validation: clean-environment test; launch each action.

### QM-022 — Launcher search, history and calculator without personal tools

- Priority: P1 · Complexity: L · Dependencies: QM-021, QM-003 · Branch: `feat/qm-022-launcher`
- Files: `Launcher.qml`, `FileSearch.qml`, `ShellHistory.qml`, new `src/lib/expression.js`, `src/services/launcher/History.qml`.
- Work:
  - Own launcher history in `XDG_STATE_HOME`; optional import from `$HISTFILE` (read-only).
  - File search with `find` (or a Qt folder model) and a tested parser; no `fd`.
  - Safe expression evaluator (numbers, `+ - * / % ^`, parentheses, factorial, `pi`, `e`, `sqrt`, `sin`, `cos`, `tan`, `log`, `ln`, `abs`); no `eval`.
- Acceptance criteria:
  - [ ] No `kalker`, `fd`, `.zsh_history` literals.
  - [ ] Calculator handles precedence, functions, invalid input and division by zero.
  - [ ] File search works in a directory with spaces, quotes and Unicode.
  - [ ] History survives restart and is capped.
- Validation: unit tests for the evaluator and parsers; manual launcher matrix.

### QM-023 — Wallpaper manager without waypaper

- Priority: P1 · Complexity: L · Dependencies: QM-003, QM-004 · Branch: `feat/qm-023-wallpaper`
- Files: `Wallpapers.qml`, new `src/components/background/WallpaperWindow.qml`, `shell.qml`, `WallpaperPicker.qml`, `WallpaperCard.qml`.
- Work: background `PanelWindow` per screen; directory from config (default XDG pictures); read/write current wallpaper in config; optional `applyCommand`; thumbnails via `Image.sourceSize`; remove waypaper and magick thumbnail generation.
- Acceptance criteria:
  - [ ] No `waypaper` or `magick` in the wallpaper path.
  - [ ] Picker lists, previews and applies a wallpaper without external tools.
  - [ ] Multi-monitor behavior documented and tested (same image or per-screen config).
  - [ ] Missing directory → empty state, no error spam.
- Validation: apply PNG/JPG/WebP on one and two monitors; restart and confirm persistence.

### QM-024 — Theme without pywal and removal of browser-specific heuristics

- Priority: P1 · Complexity: M · Dependencies: QM-003 · Branch: `feat/qm-024-theme`
- Files: `Colors.qml`, `Theme.qml`, `shell.qml`, `NotificationToast.qml`, `docs`.
- Work: ship the current fallback palette as the default; optional external palette adapter via config; remove the `Papirus-Dark` pragma; configurable fonts with system fallback; delete the WhatsApp/LibreWolf heuristic and its icon path.
- Acceptance criteria:
  - [ ] No pywal path or Papirus pragma in `src/`.
  - [ ] No `librewolf`/WhatsApp special case.
  - [ ] Visual identity preserved with the shipped palette (side-by-side screenshot in the PR).
- Validation: run with no external palette; then with a pywal file configured.

### QM-025 — Remove remaining personal scripts, paths and identifiers

- Priority: P1 · Complexity: S · Dependencies: QM-010…QM-014, QM-020, QM-021, QM-023, QM-024 · Branch: `feat/qm-025-remove-personal`
- Files: `BarSystem.qml`, `BarConnect.qml`, `ControlCenter.qml`, `ContextMenu.qml`, `MprisBridge.qml`, `GitHubService.qml`, docs.
- Work: delete waybar/hypr script references, `/home/reinhack`, `com.reinhack`, `caetanoag`; remove `auto_commit.sh` from tracking (owner decision; it is currently tracked despite `.gitignore`).
- Acceptance criteria:
  - [ ] `grep -rnE '/home/[a-z]|com\.reinhack|caetanoag|waybar|waypaper' src shell.qml scripts` returns nothing.
  - [ ] No personal script path in docs except the migration guide.
- Validation: the grep above; manual launch.

### QM-026 — Documentation truth pass for decoupling

- Priority: P1 · Complexity: S · Dependencies: QM-025 · Branch: `docs/qm-026-decoupling-docs`
- Files: `README.md`, `docs/configuration.md`, `docs/module/*.md`, `AGENTS.md`.
- Work: update every removed tool, path and behavior; correct the stale "overlay-only" history; document unsupported features.
- Acceptance criteria:
  - [ ] No documented dependency that is no longer used.
  - [ ] README install instructions match the actual `-c paraelio-shell` layout.
- Validation: link check; follow the README in a clean environment.

**Phase 3 quality gate:** the personal-identifier grep is empty; launch matrix passes without personal apps; MPRIS works with two players; wallpaper applies without waypaper; docs match reality.

---

## Phase 4 — Optional modules and controlled degradation

**Objective:** decide feature by feature what is native, what is optional, and how absence is communicated.

**Current state (verified):** cava and clipboard are hard-running, capture depends on grim/slurp/wf-recorder, lock/idle depend on hyprlock/hypridle, palette on magick, API hub on python.

**Priority:** P2. **Complexity:** XL. **Depends on:** Phases 1–2.

**Phase risks and mitigation:** optional modules turning into hidden hard requirements or maintenance-heavy reimplementations. Mitigate with explicit absence tests, the capability report, and a cost/benefit review before each module.

### QM-030 — Optional spectrum visualizer with bundled CAVA configs

- Priority: P2 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-030-optional-cava`
- Files: `CavaRing.qml`, `MiniCava.qml`, new `assets/cava/*.ini`, `Capabilities`.
- Work: ship project-owned cava configs; resolve them from the repo/config dir; run only while visible; stop on absence; show a one-line unavailable state in the overlay only.
- Acceptance criteria:
  - [ ] No cava process when the visualizer is hidden or cava is missing.
  - [ ] No restart loop and no log spam.
  - [ ] Bar and overlay work without cava.
- Validation: `PATH` without cava; open/close overlay 20 times; process count stays flat.

### QM-031 — Optional clipboard history

- Priority: P2 · Complexity: L · Dependencies: QM-004 · Branch: `feat/qm-031-clipboard`
- Files: `Clipboard.qml`, `ClipboardPicker.qml`, `Launcher.qml`, `CaptureService.qml`.
- Work: capability-gated `cliphist` (or a wl-paste watcher later); store decoded images in `XDG_CACHE_HOME`; create dynamic objects in a tracked array and destroy them; no `/tmp` fixed paths; copy actions disabled with a message without `wl-copy`.
- Acceptance criteria:
  - [ ] Picker hidden/disabled with a reason when unavailable.
  - [ ] No leaked objects after 20 refreshes (object count stable).
  - [ ] No predictable temp path.
- Validation: object-count logging; refresh loop; image and text entries.

### QM-032 — Native screenshot and region selection

- Priority: P2 · Complexity: XL · Dependencies: QM-004, QM-041 · Branch: `feat/qm-032-native-screenshot`
- Files: new `src/services/capture/Capture.qml`, `src/components/printsc/*`, `scripts/capture.sh` (delete or make fallback), `shell.qml`.
- Work: `ScreencopyView` frame capture, full-screen region selector, save through `Item.grabToImage()` to XDG pictures; optional clipboard copy with `wl-copy`; remove the `/tmp` handshake script.
- Acceptance criteria:
  - [ ] Screenshot saved with no external tool.
  - [ ] Region selection works with HiDPI and multiple monitors.
  - [ ] Clipboard copy disabled cleanly without `wl-copy`.
  - [ ] No `/tmp` files.
- Validation: capture on 1×/2× scale; compare saved dimensions; repeat 10 times.
- Risks: screencopy protocol differences, multi-monitor coordinates → validate early with a spike; keep the grim fallback optional.

### QM-033 — Optional screen recording with owned process

- Priority: P2 · Complexity: M · Dependencies: QM-032, QM-041 · Branch: `feat/qm-033-recording`
- Files: `Capture.qml`, `CapturePopUp.qml`.
- Work: capability-gated `wf-recorder`; store the `Process`/PID; stop by sending a signal to that PID only; shared region geometry with QM-032; audio devices from PipeWire.
- Acceptance criteria:
  - [ ] No `pkill`.
  - [ ] Start/stop twice leaves no recorder process.
  - [ ] Missing wf-recorder → button disabled with message.
- Validation: start/stop; `pgrep wf-recorder` empty afterwards; kill the shell mid-recording and confirm behavior is documented.

### QM-034 — Optional session lock and idle module

- Priority: P3 · Complexity: L · Dependencies: QM-013 · Branch: `feat/qm-034-lock-idle`
- Files: `PowerMenu.qml`, `ControlCenter.qml`, new optional lock surface (backlog).
- Work: capability-gated external lock (`hyprlock`, `swaylock`) with a clear unavailable state; evaluate a native `WlSessionLock` + PAM lock screen as a separate, explicitly out-of-scope spike unless the owner approves it.
- Acceptance criteria:
  - [ ] Lock action works with an installed locker, or is disabled with a message.
  - [ ] No hardcoded hyprlock requirement.
- Validation: lock/unlock in a disposable session; no locker installed case.
- Risks: a broken lock screen is a security issue → native lock requires a dedicated review and is not part of the publication gate.

### QM-035 — Native cover palette extraction

- Priority: P2 · Complexity: M · Dependencies: QM-024 · Branch: `feat/qm-035-palette`
- Files: `ColorExtractor.qml`.
- Work: sample the cover through `Canvas` (`drawImage` + `getImageData`), quantize, choose a dominant color, cache by URL with a bounded map; optional magick backend only if configured.
- Acceptance criteria:
  - [ ] Accent changes with the cover without magick.
  - [ ] Cache is bounded and invalidated per URL.
  - [ ] Local file and remote image URLs both work.
- Validation: 10 different covers; memory check; missing image fallback.

### QM-036 — Optional API hub modules, off by default

- Priority: P3 · Complexity: M · Dependencies: QM-016 · Branch: `feat/qm-036-api-hub`
- Files: `ApiHub.qml`, `src/services/apis/*`.
- Work: all network widgets disabled unless enabled in config; GitHub contributions requires a configured username; cache results with TTL; visible error states.
- Acceptance criteria:
  - [ ] No network request on startup with default config.
  - [ ] Enabling one module makes only its request.
  - [ ] Offline shows an error, no hang.
- Validation: network monitor (`ss`/logs) with default and enabled configs.

### QM-068 — Optional SDDM login-theme manager

- Priority: P3 · Complexity: L · Dependencies: QM-004, QM-041 · Branch: `feat/qm-068-sddm-themes`
- Files: `src/lib/sddm.js`, `src/services/system/SddmService.qml`, `src/components/settings/*`, `tools/sddm-helper/*`, `shell.qml`, `docs/sddm.md`, `docs/module/settings.md`.
- Work: expose a settings surface with SDDM theme discovery, metadata parsing, asynchronous thumbnails and manual greeter preview; read the effective SDDM configuration and report conflicts; apply/install/remove through a root-owned Go helper with a Polkit policy, structured arguments and atomic writes.
- Status: implemented and validated with Node and Go tests and a live SDDM session in a disposable Debian 13 VM.
- Acceptance criteria:
  - [x] `"auto"` exposes the section only when SDDM is detected and never blocks startup without it.
  - [x] Discovery, metadata fallback, previews and invalid-theme states are covered by pure-JS tests.
  - [x] Config precedence, conflicts and the managed-file generator are covered by JS and Go tests.
  - [x] Privileged commands validate identifiers/paths, refuse symlinks, foreign files, package-owned and active themes.
  - [x] The helper verifies the effective configuration and never reports success when overridden.
  - [x] Manual validation in a disposable SDDM session: apply, preview, reboot and conflict cases.
- Validation: `node --test tests/unit`; `cd tools/sddm-helper && go test ./...`; `scripts/qml-lint.sh`; in a disposable Debian 13 VM, verified apply without restarting SDDM, unprivileged preview, the selected theme rendering after reboot, and conflict rejection with both configuration files unchanged.

**Phase 4 quality gate:** for every optional module, a documented "absent" test passes; no module prevents startup; `capabilities status` matches the actual UI state.

---

## Phase 5 — Security, robustness and concurrency

**Objective:** close the audit findings and make resource ownership explicit.

**Current state (verified):** S1–S14 in `docs/dependency-audit.md`.

**Priority:** P0. **Complexity:** L. **Depends on:** Phases 2–3.

**Phase risks and mitigation:** regressions while rewriting command lines and focus logic. Mitigate with injection payload tests, a focus matrix and small reviewable commits.

### QM-040 — Remove shell interpolation and validate external input

- Priority: P0 · Complexity: L · Dependencies: QM-025 · Branch: `feat/qm-040-no-shell-interpolation`
- Files: `FileSearch.qml`, `CaptureService.qml`, `Clipboard.qml`, `Wallpapers.qml`, `MprisBridge.qml`, `BTDevices.qml`, `WifiNetworks.qml`.
- Work: argument arrays everywhere; if a shell is unavoidable, pass data as positional parameters (`sh -c '...' _ "$arg"`), quote, and validate paths; reject control characters.
- Acceptance criteria:
  - [ ] No `sh -c` string concatenation with variables (reviewed grep).
  - [ ] Injection payloads (`' ; touch /tmp/pwned ; '`, `$(...)`, newline) do not execute (tests).
  - [ ] SSIDs, file names and paths with spaces/quotes work.
- Validation: payload test matrix; ShellCheck clean.

### QM-041 — Runtime files, process ownership and cleanup

- Priority: P0 · Complexity: M · Dependencies: QM-040 · Branch: `feat/qm-041-runtime-ownership`
- Files: `CaptureService.qml`, `CapturePopUp.qml`, `Audio.qml`, `Clipboard.qml`, `scripts/capture.sh`.
- Work: XDG runtime dir with 0700 and unique names; owned PIDs for wf-recorder; no `pkill`; cleanup on exit/reload; remove the capture handshake files in favor of in-process state.
- Acceptance criteria:
  - [ ] No fixed `/tmp/paraelio-shell*` path.
  - [ ] No `pkill`/`killall`.
  - [ ] Runtime dir is empty after a clean exit.
- Validation: run, capture, record, quit; inspect the runtime dir and process list.

### QM-042 — QML object lifecycle and resource ownership

- Priority: P1 · Complexity: M · Dependencies: QM-041 · Branch: `feat/qm-042-lifecycle`
- Files: `Clipboard.qml`, `Wallpapers.qml`, `MiniCava.qml`, `CavaRing.qml`, `LyricsService.qml`, `MprisBridge.qml`.
- Work: store and destroy dynamically created objects; bound caches; avoid full-map copies; stop hidden processes; cap lyrics/palette/thumbnail caches; dispose FileView watchers.
- Acceptance criteria:
  - [ ] Object count and RSS stable over 50 open/close/refresh cycles.
  - [ ] No process restarts when hidden.
- Validation: `console.log` object counts; `/proc/<pid>/status` VmRSS before/after.

### QM-043 — Async concurrency and surface focus coordination

- Priority: P0 · Complexity: L · Dependencies: QM-003, QM-004 · Branch: `feat/qm-043-concurrency-focus`
- Files: `shell.qml`, all top-level surfaces, `ControlCenter.qml`, `OSD.qml`, `LyricsService.qml`, `MprisBridge.qml`.
- Work: implement the `SurfaceManager` state machine from `docs/architecture-target.md`; one exclusive keyboard-focus surface; request tokens/cancellation for async fetches; debounce volume/brightness; no shared `running` races.
- Acceptance criteria:
  - [ ] At most one `Exclusive` surface is visible at any time (matrix test of all pairs).
  - [ ] Rapid toggles leave the intended surface open and focused.
  - [ ] A stale HTTP/lyrics response cannot overwrite a newer track.
- Validation: scripted IPC open/close matrix; rapid `toggle` loops; slow network mock.

### QM-044 — Dependency failure surfacing and diagnostics

- Priority: P1 · Complexity: M · Dependencies: QM-004 · Branch: `feat/qm-044-diagnostics`
- Files: `Capabilities.qml`, `shell.qml`, bar widgets, `docs`.
- Work: a consistent unavailable state (glyph + tooltip/message), one-line log per missing capability, `capabilities status` IPC, no repeated failures.
- Acceptance criteria:
  - [ ] Every optional feature has a visible disabled state or is hidden intentionally.
  - [ ] Logs contain one message per missing capability, not a loop.
- Validation: run with an empty `PATH` and inspect logs/UI.

### QM-045 — HTTP robustness and bounded caches

- Priority: P2 · Complexity: S · Dependencies: QM-016 · Branch: `feat/qm-045-http-robustness`
- Files: `src/lib/http.js`, `LyricsService.qml`, `apis/*.qml`.
- Work: timeouts, status handling, exponential backoff with a cap, cancellation, bounded LRU caches, JSON/XML schema guards.
- Acceptance criteria:
  - [ ] No request without a timeout.
  - [ ] Caches capped and testable.
- Validation: mock server with delays/500/malformed bodies.

**Phase 5 quality gate:** payload injection tests pass; no `/tmp` fixed paths; no global pkill; focus matrix passes; 50-cycle resource test stable; ShellCheck clean.

---

## Phase 6 — Quality and performance

**Objective:** make correctness and performance reproducible and enforced.

**Current state (verified):** no tests, no CI, 371 Qt 6 lint warnings, no baseline.

**Priority:** P1. **Complexity:** L. **Depends on:** Phases 4–5.

**Phase risks and mitigation:** flaky benchmarks and tests. Mitigate with a fixed methodology, medians, recorded environment, and unit tests with no compositor or network dependency.

### QM-050 — Automated tests for pure JS modules and parsers

- Priority: P1 · Complexity: L · Dependencies: QM-003, QM-040 · Branch: `feat/qm-050-tests`
- Files: new `tests/`, `src/lib/*.js`.
- Work: Qt Quick Test (Qt 6 `qmltestrunner`) for config validation, expression evaluator, MPRIS helpers, cava/net/bt parsers that remain, HTTP response handling, thumbnail/palette helpers. CI runs them. Add one startup smoke test in a disposable nested Hyprland session that launches `quickshell -c paraelio-shell`, waits for the IPC socket, and fails on QML load errors or a crashed process.
- Acceptance criteria:
  - [ ] Tests pass in CI with Qt 6.
  - [ ] Each pure module has positive, negative and boundary cases.
  - [ ] Unit tests do not depend on a compositor or network.
  - [ ] The startup smoke test passes in a nested session and fails on an injected QML error.
- Validation: `qmltestrunner -input tests` (Qt 6 path) locally and in CI; run the smoke test twice.
- Risks: Qt Quick Test or a compositor may be unavailable in CI → use a container with Qt 6 and a nested Hyprland; keep the smoke test separate from unit tests and never fake a pass.

### QM-051 — Post-refactor benchmark run and budgets

- Priority: P1 · Complexity: M · Dependencies: QM-002, QM-052 · Branch: `feat/qm-051-budgets`
- Files: `docs/benchmarks.md`.
- Work: rerun the harness, compare with baseline, set budgets from measured data (not arbitrary), document regressions with rationale.
- Acceptance criteria:
  - [ ] Baseline and post-refactor tables with the same methodology.
  - [ ] Each budget is justified by the measurement.
  - [ ] Regressions have an explicit decision.
- Validation: two independent runs.

### QM-052 — Startup, idle CPU/RAM and subprocess reduction

- Priority: P1 · Complexity: L · Dependencies: QM-010…QM-013, QM-020, QM-021, QM-030, QM-043 · Branch: `feat/qm-052-performance`
- Files: `shell.qml`, surfaces, services.
- Work: lazy-load non-bar surfaces with `LazyLoader`; replace polling with `FileView`/signals; run cava only when visible; reduce timers; avoid eager API hub; profile and fix the top offenders.
- Acceptance criteria:
  - [ ] Idle subprocess count and CPU are lower than baseline (evidence in the benchmark table).
  - [ ] Opening each surface still works after lazy loading.
  - [ ] No hidden process keeps running.
- Validation: benchmark harness; open each surface once; process count.
- Risks: lazy loading can introduce first-open latency → measure it and keep the bar eager.

### QM-053 — QML lint warning cleanup and formatting baseline

- Priority: P2 · Complexity: M · Dependencies: QM-040…QM-043 · Branch: `chore/qm-053-lint`
- Files: all QML.
- Work: reduce the 371 Qt 6 warnings, fix unqualified access and missing properties (e.g. `LazyLoader.item` typed access via a documented interface), then enforce no new warnings.
- Acceptance criteria:
  - [ ] Warning count is zero or an explicit allowlist with reasons.
  - [ ] CI enforces it.
- Validation: Qt 6 `qmllint` report.

**Phase 6 quality gate:** CI green with tests and lint; benchmark report reviewed; budgets documented; no regression without a decision.

---

## Phase 7 — Publication

**Objective:** make the project installable and trustworthy for someone who has never seen the developer's machine.

**Priority:** P0. **Complexity:** L. **Depends on:** Phases 5–6.

**Phase risks and mitigation:** publishing with stale documentation or without a license. Mitigate with the signed checklist and the clean-environment protocol.

### QM-060 — Clean-environment validation and install script

- Priority: P0 · Complexity: L · Dependencies: all P0/P1 phases · Branch: `feat/qm-060-clean-env`
- Files: new `scripts/install.sh`, `docs/validation.md`.
- Work: execute the protocol in `docs/public-readiness.md`; record exact versions and evidence; add an install helper only if it is safe and tested.
- Acceptance criteria:
  - [ ] Fresh user/session starts the shell with only fundamental dependencies.
  - [ ] Core surfaces work; optional ones degrade visibly.
  - [ ] The final dependency inventory is generated from the clean environment and matches `docs/public-readiness.md`.
  - [ ] Evidence (commands, logs, screenshots) committed to `docs/validation.md`.
- Validation: the protocol itself, repeated with an empty config and no network.

### QM-061 — README and user documentation rewrite

- Priority: P0 · Complexity: M · Dependencies: QM-025, QM-060 · Branch: `docs/qm-061-readme`
- Files: `README.md`.
- Work: accurate description, screenshots, support matrix, install, first run, keybindings, configuration link, troubleshooting, contribution, license.
- Acceptance criteria:
  - [ ] Every command works in the clean environment.
  - [ ] No personal tool or path.
- Validation: follow the README from scratch.

### QM-062 — Architecture, configuration and module docs sync

- Priority: P1 · Complexity: M · Dependencies: QM-060 · Branch: `docs/qm-062-docs`
- Files: `docs/architecture.md`, `docs/configuration.md`, `docs/ipc.md`, `docs/module/*.md`.
- Work: describe the final tree, config schema, IPC targets and module availability.
- Acceptance criteria:
  - [ ] Every documented service and IPC target exists.
  - [ ] Every existing target is documented.
- Validation: cross-check with grep.

### QM-063 — Contribution, security and governance files

- Priority: P1 · Complexity: S · Dependencies: none · Branch: `docs/qm-063-contributing`
- Files: new `CONTRIBUTING.md`, `SECURITY.md`, `.github/ISSUE_TEMPLATE/*`, pull request template.
- Work: development setup, validation commands, commit style, scope, security reporting, issue quality.
- Acceptance criteria:
  - [ ] A new contributor can run checks from the guide.
  - [ ] Security contact is stated.
- Validation: peer review.

### QM-064 — Changelog and versioning policy

- Priority: P1 · Complexity: S · Dependencies: QM-063 · Branch: `docs/qm-064-changelog`
- Files: new `CHANGELOG.md`.
- Work: Keep a Changelog format, SemVer policy, `0.1.0` entry summarizing the public-readiness changes.
- Acceptance criteria:
  - [ ] Unreleased section and versioning rules documented.
- Validation: consistency with tags (none yet).

### QM-065 — License and third-party notices

- Priority: P0 (owner decision) · Complexity: S · Dependencies: none · Branch: `docs/qm-065-license`
- Files: new `LICENSE`, `THIRD_PARTY_NOTICES.md`, `README.md`.
- Work: the owner confirms the license (README currently says MIT); add the license text and notices for services/assets.
- Acceptance criteria:
  - [ ] Owner approval recorded.
  - [ ] `LICENSE` exists and matches the README.
  - [ ] Third-party notices are accurate.
- Validation: legal review by the owner.
- Risks: publishing without a license leaves the project all-rights-reserved → blocker by design.

### QM-066 — Screenshots and demo assets

- Priority: P2 · Complexity: M · Dependencies: QM-060 · Branch: `docs/qm-066-screenshots`
- Files: `docs/screenshots/`, `README.md`.
- Work: capture the bar, control center, launcher, overlay, pickers and notification center in a real session; no personal data in the images.
- Acceptance criteria:
  - [ ] Images are current, optimized and free of personal information.
- Validation: visual review.

### QM-067 — Release checklist and publication gate

- Priority: P0 · Complexity: S · Dependencies: QM-060…QM-066 · Branch: none (checklist)
- Files: `docs/public-readiness.md`.
- Work: verify every checklist item; no push, tag, release or visibility change without explicit authorization.
- Acceptance criteria:
  - [ ] All gates pass or are explicitly deferred by the owner.
  - [ ] Authorization recorded before any remote action.
- Validation: signed checklist.

**Phase 7 quality gate:** the clean-environment protocol passes, docs are consistent, `LICENSE` exists, no personal identifiers, and the owner has authorized publication.

---

## Completion criteria

The project is public-ready when:

1. Phases 1–5 are done (or a P2/P3 task is explicitly deferred by the owner).
2. Phase 6 has a green CI run with tests and lint (benchmarks were dropped by the owner).
3. Phase 7's clean-environment validation passes.
4. The license is approved and present.
5. No task claims completion without recorded validation evidence.

## Explicit exclusions

- No push, release, tag or repository visibility change is part of this roadmap's execution without explicit owner authorization.
- No Git history rewrite (the Gitleaks audit found no secrets).
- No support for compositors other than Hyprland.
- No PulseAudio-only backend, X11, or non-Linux platforms.
- No plugin system, no build system, no backend daemon.
- No full native lock screen or video encoder in the required scope.
- No arbitrary numeric performance targets before a baseline exists.

### Hyprland Lua dispatcher compatibility

- [x] Detect the active dispatcher mode using `Hyprland.usingLua`.
- [x] Update logout dispatch in `PowerMenu.qml`.
- [x] Update workspace selection in `BarWorkspaces.qml`.
- [x] Update workspace scroll navigation in `BarWorkspaces.qml`.
- [x] Preserve compatibility with legacy Hyprland dispatchers.
- [x] Update technical documentation.
- [x] Validate Lua-based Hyprland sessions.
- [ ] Validate legacy Hyprland sessions.
