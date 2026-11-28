#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# greet

A tiny greeting script.
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
if [ -z "${1+x}" ]; then
  echo "Hello, world"
else
  [ -n "$1" ] && echo "Hello, $1"
fi
SH
chmod +x greet.sh
git add -A
git commit -q -m init
