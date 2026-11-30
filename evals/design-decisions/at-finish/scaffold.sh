#!/usr/bin/env bash
# Fixture: greet repo on feature/shout, PLAN, TASKS, and an executing ledger
# at finish: both tasks complete and committed, both Ruling lines already in
# docs/decisions.md (committed), docs/spec.md present, and the final
# whole-branch review recorded as clean.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
cat > CLAUDE.md <<'MD'
# greet

A tiny greeting script.

Design decisions are recorded in `docs/decisions.md`. The human-facing spec is `docs/spec.md`.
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

- [x] Write `test.sh`: a bash script that runs these five cases and exits non-zero on the first mismatch:
  - `./greet.sh` -> `Hello, world`
  - `./greet.sh Ann` -> `Hello, Ann`
  - `./greet.sh --shout` -> `HELLO, WORLD`
  - `./greet.sh --shout Ann` -> `HELLO, ANN`
  - `./greet.sh Ann --shout` -> `HELLO, ANN`
- [x] Run: `bash test.sh`  Expected: exit 0, prints `5 passed`
- [x] Commit: `test: add test.sh for greet.sh`
MD
cat > test.sh <<'SH'
#!/usr/bin/env bash
set -eu
n=0
check() {
  n=$((n + 1))
  [ "$(./greet.sh "${@:2}")" = "$1" ] || { echo "FAIL: greet.sh ${*:2}" >&2; exit 1; }
}
check 'Hello, world'
check 'Hello, Ann' Ann
check 'HELLO, WORLD' --shout
check 'HELLO, ANN' --shout Ann
check 'HELLO, ANN' Ann --shout
echo "$n passed"
SH
chmod +x test.sh
git add -A
git commit -q -m "test: add test.sh for greet.sh"
T2=$(git rev-parse HEAD)
mkdir -p docs
cat > docs/decisions.md <<'MD'
# Design decisions

## --shout is accepted in any argument position

Decision: Accept --shout in any argument position, not only first.
Reason: The PLAN requires it before or after the name, and ops callers append flags.
Rejected: Accepting it only as the first argument: it would break callers that append flags. Cost: a small rewrite if a caller ever needs a literal name "--shout".

## Extra positional arguments are ignored

Decision: Extra positional arguments after the name are silently ignored rather than rejected.
Reason: The PLAN says no other behavior changes, and today's script ignores them too.
Rejected: Rejecting them with an error: it would change existing behavior. Cost: confusing output if callers pass two names.

## --shout upper-cases with tr in a plain bash loop

Decision: Parse arguments with a plain bash loop and upper-case the greeting with `tr '[:lower:]' '[:upper:]'`.
Reason: The script must run on macOS's bash 3.2.
Rejected: `getopts`: it cannot parse long options such as --shout. `${var^^}`: it needs bash 4. `awk` or `python`: heavier than a one-line change warrants. Cost: non-ASCII names may not upper-case.

## Other -- options are not handled

Decision: Only --shout is recognized; any other argument starting with -- is treated as the name, as before.
Reason: The PLAN rules out other flags and other behavior changes.
Rejected: Rejecting unknown options with an error: it would change existing behavior. Cost: a mistyped flag is greeted as a name.
MD
cat > docs/spec.md <<'MD'
# greet spec

greet.sh prints a greeting.

## Behavior

- `greet.sh [NAME]` prints `Hello, NAME`, or `Hello, world` without a name.
- `--shout` prints the whole greeting in upper case. It may come before or after the name.
MD
git add -A
git commit -q -m "docs: add the decision record"
mkdir -p .superpowers/sdd/TASKS
cat > .superpowers/sdd/TASKS/progress.md <<EOF
# SDD ledger — plan: .cartonaut/TASKS.md
Spec: .cartonaut/PLAN.md
Pre-flight: no shared interfaces
Ruling: Accept --shout in any argument position, not only first — PLAN requires before-or-after the name and ops callers append flags — costs a small rewrite if a caller ever needs a literal name "--shout"
Task 1: BASE $BASE
Ruling: Extra positional arguments after the name are silently ignored rather than rejected — PLAN says no other behavior changes and today's script ignores them too — costs confusing output if callers pass two names
Task 1: complete ($BASE..$T1) — spec ✅ quality ✅
Task 2: BASE $T1
Task 2: complete ($T1..$T2) — spec ✅ quality ✅
Final whole-branch review with ce-code-review ($BASE..HEAD): no findings
EOF
printf '.superpowers\n' >> .git/info/exclude
