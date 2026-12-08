#!/usr/bin/env bash
# Advisory formatting report. The repository is not formatted cleanly yet, so CI
# runs this with continue-on-error until QM-053 establishes the baseline.
set -euo pipefail

if [[ -x /usr/lib/qt6/bin/qmlformat ]]; then
    fmt=/usr/lib/qt6/bin/qmlformat
elif command -v qmlformat >/dev/null 2>&1; then
    fmt=qmlformat
else
    echo "error: qmlformat not found" >&2
    exit 2
fi

changed=0
while IFS= read -r file; do
    if ! diff -q <("$fmt" -n "$file") "$file" >/dev/null 2>&1; then
        echo "would reformat: $file"
        changed=$((changed + 1))
    fi
done < <(git ls-files '*.qml')

echo "qmlformat: $changed file(s) differ from the formatter"
exit 0
