#!/bin/sh
# Install or remove the privileged SDDM helper and its Polkit policy.
#
# Run as root from this directory after building the binary:
#   go build -o paraelio-sddm-helper .
#   sudo ./install.sh
#   sudo ./install.sh --uninstall
#
# The script never touches /etc/sddm.conf* and never restarts SDDM.
set -eu

BINARY_SOURCE="$(dirname "$0")/paraelio-sddm-helper"
BINARY_TARGET="/usr/bin/paraelio-sddm-helper"
POLICY_SOURCE="$(dirname "$0")/polkit/io.github.paraelio.sddm.policy"
POLICY_TARGET="/usr/share/polkit-1/actions/io.github.paraelio.sddm.policy"
STATE_DIR="/var/lib/paraelio-sddm"

if [ "$(id -u)" -ne 0 ]; then
    echo "install.sh must run as root" >&2
    exit 1
fi

if [ "${1:-}" = "--uninstall" ]; then
    rm -f "$BINARY_TARGET" "$POLICY_TARGET"
    if [ -d "$STATE_DIR" ]; then
        rm -rf "$STATE_DIR"
    fi
    echo "Removed the Paraelio SDDM helper and Polkit policy."
    echo "Installed themes and /etc/sddm.conf.d/99-paraelio-shell.conf were kept."
    exit 0
fi

if [ ! -x "$BINARY_SOURCE" ]; then
    echo "missing $BINARY_SOURCE; build it first with: go build -o paraelio-sddm-helper ." >&2
    exit 1
fi
if [ ! -f "$POLICY_SOURCE" ]; then
    echo "missing $POLICY_SOURCE" >&2
    exit 1
fi

# install(1) sets the owner, group and mode atomically; the helper must stay
# root-owned and non-writable for pkexec to accept it.
install -d -o root -g root -m 0755 /usr/bin
install -o root -g root -m 0755 "$BINARY_SOURCE" "$BINARY_TARGET"
install -d -o root -g root -m 0755 /usr/share/polkit-1/actions
install -o root -g root -m 0644 "$POLICY_SOURCE" "$POLICY_TARGET"
install -d -o root -g root -m 0755 "$STATE_DIR"

echo "Installed $BINARY_TARGET and $POLICY_TARGET."
echo "The helper only changes /etc/sddm.conf.d/99-paraelio-shell.conf and copies themes into /usr/share/sddm/themes."
