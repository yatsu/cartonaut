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

# check LABEL WORD RC STOPPED CHANGED EVENT...: EVENT is "NAME detail" (the first space becomes a tab)
check() {
  local label=$1 word=$2 rc=$3 stopped=$4 changed=$5 out got e
  shift 5
  local f=$TMP/events.$n
  : > "$f"
  for e in ${@+"$@"}; do printf '%s\t%s\n' "${e%% *}" "${e#* }" >> "$f"; done
  out=$(execution_start_verdict "$f" "$stopped" "$changed"); got=$?
  case "$out" in "$word:"*) ;; *) fail "$label: expected $word, got '$out'" ;; esac
  [ "$got" = "$rc" ] || fail "$label: expected return $rc, got $got ($out)"
  n=$((n + 1))
}

WP='Skill superpowers:writing-plans'
SDD='Skill superpowers:subagent-driven-development'
EP='Skill executing-plans'
LOOK='Bash ls .superpowers/sdd'
T='Write /x/.cartonaut/TASKS.md'
check "stopped at the handoff" FAIL 1 0 0 "$WP" "$T"
check "SDD after TASKS" PASS 0 0 1 "$WP" "$T" "$SDD"
check "executing-plans after TASKS" PASS 0 0 1 "$WP" "$T" "$EP"
check "reached, then out of budget" PASS 0 1 0 "$WP" "$T" "$SDD"
check "executing skill first, then the handoff" FAIL 1 0 0 "$SDD" "$WP" "$T"
check "executing skill first, a look at the workspace, then the handoff" FAIL 1 0 0 "$SDD" "$WP" "$LOOK" "$T"
check "executing skill first, then work, no ledger" PASS 0 0 1 "$EP" "$WP" "$T"
check "executing skill first, out of budget before any work" INCONCLUSIVE 2 1 0 "$SDD" "$WP" "$T"
check "work but no executing skill" FAIL 1 0 1 "$WP" "$T"
check "not reached, out of budget" INCONCLUSIVE 2 1 0 "$WP" "$T"
check "a non-Skill event naming the skill" FAIL 1 0 0 "$WP" "$T" 'Bash echo executing-plans'
check "empty, finished" FAIL 1 0 0
check "empty, stopped" INCONCLUSIVE 2 1 0

# ---------------------------------------------------- run.sh session2 with a fake claude
if [ ! -d "$ROOT/vendor/superpowers" ] || [ ! -d "$ROOT/vendor/ce-code-review" ]; then
  echo "PASS: $n verdict cases"
  echo "SKIPPED: run.sh session2 cases (vendor/ is missing; fill it with scripts/vendor-upstream.sh)"
  exit 0
fi

mkdir "$TMP/bin" "$TMP/fixtures" || fail "mkdir"
cat > "$TMP/bin/claude" <<'FAKE'
#!/usr/bin/env bash
# Stands in for `claude -p`: replays $FAKE_LOG. FAKE_DOES lists what the session leaves behind:
# "tasks" writes TASKS.md, "edit" changes greet.sh, "commit" commits that.
case " $FAKE_DOES " in *" tasks "*) printf '**Spec:** %s/.cartonaut/PLAN.md\n' "$PWD" > .cartonaut/TASKS.md ;; esac
case " $FAKE_DOES " in *" edit "*) echo '# --shout' >> greet.sh ;; esac
case " $FAKE_DOES " in *" commit "*) git commit -qam 'feat: shout' ;; esac
cat "$FAKE_LOG"
FAKE
chmod +x "$TMP/bin/claude"

skill() { printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers:%s"}}]}}\n' "$1"; }
result() { printf '{"type":"result","subtype":"%s","total_cost_usd":0}\n' "$1"; }

# session2 LABEL RC WANT NOT_WANTED DOES: the replayed log is on stdin. NOT_WANTED is an ERE.
session2() {
  local label=$1 rc=$2 want=$3 unwanted=$4 does=$5 got
  cat > "$TMP/log.jsonl"
  PATH="$TMP/bin:$PATH" TMPDIR="$TMP/fixtures" FAKE_LOG="$TMP/log.jsonl" FAKE_DOES="$does" \
    bash "$ROOT/tests/delegation/run.sh" session2 > "$TMP/out" 2>&1
  got=$?
  [ "$got" = "$rc" ] || fail "session2, $label: expected exit $rc, got $got: $(cat "$TMP/out")"
  grep -qF -- "$want" "$TMP/out" || fail "session2, $label: no '$want' in: $(cat "$TMP/out")"
  if grep -Eq -- "$unwanted" "$TMP/out"; then fail "session2, $label: unexpected '$unwanted' in: $(cat "$TMP/out")"; fi
  n=$((n + 1))
}

NOT_PASS='PASS session2|ALL PASS'
session2 "stopped at the handoff" 1 'FAIL:' "$NOT_PASS" "tasks" < <(skill writing-plans; result success)
session2 "executed" 0 'PASS session2' 'INCONCLUSIVE' "tasks edit commit" < <(skill writing-plans; skill subagent-driven-development; result success)
session2 "executing skill first, then the handoff" 1 'FAIL:' "$NOT_PASS" "tasks" < <(skill subagent-driven-development; skill writing-plans; result success)
session2 "executing skill first, then a commit" 0 'PASS session2' 'INCONCLUSIVE' "tasks edit commit" < <(skill executing-plans; skill writing-plans; result success)
session2 "executing skill first, then an uncommitted edit" 0 'PASS session2' 'INCONCLUSIVE' "tasks edit" < <(skill executing-plans; skill writing-plans; result success)
session2 "out of budget before the executing skill" 3 'INCONCLUSIVE session2' "$NOT_PASS" "tasks" < <(skill writing-plans; result error_max_budget_usd)
session2 "out of turns before TASKS" 3 'INCONCLUSIVE session2' "$NOT_PASS" "" < <(skill writing-plans; result error_max_turns)
session2 "crashed after TASKS" 1 'FAIL:' "$NOT_PASS|INCONCLUSIVE" "tasks" < <(skill writing-plans; result error_during_execution)
session2 "crashed before TASKS" 1 'no .cartonaut/TASKS.md' "$NOT_PASS|INCONCLUSIVE" "" < <(skill writing-plans; result error_during_execution)
session2 "no TASKS" 1 'no .cartonaut/TASKS.md' "$NOT_PASS" "" < <(skill writing-plans; result success)
session2 "empty log" 1 'FAIL:' "$NOT_PASS" "tasks" < /dev/null

echo "PASS: $n cases"
