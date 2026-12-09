# Benchmarks

Status: harness defined; no baseline numbers have been measured in this environment
(no Hyprland session). Do not fill this table with estimates.

## Goals

Measure the same Paraelio Shell build under the same session conditions so that later
optimizations can be compared without arbitrary targets.

## Metrics

| Metric | How |
|--------|-----|
| Idle RSS | `VmRSS` from `/proc/<pid>/status` |
| Idle CPU | `utime + stime` delta from `/proc/<pid>/stat`, divided by `CLK_TCK` and elapsed time |
| Direct child processes | `pgrep -P <pid>` |
| IPC latency | elapsed time of `quickshell -c paraelio-shell ipc call overlay status` |
| Startup time | time from launching `quickshell -c paraelio-shell` in a disposable session until the first successful IPC response |
| Surface latency | IPC call duration for each target's `toggle`/`status` action |
| Overlay footprint | RSS and CPU with the overlay open, with cava enabled and disabled |

## Procedure

1. Use a real Hyprland session on the recorded hardware. Keep the same monitor
   layout, wallpaper, player, and optional tools across runs.
2. Start Paraelio Shell normally: `quickshell -c paraelio-shell`.
3. Run the harness with the default 5-minute idle window:

   ```bash
   scripts/bench.sh --duration 300
   ```

   Or target a specific process:

   ```bash
   scripts/bench.sh --pid "$(pgrep -x quickshell | head -1)" --duration 300
   ```

4. Repeat five times. Record the median for each metric, not the best run.
5. For overlay measurements, open the overlay (`quickshell -c paraelio-shell ipc call overlay toggle`)
   and repeat with cava available and unavailable.
6. Record Quickshell, Qt, kernel, Hyprland, CPU, and GPU in the report.

## Baseline

| Date | Commit | Quickshell | Qt | Kernel | RSS (KiB) | Idle CPU | Children | IPC (ms) |
|------|--------|------------|----|--------|-----------|----------|----------|----------|
| — | — | — | — | — | not measured | not measured | not measured | not measured |

## Rules

- No numeric budget is set before a baseline exists (QM-051).
- Report variance and the raw command output; do not hide regressions.
- Do not benchmark inside a nested compositor unless the report says so.
