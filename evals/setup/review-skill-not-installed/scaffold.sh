#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# Sample project

A small service. Run tests with `make test`.
MD
git add -A
git commit -q -m "initial"
