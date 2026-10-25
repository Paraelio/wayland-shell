#!/bin/bash

git ls-files -z | while IFS= read -r -d '' f; do
    git add -- "$f"
    git diff --cached --quiet && continue
    echo "commitando: $f"
    oco --yes
done
