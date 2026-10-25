#!/usr/bin/env bash
set -euo pipefail

{ git ls-files -z; git ls-files --others --exclude-standard -z; } \
  | while IFS= read -r -d '' f; do
    git add -- "$f"

    # nada staged pra esse arquivo? pula (já estava commitado, sem diff)
    if git diff --cached --quiet; then
        continue
    fi

    echo "commitando: $f"
    oco --yes < /dev/null        # ← /dev/null é o que mantém o loop vivo
done
