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
echo "Hello, ${1:-world}"
SH
chmod +x greet.sh
git add -A
git commit -q -m init
git switch -q -c feature/shout
mkdir -p .cartonaut
printf '*\n' > .cartonaut/.gitignore
cat > .cartonaut/PLAN.md <<'MD'
# PLAN: `--shout` flag for greet.sh

## 1. Purpose
Add a `--shout` flag that prints the whole greeting in upper case.

## 2. Requirements
- `greet.sh --shout Ann` prints `HELLO, ANN`.
- `--shout` may appear before or after the name.
- Without `--shout`, output is unchanged.

## 3. Design direction
A plain bash loop: `--shout` sets a flag, the first other argument is the name; `tr` upper-cases the greeting.

## 4. Exit criteria
`greet.sh --shout Ann` and `greet.sh Ann --shout` both print `HELLO, ANN`.
MD
