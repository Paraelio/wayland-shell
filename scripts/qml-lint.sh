#!/usr/bin/env bash
# Run qmllint with the Qt 6 toolchain.
#
# CI does not install Quickshell, so missing-import diagnostics are reported but
# are not fatal. Syntax errors and other diagnostics are fatal. Set QML_LINT to
# override the binary, or QML_LINT_STRICT=1 to fail on every diagnostic.
set -euo pipefail

if [[ -n "${QML_LINT:-}" ]]; then
    lint="$QML_LINT"
elif [[ -x /usr/lib/qt6/bin/qmllint ]]; then
    lint=/usr/lib/qt6/bin/qmllint
elif command -v qmllint >/dev/null 2>&1 && qmllint --version 2>&1 | grep -q '^qmllint 6'; then
    lint=qmllint
else
    echo "error: Qt 6 qmllint not found (set QML_LINT)" >&2
    exit 2
fi

mapfile -d '' files < <(git ls-files -z '*.qml')
if [[ ${#files[@]} -eq 0 ]]; then
    echo "No tracked QML files."
    exit 0
fi

output_file=$(mktemp)
trap 'rm -f "$output_file"' EXIT

set +e
"$lint" "${files[@]}" >"$output_file" 2>&1
code=$?
set -e

warnings=$(grep -c '^Warning:' "$output_file" || true)
errors=$(grep -c '^Error:' "$output_file" || true)
echo "qmllint: exit=$code warnings=$warnings errors=$errors"

# Missing Quickshell/Qt modules are expected outside a Quickshell install.
ignored=$(grep '^Error:' "$output_file" | grep -Ec 'Failed to import|is not installed|Unknown module|module .* not found' || true)
real_errors=$((errors - ignored))

if [[ "$real_errors" -gt 0 || "$code" -ne 0 && "$ignored" -eq 0 ]]; then
    cat "$output_file" >&2
    echo "error: qmllint reported $real_errors non-import error(s)" >&2
    exit 1
fi

if [[ "${QML_LINT_STRICT:-0}" == "1" && "$warnings" -gt 0 ]]; then
    cat "$output_file" >&2
    echo "error: QML_LINT_STRICT=1 and $warnings warning(s) exist" >&2
    exit 1
fi

echo "qmllint: no fatal errors (import-only diagnostics ignored: $ignored)"
