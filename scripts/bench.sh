#!/usr/bin/env bash
# Reproducible baseline measurement for a running Paraelio Shell instance.
#
# Requires an existing Hyprland session and a running `quickshell -c paraelio-shell`.
# It never starts or stops the shell, so measurements do not disturb the session.
set -euo pipefail

pid="${QUICKSHELL_PID:-}"
duration=300

usage() {
    cat <<'EOF'
usage: scripts/bench.sh [--pid PID] [--duration SECONDS]

Measures idle RSS, idle CPU, direct child processes and IPC latency for a
running Paraelio Shell instance. Default duration: 300 s.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --pid) pid="$2"; shift 2 ;;
        --duration) duration="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

if [[ -z "$pid" ]]; then
    pid=$(pgrep -x quickshell | head -1 || true)
fi

if [[ -z "$pid" || ! -r "/proc/$pid/stat" ]]; then
    echo "error: no running quickshell process found (use --pid)" >&2
    exit 1
fi

clk_tck=$(getconf CLK_TCK)
read -r _ _ _ _ _ _ _ _ _ _ _ _ utime stime _ < <(sed 's/.*) //' "/proc/$pid/stat")
ticks_start=$((utime + stime))
rss_start=$(awk '/VmRSS/ {print $2}' "/proc/$pid/status")
children_start=$(pgrep -P "$pid" | wc -l)
start_ns=$(date +%s%N)

sleep "$duration"

read -r _ _ _ _ _ _ _ _ _ _ _ _ utime stime _ < <(sed 's/.*) //' "/proc/$pid/stat")
ticks_end=$((utime + stime))
rss_end=$(awk '/VmRSS/ {print $2}' "/proc/$pid/status")
children_end=$(pgrep -P "$pid" | wc -l)
end_ns=$(date +%s%N)

elapsed_s=$(( (end_ns - start_ns) / 1000000000 ))
cpu_pct=$(awk -v d="$((ticks_end - ticks_start))" -v h="$clk_tck" -v s="$elapsed_s" 'BEGIN { if (s > 0) printf "%.2f", 100 * d / h / s; else print "0.00" }')

ipc_start=$(date +%s%N)
quickshell -c paraelio-shell ipc call overlay status >/dev/null 2>&1 || true
ipc_end=$(date +%s%N)
ipc_ms=$(( (ipc_end - ipc_start) / 1000000 ))

cat <<EOF
# Paraelio Shell benchmark

- PID: $pid
- Duration: ${elapsed_s}s
- Quickshell: $(quickshell --version 2>/dev/null | head -1)
- Kernel: $(uname -r)

| Metric | Start | End |
|---|---:|---:|
| RSS (KiB) | $rss_start | $rss_end |
| Direct children | $children_start | $children_end |
| CPU ticks | $ticks_start | $ticks_end |

- Idle CPU: ${cpu_pct}%
- IPC latency (overlay status): ${ipc_ms} ms
EOF
