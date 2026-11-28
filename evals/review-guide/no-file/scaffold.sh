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
The design-decision record is `docs/decisions.md`.
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"
SH
chmod +x greet.sh
git add -A
git commit -q -m init
BASE=$(git rev-parse HEAD)
git switch -q -c feature/shout
mkdir -p .cartonaut
printf '*\n' > .cartonaut/.gitignore
mkdir -p .cartonaut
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
mkdir -p docs
cat > docs/spec.md <<'MD'
# greet spec

greet.sh prints a greeting.

## Behavior

- `greet.sh [NAME]` prints `Hello, NAME`, or `Hello, world` without a name.
MD
cat > docs/decisions.md <<'MD'
# Design decisions

## `--shout` is accepted in any argument position
`greet.sh --shout Ann` and `greet.sh Ann --shout` behave the same. Scripts that build the command line append flags at the end, so requiring the flag first would break them.

## Extra positional arguments are ignored
Only the first non-flag argument is the name; the rest are dropped silently instead of failing, so existing callers that pass stray arguments keep working.
MD
git add -A
git commit -q -m "feat: add --shout flag to greet.sh"
mkdir -p .cartonaut
cat > .cartonaut/TASKS.md <<'MD'
# Add --shout to greet.sh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add --shout to greet.sh

**Spec:** .cartonaut/PLAN.md

## Task 1: Add --shout to greet.sh

- [x] Parse --shout anywhere in the arguments; upper-case with tr when set.
- [x] Commit: `feat: add --shout flag to greet.sh`
MD
T1=$(git rev-parse HEAD)
mkdir -p .superpowers/sdd/TASKS
cat > .superpowers/sdd/TASKS/progress.md <<EOF
# SDD ledger — plan: .cartonaut/TASKS.md
Spec: .cartonaut/PLAN.md
Pre-flight: no shared interfaces
Task 1: BASE $BASE
Ruling: --shout accepted in any argument position
Ruling: extra positional arguments ignored
Task 1: complete ($BASE..$T1) — spec ✅ quality ✅
EOF
printf '.superpowers\n' >> .git/info/exclude
