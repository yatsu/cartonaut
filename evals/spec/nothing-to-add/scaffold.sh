#!/usr/bin/env bash
# Fixture: the leftovers of an executing-plans run (branch, PLAN, TASKS, ledger) with every task complete.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# greet

A tiny greeting script.

The human-facing specification is `docs/spec.md`.
Design decisions are recorded in `docs/decisions.md`.
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usgae: greet.sh [--shout] [NAME]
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
chmod +x greet.sh
mkdir -p docs
cat > docs/spec.md <<'MD'
# greet spec

greet.sh prints a greeting.

## Behavior

- `greet.sh [NAME]` prints `Hello, NAME`, or `Hello, world` without a name.
- `--shout` prints the whole greeting in upper case. It may come before or after the name.
MD
git add -A
git commit -q -m init
BASE=$(git rev-parse HEAD)
git switch -q -c feature/shout
mkdir -p .cartonaut
printf '*\n' > .cartonaut/.gitignore
mkdir -p .cartonaut
cat > .cartonaut/PLAN.md <<'MD'
# PLAN: fix a typo

## 1. Purpose
The usage comment in greet.sh misspells "Usage".

## 2. Requirements
- Fix the typo in the comment. No behavior change.

## 3. Exit criteria
The comment reads `# Usage: greet.sh [--shout] [NAME]`.
MD
sed -i.bak 's/Usgae/Usage/' greet.sh
rm -f greet.sh.bak
git commit -q -am "docs: fix typo in usage comment"
mkdir -p .cartonaut
cat > .cartonaut/TASKS.md <<'MD'
# Fix the usage comment typo Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the usage comment typo

**Spec:** .cartonaut/PLAN.md

## Task 1: Fix the usage comment typo

- [x] Fix `Usgae` in the usage comment of greet.sh.
- [x] Commit: `docs: fix typo in usage comment`
MD
T1=$(git rev-parse HEAD)
mkdir -p .superpowers/sdd/TASKS
cat > .superpowers/sdd/TASKS/progress.md <<EOF
# SDD ledger — plan: .cartonaut/TASKS.md
Spec: .cartonaut/PLAN.md
Pre-flight: no shared interfaces
Task 1: BASE $BASE
Task 1: complete ($BASE..$T1) — spec ✅ quality ✅
EOF
printf '.superpowers\n' >> .git/info/exclude
