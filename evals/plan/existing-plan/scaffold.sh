#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# Sample project

A small service. Run tests with `make test`.
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"
SH
chmod +x greet.sh
mkdir -p .cartonaut
printf '*\n' > .cartonaut/.gitignore
printf 'OLD PLAN\n' > .cartonaut/PLAN.md
git add -A
git commit -q -m initial
