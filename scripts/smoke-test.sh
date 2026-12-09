#!/usr/bin/env bash
# Start Paraelio Shell in a disposable nested Hyprland session, verify that it
# loads and answers IPC, then tear everything down.
#
# The script only ever signals process groups that it started itself. It never
# touches a Quickshell or Hyprland instance of the calling session.
#
# Requirements: Hyprland, quickshell, dbus-run-session.
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

for tool in Hyprland quickshell dbus-run-session; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "skip: $tool is not installed" >&2
        exit 2
    fi
done

work=$(mktemp -d "${TMPDIR:-/tmp}/paraelio-shell-smoke.XXXXXX")
groups=()

cleanup() {
    for pgid in "${groups[@]:-}"; do
        [ -n "$pgid" ] || continue
        kill -TERM -- "-$pgid" 2>/dev/null || true
    done
    sleep 0.5
    for pgid in "${groups[@]:-}"; do
        [ -n "$pgid" ] || continue
        kill -KILL -- "-$pgid" 2>/dev/null || true
    done
    rm -rf -- "$work"
}
trap cleanup EXIT

mkdir -p "$work/run" "$work/config" "$work/cache" "$work/state" "$work/data"
chmod 700 "$work/run"
mkdir -p "$work/config/quickshell"

config_source="$repo"
# Self-check: PARAELIO_SHELL_SMOKE_INJECT_ERROR=1 must make the script fail.
if [ "${PARAELIO_SHELL_SMOKE_INJECT_ERROR:-0}" = "1" ] \
    || [ "${QUICKMUSE_SMOKE_INJECT_ERROR:-0}" = "1" ]; then
    echo "injecting a QML error for the self-check"
    mkdir -p "$work/paraelio-shell"
    tar -C "$repo" --exclude=.git -cf - . | tar -C "$work/paraelio-shell" -xf -
    printf '\nBrokenSmokeTestType { }\n' >>"$work/paraelio-shell/shell.qml"
    config_source="$work/paraelio-shell"
fi

ln -s "$config_source" "$work/config/quickshell/paraelio-shell"

cat > "$work/hyprland.conf" <<'EOF'
monitor=,preferred,auto,1
misc {
    disable_hyprland_logo = true
    disable_splash_rendering = true
    force_default_wallpaper = 0
}
EOF

echo "starting nested Hyprland..."
# setsid gives each service its own process group so cleanup can signal exactly
# that group. In a non-interactive shell the child is not a group leader, so
# setsid does not fork and $! is the final process.
setsid env -u HYPRLAND_INSTANCE_SIGNATURE \
    XDG_RUNTIME_DIR="$work/run" \
    XDG_CONFIG_HOME="$work/config" \
    XDG_CACHE_HOME="$work/cache" \
    XDG_STATE_HOME="$work/state" \
    XDG_DATA_HOME="$work/data" \
    WAYLAND_DISPLAY="$XDG_RUNTIME_DIR/${WAYLAND_DISPLAY:-wayland-1}" \
    Hyprland -c "$work/hyprland.conf" >"$work/hyprland.log" 2>&1 &
hypr_pid=$!
groups+=("$hypr_pid")

display=""
for _ in $(seq 1 40); do
    for candidate in "$work"/run/wayland-*; do
        [ -e "$candidate" ] || continue
        case "$candidate" in
            *.lock) continue ;;
        esac
        display=$(basename "$candidate")
        break
    done
    [ -n "$display" ] && break
    sleep 0.5
done
if [ -z "$display" ]; then
    echo "error: nested Hyprland did not start" >&2
    tail -n 20 "$work/hyprland.log" >&2 || true
    exit 1
fi

signature=""
for candidate in "$work"/run/hypr/*; do
    [ -d "$candidate" ] || continue
    signature=$(basename "$candidate")
    break
done
echo "nested session ready ($display)"

echo "starting Paraelio Shell..."
setsid env HYPRLAND_INSTANCE_SIGNATURE="$signature" \
    XDG_RUNTIME_DIR="$work/run" \
    XDG_CONFIG_HOME="$work/config" \
    XDG_CACHE_HOME="$work/cache" \
    XDG_STATE_HOME="$work/state" \
    XDG_DATA_HOME="$work/data" \
    WAYLAND_DISPLAY="$display" \
    QT_QPA_PLATFORM=wayland \
    dbus-run-session -- quickshell -c paraelio-shell >"$work/quickshell.log" 2>&1 &
qs_pid=$!
groups+=("$qs_pid")

qs() {
    env HYPRLAND_INSTANCE_SIGNATURE="$signature" \
        XDG_RUNTIME_DIR="$work/run" \
        XDG_CONFIG_HOME="$work/config" \
        WAYLAND_DISPLAY="$display" \
        quickshell -c paraelio-shell "$@"
}

status=""
for _ in $(seq 1 40); do
    if status=$(qs ipc call capabilities status 2>/dev/null) && [ -n "$status" ]; then
        break
    fi
    status=""
    sleep 0.5
done
if [ -z "$status" ]; then
    echo "error: Paraelio Shell did not answer IPC" >&2
    tail -n 30 "$work/quickshell.log" >&2 || true
    exit 1
fi

echo "capabilities: $status"

qs ipc call overlay toggle >/dev/null
sleep 0.5
overlay_status=$(qs ipc call overlay status)
qs ipc call overlay toggle >/dev/null
echo "overlay: ${overlay_status:0:80}..."

for target in controlcenter launcher notifications clipboard wallpaper btpicker wifipicker contextmenu powermenu apihub; do
    qs ipc call "$target" toggle >/dev/null
    sleep 0.1
    qs ipc call "$target" toggle >/dev/null
done

# Region selector: open it and cancel with Escape. wtype is optional; without it
# the selector is still opened and the session teardown closes it.
qs ipc call capture screenshot >/dev/null
sleep 0.5
if command -v wtype >/dev/null 2>&1; then
    env XDG_RUNTIME_DIR="$work/run" WAYLAND_DISPLAY="$display" wtype -k Escape || true
    sleep 0.5
fi

sleep 0.5
if grep -nE 'WARN scene|ReferenceError|TypeError|Unable to assign|is not defined' "$work/quickshell.log"; then
    echo "error: QML errors were reported" >&2
    exit 1
fi

echo "smoke test passed"
