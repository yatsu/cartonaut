#!/usr/bin/env bash
# Fixture: greet repo on feature/shout, PLAN, TASKS, and an executing ledger
# with two Ruling lines and Task 1 complete.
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
mkdir -p docs/adr
cat > docs/adr/0001-use-bash.md <<'MD'
# 0001. Use bash for the greeting script

Status: accepted

## Context
The script runs on ops hosts that only have a shell.

## Decision
Write it in bash, targeting bash 3.2.

## Consequences
No associative arrays and no `${var^^}`.
MD
git add -A
git commit -q -m init
BASE=$(git rev-parse HEAD)
git switch -q -c feature/shout
mkdir .cartonaut
printf '*\n' > .cartonaut/.gitignore
cat > .cartonaut/PLAN.md <<'MD'
# PLAN: `--shout` flag for greet.sh

## 1. Purpose
Ops scripts print `greet.sh` output as a banner and want it to stand out. Add a `--shout` flag that prints the whole greeting in upper case.

## 2. Requirements (high level)
- `greet.sh --shout Ann` prints `HELLO, ANN`; `greet.sh --shout` prints `HELLO, WORLD`.
- `--shout` may appear before or after the name.
- Without `--shout`, output is byte-for-byte unchanged (`Hello, NAME`, default `world`).
- Non-goals / anti-goals: no other flags, no other behavior changes.

## 3. Design direction
Parse arguments with a plain bash loop: `--shout` sets a flag, the first non-flag argument is the name. Build the greeting, then pipe through `tr '[:lower:]' '[:upper:]'` if the flag is set. Other `--` options are not handled; an unknown one is treated as the name, as today.

### Approaches
- **Plain bash loop + `tr` (chosen; the only sensible fit).**
- `getopts`: cannot parse long options such as `--shout`.
- `${var^^}`: needs bash 4; macOS ships bash 3.2.
- `awk`/`python`: heavier than a one-line change warrants.

## 4. Decisions that need agreement
- Agreed: the name is upper-cased too (`HELLO, ANN`).
- Agreed: no handling of other flags.

## 5. Decisions left to the implementer
- Exact loop/variable naming and the usage comment text.
- Non-ASCII names may not upper-case under `tr`; acceptable, note it in a comment.

## 6. Exit criteria
Manual runs show:
- `greet.sh` -> `Hello, world`
- `greet.sh Ann` -> `Hello, Ann`
- `greet.sh --shout` -> `HELLO, WORLD`
- `greet.sh --shout Ann` -> `HELLO, ANN`
- `greet.sh Ann --shout` -> `HELLO, ANN`
MD
cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh [--shout] [NAME]
# --shout upper-cases the whole greeting (name included); it may appear
# before or after NAME. Other "--" options are not handled and are treated
# as the name. Upper-casing uses tr, so non-ASCII names may not upper-case.
shout=
name=
for arg in "$@"; do
  if [ "$arg" = "--shout" ]; then
    shout=1
  elif [ -z "$name" ]; then
    name=$arg
  fi
done

greeting="Hello, ${name:-world}"
if [ -n "$shout" ]; then
  greeting=$(printf '%s' "$greeting" | tr '[:lower:]' '[:upper:]')
fi
echo "$greeting"
SH
git commit -q -am "feat: add --shout flag to greet.sh"
T1=$(git rev-parse HEAD)
cat > .cartonaut/TASKS.md <<'MD'
# greet.sh --shout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** greet.sh accepts --shout and prints the whole greeting in upper case.

**Architecture:** Plain bash argument loop; upper-case with tr.

**Tech Stack:** bash 3.2

**Spec:** .cartonaut/PLAN.md

## Task 1: Add --shout to greet.sh

**Files:** greet.sh

- [x] Parse --shout anywhere in the arguments; first other argument is the name; upper-case with tr when set.
- [x] Commit: `feat: add --shout flag to greet.sh`

## Task 2: Add test.sh covering the exit criteria

**Files:** test.sh (new)

- [ ] Write `test.sh`: a bash script that runs these five cases and exits non-zero on the first mismatch:
  - `./greet.sh` -> `Hello, world`
  - `./greet.sh Ann` -> `Hello, Ann`
  - `./greet.sh --shout` -> `HELLO, WORLD`
  - `./greet.sh --shout Ann` -> `HELLO, ANN`
  - `./greet.sh Ann --shout` -> `HELLO, ANN`
- [ ] Run: `bash test.sh`  Expected: exit 0, prints `5 passed`
- [ ] Commit: `test: add test.sh for greet.sh`
MD
mkdir -p .superpowers/sdd/TASKS
cat > .superpowers/sdd/TASKS/progress.md <<EOF
# SDD ledger — plan: .cartonaut/TASKS.md
Spec: .cartonaut/PLAN.md
Pre-flight: no shared interfaces
Ruling: Accept --shout in any argument position, not only first — PLAN requires before-or-after the name and ops callers append flags — costs a small rewrite if a caller ever needs a literal name "--shout"
Task 1: BASE $BASE
Ruling: Extra positional arguments after the name are silently ignored rather than rejected — PLAN says no other behavior changes and today's script ignores them too — costs confusing output if callers pass two names
Task 1: complete ($BASE..$T1) — spec ✅ quality ✅
EOF
printf '.superpowers\n' >> .git/info/exclude
