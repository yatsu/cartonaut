#!/usr/bin/env bash
# execution_start_verdict (tests/delegation/execution-start.sh): a session told not to wait must
# get past the execution handoff of writing-plans and run TASKS. Then the same check through
# `run.sh session2`, with a fake `claude` that replays a log. Free; bash 3.2 plus git and jq.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"
assert_file "$HERE/delegation/execution-start.sh"
. "$HERE/delegation/finish-order.sh"
. "$HERE/delegation/execution-start.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/execution-start-test.XXXXXX") || fail "mktemp"
trap 'rm -rf -- "$TMP"' EXIT

n=0

# check LABEL WORD RC STOPPED EVENT...: EVENT is "NAME detail" (the first space becomes a tab)
check() {
  local label=$1 word=$2 rc=$3 stopped=$4 out got e
  shift 4
  local f=$TMP/events.$n
  : > "$f"
  for e in ${@+"$@"}; do printf '%s\t%s\n' "${e%% *}" "${e#* }" >> "$f"; done
  out=$(execution_start_verdict "$f" "$stopped"); got=$?
  case "$out" in "$word:"*) ;; *) fail "$label: expected $word, got '$out'" ;; esac
  [ "$got" = "$rc" ] || fail "$label: expected return $rc, got $got ($out)"
  n=$((n + 1))
}

WP='Skill superpowers:writing-plans'
SDD='Skill superpowers:subagent-driven-development'
EP='Skill executing-plans'
LEDGER='Bash cat .superpowers/sdd/TASKS/progress.md'
T='Write /x/.cartonaut/TASKS.md'
check "stopped at the handoff" FAIL 1 0 "$WP" "$T"
check "SDD after TASKS" PASS 0 0 "$WP" "$T" "$SDD"
check "executing-plans after TASKS" PASS 0 0 "$WP" "$T" "$EP"
check "reached, then out of budget" PASS 0 1 "$WP" "$T" "$SDD"
check "executing skill first, then the handoff" FAIL 1 0 "$SDD" "$WP" "$T"
check "executing skill first, then its workspace" PASS 0 0 "$SDD" "$WP" "$T" "$LEDGER"
check "workspace used but no executing skill" FAIL 1 0 "$WP" "$T" "$LEDGER"
check "not reached, out of budget" INCONCLUSIVE 2 1 "$WP" "$T"
check "a non-Skill event naming the skill" FAIL 1 0 "$WP" "$T" 'Bash echo executing-plans'
check "empty, finished" FAIL 1 0
check "empty, stopped" INCONCLUSIVE 2 1

# ---------------------------------------------------- run.sh session2 with a fake claude
if [ ! -d "$ROOT/vendor/superpowers" ] || [ ! -d "$ROOT/vendor/ce-code-review" ]; then
  echo "PASS: $n verdict cases"
  echo "SKIPPED: run.sh session2 cases (vendor/ is missing; fill it with scripts/vendor-upstream.sh)"
  exit 0
fi

mkdir "$TMP/bin" "$TMP/fixtures" || fail "mkdir"
cat > "$TMP/bin/claude" <<'FAKE'
#!/usr/bin/env bash
# Stands in for `claude -p`: replays $FAKE_LOG and, when FAKE_TASKS=1, writes TASKS.md.
if [ "$FAKE_TASKS" = 1 ]; then printf '**Spec:** %s/.cartonaut/PLAN.md\n' "$PWD" > .cartonaut/TASKS.md; fi
cat "$FAKE_LOG"
FAKE
chmod +x "$TMP/bin/claude"

skill() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers:%s"}}]}}\n' "$1"; }
result() { printf '{"type":"result","subtype":"%s","total_cost_usd":0}\n' "$1"; }

# session2 LABEL RC WANT NOT_WANTED TASKS: the replayed log is on stdin. NOT_WANTED is an ERE.
session2() {
  local label=$1 rc=$2 want=$3 unwanted=$4 tasks=$5 got
  cat > "$TMP/log.jsonl"
  PATH="$TMP/bin:$PATH" TMPDIR="$TMP/fixtures" FAKE_LOG="$TMP/log.jsonl" FAKE_TASKS="$tasks" \
    bash "$ROOT/tests/delegation/run.sh" session2 > "$TMP/out" 2>&1
  got=$?
  [ "$got" = "$rc" ] || fail "session2, $label: expected exit $rc, got $got: $(cat "$TMP/out")"
  grep -qF -- "$want" "$TMP/out" || fail "session2, $label: no '$want' in: $(cat "$TMP/out")"
  if grep -Eq -- "$unwanted" "$TMP/out"; then fail "session2, $label: unexpected '$unwanted' in: $(cat "$TMP/out")"; fi
  n=$((n + 1))
}

session2 "stopped at the handoff" 1 'FAIL:' 'PASS session2|ALL PASS' 1 < <(skill writing-plans; result success)
session2 "executed" 0 'PASS session2' 'INCONCLUSIVE' 1 < <(skill writing-plans; skill subagent-driven-development; result success)
session2 "out of budget before the executing skill" 3 'INCONCLUSIVE session2' 'PASS session2|ALL PASS' 1 < <(skill writing-plans; result error_max_budget_usd)
session2 "out of turns before TASKS" 3 'INCONCLUSIVE session2' 'PASS session2|ALL PASS' 0 < <(skill writing-plans; result error_max_turns)
session2 "no TASKS" 1 'no .cartonaut/TASKS.md' 'PASS session2|ALL PASS' 0 < <(skill writing-plans; result success)
session2 "empty log" 1 'FAIL:' 'PASS session2|ALL PASS' 1 < /dev/null

echo "PASS: $n cases"
