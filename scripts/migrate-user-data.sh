#!/usr/bin/env bash
# Copy legacy QuickMuse user data into the Paraelio Shell XDG directories.
#
# The migration is automatic on startup (Config.qml runs it before loading
# config.json), idempotent and non-destructive:
#   - values already present in the destination are never overwritten;
#   - the legacy directory is never deleted or renamed;
#   - every copied entry is verified against the source;
#   - conflicts and operations are appended to the new state directory log.
#
# It only touches the QuickMuse data directories, never the repository and
# never user-defined values inside config.json (for example applyCommand).
set -euo pipefail

dry_run=0
quiet=0

usage() {
    cat <<'EOF'
usage: scripts/migrate-user-data.sh [--dry-run] [--quiet]

Copies legacy QuickMuse XDG data into the Paraelio Shell directories:
  ${XDG_CONFIG_HOME}/quickmuse -> ${XDG_CONFIG_HOME}/paraelio-shell
  ${XDG_STATE_HOME}/quickmuse  -> ${XDG_STATE_HOME}/paraelio-shell
  ${XDG_CACHE_HOME}/quickmuse  -> ${XDG_CACHE_HOME}/paraelio-shell
  ${XDG_DATA_HOME}/quickmuse   -> ${XDG_DATA_HOME}/paraelio-shell

Existing destination files are preserved and logged as conflicts. The legacy
directories are kept in place. --dry-run prints the plan without writing.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) dry_run=1; shift ;;
        --quiet) quiet=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

home="${HOME:-}"
if [[ -z "$home" ]]; then
    echo "error: HOME is not set" >&2
    exit 2
fi

config_home="${XDG_CONFIG_HOME:-$home/.config}"
state_home="${XDG_STATE_HOME:-$home/.local/state}"
cache_home="${XDG_CACHE_HOME:-$home/.cache}"
data_home="${XDG_DATA_HOME:-$home/.local/share}"

log_file="$state_home/paraelio-shell/migration.log"
log_ready=0
operations=0
conflicts=0

log() {
    local message="$1"
    if [[ "$quiet" != "1" ]]; then
        printf '%s\n' "$message"
    fi
    if [[ "$dry_run" == "0" && "$log_ready" -ge 0 ]]; then
        if [[ "$log_ready" == "0" ]]; then
            if mkdir -p -- "$(dirname -- "$log_file")" 2>/dev/null; then
                log_ready=1
            else
                log_ready=-1
            fi
        fi
        if [[ "$log_ready" == "1" ]]; then
            printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$message" >>"$log_file" || true
        fi
    fi
}

warn() {
    local message="$1"
    printf '%s\n' "$message" >&2
    if [[ "$dry_run" == "0" && "$log_ready" -ge 0 ]]; then
        if [[ "$log_ready" == "0" ]]; then
            if mkdir -p -- "$(dirname -- "$log_file")" 2>/dev/null; then
                log_ready=1
            else
                log_ready=-1
            fi
        fi
        if [[ "$log_ready" == "1" ]]; then
            printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$message" >>"$log_file" || true
        fi
    fi
}

conflict() {
    conflicts=$((conflicts + 1))
    warn "conflict: kept existing $1"
}

files_equal() {
    [[ -f "$1" && -f "$2" ]] && cmp -s -- "$1" "$2"
}

verify_entry() {
    local src="$1"
    local dst="$2"
    local label="$3"

    if [[ -L "$src" ]]; then
        if [[ ! -L "$dst" ]] || [[ "$(readlink -- "$src")" != "$(readlink -- "$dst")" ]]; then
            warn "error: verification failed for $label"
            return 1
        fi
        return 0
    fi

    if [[ -d "$src" ]]; then
        if [[ ! -d "$dst" ]]; then
            warn "error: verification failed for $label/"
            return 1
        fi
        local item name
        for item in "$src"/*; do
            name="${item##*/}"
            verify_entry "$item" "$dst/$name" "$label/$name" || return 1
        done
        return 0
    fi

    if [[ ! -f "$dst" ]] || ! cmp -s -- "$src" "$dst"; then
        warn "error: verification failed for $label"
        return 1
    fi
    return 0
}

copy_entry() {
    local src="$1"
    local dst="$2"
    local label="$3"

    if [[ "$dry_run" == "1" ]]; then
        log "would copy $label"
        operations=$((operations + 1))
        return 0
    fi

    mkdir -p -- "$(dirname -- "$dst")"
    cp -a -- "$src" "$dst"
    verify_entry "$src" "$dst" "$label"
    operations=$((operations + 1))
    log "copied $label"
}

merge_entry() {
    local src="$1"
    local dst="$2"
    local label="$3"
    local item name target

    if [[ -L "$src" || ! -d "$src" ]]; then
        if [[ -e "$dst" || -L "$dst" ]]; then
            if [[ -f "$src" && -f "$dst" ]] && files_equal "$src" "$dst"; then
                return 0
            fi
            if [[ -L "$src" && -L "$dst" ]] \
                && [[ "$(readlink -- "$src")" == "$(readlink -- "$dst")" ]]; then
                return 0
            fi
            conflict "$label"
            return 0
        fi
        copy_entry "$src" "$dst" "$label"
        return 0
    fi

    if [[ -e "$dst" && ! -d "$dst" ]]; then
        conflict "$label"
        return 0
    fi

    if [[ ! -e "$dst" ]]; then
        copy_entry "$src" "$dst" "${label%/}/"
        return 0
    fi

    for item in "$src"/*; do
        name="${item##*/}"
        target="$dst/$name"
        merge_entry "$item" "$target" "${label%/}/$name"
    done
}

migrate_pair() {
    local legacy="$1"
    local dest="$2"
    local label="$3"

    if [[ ! -e "$legacy" && ! -L "$legacy" ]]; then
        return 0
    fi

    if [[ ! -d "$legacy" ]]; then
        warn "warning: legacy $label is not a directory; skipped"
        return 0
    fi

    if [[ -d "$dest" ]] \
        && [[ "$(realpath -e -- "$legacy" 2>/dev/null || true)" == \
              "$(realpath -e -- "$dest" 2>/dev/null || true)" ]]; then
        return 0
    fi

    if [[ ! -e "$dest" && ! -L "$dest" ]]; then
        copy_entry "$legacy" "$dest" "$label/"
        return 0
    fi
    if [[ ! -d "$dest" ]]; then
        warn "warning: destination $label exists and is not a directory; skipped"
        return 0
    fi

    merge_entry "$legacy" "$dest" "$label"
}

shopt -s nullglob dotglob

migrate_pair "$config_home/quickmuse" "$config_home/paraelio-shell" "config"
migrate_pair "$state_home/quickmuse" "$state_home/paraelio-shell" "state"
migrate_pair "$cache_home/quickmuse" "$cache_home/paraelio-shell" "cache"
migrate_pair "$data_home/quickmuse" "$data_home/paraelio-shell" "data"

if [[ "$operations" -eq 0 && "$conflicts" -eq 0 ]]; then
    if [[ "$quiet" != "1" ]]; then
        printf 'nothing to migrate\n'
    fi
    exit 0
fi

if [[ "$quiet" != "1" ]]; then
    printf 'migration complete: %d copied, %d conflict(s)\n' "$operations" "$conflicts"
fi
