#!/usr/bin/env bash
# Opt-in migration of personal configuration into Paraelio Shell's XDG config.
# It never copies personal files into the repository and never runs automatically.
set -euo pipefail

dry_run=0
assume_yes=0
force=0

usage() {
    cat <<'EOF'
usage: scripts/migrate-config.sh [--dry-run] [--yes] [--force]

Reads known legacy locations (waypaper wallpaper, pywal palette, cava configs)
and writes a minimal Paraelio Shell config.json. --dry-run prints it without writing.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) dry_run=1; shift ;;
        --yes) assume_yes=1; shift ;;
        --force) force=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
config_dir="$config_home/paraelio-shell"
config_file="$config_dir/config.json"

json_escape() {
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

palette="${HOME}/.cache/wal/colors.json"
wallpaper_dir=""
cava_overlay="${XDG_CONFIG_HOME:-$HOME/.config}/cava/quickshell.ini"
cava_bar="${XDG_CONFIG_HOME:-$HOME/.config}/cava/paraelio-shell-bar.ini"
cava_bar_legacy="${XDG_CONFIG_HOME:-$HOME/.config}/cava/quickmuse-bar.ini"

if [[ -f "$HOME/.config/waypaper/config.ini" ]]; then
    current_wallpaper=$(grep '^wallpaper =' "$HOME/.config/waypaper/config.ini" 2>/dev/null | head -1 | cut -d'=' -f2- | xargs || true)
    current_wallpaper="${current_wallpaper/#\~/$HOME}"
    if [[ -n "$current_wallpaper" ]]; then
        wallpaper_dir=$(dirname -- "$current_wallpaper")
    fi
fi

[[ -f "$palette" ]] || palette=""

json=$(cat <<EOF
{
  "version": 1,
  "theme": {
    "externalPalettePath": "$(json_escape "$palette")"
  },
  "wallpaper": {
    "directory": "$(json_escape "$wallpaper_dir")"
  }
}
EOF
)

echo "Paraelio Shell config migration"
echo "  palette:   ${palette:-not found}"
echo "  wallpapers: ${wallpaper_dir:-not found}"
echo "  cava overlay: $cava_overlay $([[ -f "$cava_overlay" ]] && echo '(found)' || echo '(not found)')"
echo "  cava bar:     $cava_bar $([[ -f "$cava_bar" ]] && echo '(found)' || echo '(not found)')"
echo "  cava bar legacy: $cava_bar_legacy $([[ -f "$cava_bar_legacy" ]] && echo '(found)' || echo '(not found)')"
echo
echo "$json"

if [[ "$dry_run" == "1" ]]; then
    exit 0
fi

if [[ -e "$config_file" && "$force" != "1" ]]; then
    echo "error: $config_file already exists (use --force to overwrite)" >&2
    exit 1
fi

if [[ "$assume_yes" != "1" ]]; then
    read -r -p "Write $config_file? [y/N] " answer
    [[ "$answer" == "y" || "$answer" == "Y" ]] || { echo "aborted"; exit 0; }
fi

mkdir -p -- "$config_dir"
printf '%s\n' "$json" > "$config_file"
echo "wrote $config_file"
