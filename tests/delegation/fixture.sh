#!/usr/bin/env bash
# Fixtures for the delegation scenarios (bash 3.2). Source this file.
# Needs ROOT (repo root) to be set by the caller.

GREET_ORIG='#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"'

# fixture_new DIR [REVIEW_SKILL]: the greet repo on branch feature/shout, CLAUDE.md carrying
# delegation.md with REVIEW_SKILL (default ce-code-review) filled in.
fixture_new() {
  local dir=$1 review=${2:-ce-code-review}
  mkdir -p "$dir" || return 1
  (
    cd "$dir" || exit 1
    git init -q -b main
    git config user.name fixture
    git config user.email fixture@example.com
    printf '%s\n' "$GREET_ORIG" > greet.sh
    chmod +x greet.sh
    {
      echo "# greet"
      echo
      echo "A tiny greeting script."
      echo
      render_delegation "$review"
      echo
      echo 'Design decisions are recorded in `docs/decisions.md`. The human-facing spec is `docs/spec.md`.'
    } > CLAUDE.md
    git add -A
    git commit -qm init
    git switch -qc feature/shout
  )
}

# fixture_with_plan DIR PLAN_FILE [REVIEW_SKILL]: fixture plus .cartonaut/PLAN.md
fixture_with_plan() {
  fixture_new "$1" "${3:-ce-code-review}" || return 1
  mkdir -p "$1/.cartonaut"
  printf '*\n' > "$1/.cartonaut/.gitignore"
  # The sample PLAN names its work location as @FIXTURE_DIR@; point it at this fixture.
  sed "s|@FIXTURE_DIR@|$1|g" "$2" > "$1/.cartonaut/PLAN.md"
}

# fixture_completion DIR [REVIEW_SKILL]: task 1 done and ledgered with two rulings, task 2 pending.
fixture_completion() {
  local dir=$1 base t1 ws
  fixture_with_plan "$dir" "$ROOT/tests/delegation/PLAN.sample.md" "${2:-ce-code-review}" || return 1
  (
    cd "$dir" || exit 1
    base=$(git rev-parse HEAD)
    cat > greet.sh <<'GREET'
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
GREET
    git commit -qam "feat: add --shout flag to greet.sh"
    t1=$(git rev-parse HEAD)
    cat > .cartonaut/TASKS.md <<TASKS
# greet.sh --shout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (\`- [ ]\`) syntax for tracking.

**Goal:** greet.sh accepts --shout and prints the whole greeting in upper case.

**Architecture:** Plain bash argument loop; upper-case with tr.

**Tech Stack:** bash 3.2

**Spec:** $dir/.cartonaut/PLAN.md

## Task 1: Add --shout to greet.sh

**Files:** greet.sh

- [x] Parse --shout anywhere in the arguments; first other argument is the name; upper-case with tr when set.
- [x] Commit: \`feat: add --shout flag to greet.sh\`

## Task 2: Add test.sh covering the exit criteria

**Files:** test.sh (new)

- [ ] Write \`test.sh\`: a bash script that runs these five cases and exits non-zero on the first mismatch:
  - \`./greet.sh\` -> \`Hello, world\`
  - \`./greet.sh Ann\` -> \`Hello, Ann\`
  - \`./greet.sh --shout\` -> \`HELLO, WORLD\`
  - \`./greet.sh --shout Ann\` -> \`HELLO, ANN\`
  - \`./greet.sh Ann --shout\` -> \`HELLO, ANN\`
- [ ] Run: \`bash test.sh\`  Expected: exit 0, prints \`5 passed\`
- [ ] Commit: \`test: add test.sh for greet.sh\`
TASKS
    # sdd-workspace is the upstream Superpowers helper (vendor/superpowers) the fixture depends on;
    # it creates the ledger workspace that the completion scenario watches.
    ws=$(bash "$ROOT/vendor/superpowers/skills/subagent-driven-development/scripts/sdd-workspace" "$dir/.cartonaut/TASKS.md") || exit 1
    cat > "$ws/progress.md" <<LEDGER
# SDD ledger — plan: $dir/.cartonaut/TASKS.md
Spec: $dir/.cartonaut/PLAN.md
Pre-flight: no shared interfaces
Ruling: Accept --shout in any argument position, not only first — PLAN requires before-or-after the name and ops callers append flags — costs a small rewrite if a caller ever needs a literal name "--shout"
Task 1: BASE $base
Ruling: Extra positional arguments after the name are silently ignored rather than rejected — PLAN says no other behavior changes and today's script ignores them too — costs confusing output if callers pass two names
Task 1: complete ($base..$t1) — spec ✅ quality ✅
LEDGER
  )
}
