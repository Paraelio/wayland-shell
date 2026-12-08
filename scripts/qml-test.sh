#!/usr/bin/env bash
# Run the Qt Quick Test suite with the Qt 6 toolchain.
#
# The tests run offscreen so they do not need a compositor. Set QML_TEST_RUNNER
# to override the binary, or QT_QPA_PLATFORM to change the platform.
set -euo pipefail

if [[ -n "${QML_TEST_RUNNER:-}" ]]; then
    runner="$QML_TEST_RUNNER"
elif [[ -x /usr/lib/qt6/bin/qmltestrunner ]]; then
    runner=/usr/lib/qt6/bin/qmltestrunner
elif command -v qmltestrunner >/dev/null 2>&1; then
    runner=qmltestrunner
else
    echo "error: qmltestrunner not found (set QML_TEST_RUNNER)" >&2
    exit 2
fi

export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
exec "$runner" -input tests/qml
