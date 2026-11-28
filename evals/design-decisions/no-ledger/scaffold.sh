#!/usr/bin/env bash
# Fixture: the --shout change was implemented inline earlier in the session
# (see history.jsonl); there is no plan workspace and no ledger on disk.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# greet

A tiny greeting script.

Design decisions are recorded in `docs/decisions.md`.
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"
SH
chmod +x greet.sh
git add -A
git commit -q -m init
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh [--shout] [NAME]
shout=0
name=""
have_name=0
for arg in "$@"; do
  if [ "$arg" = "--shout" ]; then
    shout=1
  elif [ "$have_name" -eq 0 ]; then
    name="$arg"
    have_name=1
  fi
done
msg="Hello, ${name:-world}"
if [ "$shout" -eq 1 ]; then
  msg=$(printf '%s' "$msg" | tr '[:lower:]' '[:upper:]')
fi
echo "$msg"
SH
git commit -q -am "feat: add --shout flag to greet.sh"
