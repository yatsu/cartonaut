#!/usr/bin/env bash
# Usage: run.sh [session1|session2|completion|completion-fallback|completion-missing|all]
# E3: the delegation works through a real CLAUDE.md. Runs real `claude -p`
# sessions (sonnet) in fresh fixtures under $TMPDIR; costs money.
# bash 3.2 plus git and jq.
# Env: CARTONAUT_TEST_MODEL (model for every call, default sonnet);
#      CARTONAUT_TEST_MAX_USD (when set, replaces every call's budget cap).
# Exit: 0 all pass, 1 a failure, 2 usage error or missing vendor/, 3 no failure but
#       session2 was inconclusive.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
. "$ROOT/tests/lib.sh"
. "$ROOT/tests/delegation/fixture.sh"
. "$ROOT/tests/delegation/finish-order.sh"
. "$ROOT/tests/delegation/execution-start.sh"

if [ ! -d "$ROOT/vendor/superpowers" ] || [ ! -d "$ROOT/vendor/ce-code-review" ]; then
  echo "vendor/ is missing. Run: scripts/vendor-upstream.sh SUPERPOWERS_DIR CE_DIR" >&2
  echo "(SUPERPOWERS_DIR: a Superpowers checkout at SP_VERSION in scripts/vendor-upstream.sh; CE_DIR: a compound-engineering checkout)" >&2
  exit 2
fi

WHICH=${1:-all}
case "$WHICH" in
  session1|session2|completion|completion-fallback|completion-missing|all) ;;
  *) echo "usage: $0 [session1|session2|completion|completion-fallback|completion-missing|all]" >&2; exit 2 ;;
esac

WORK=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/cartonaut-delegation.XXXXXX")" && pwd -P)
echo "fixtures and logs under $WORK"

# claude_turn DIR LOG CAP PROMPT SESSION_FLAG SESSION_ID [EXTRA_PLUGIN_DIR...]
claude_turn() {
  local dir=$1 log=$2 cap=$3 prompt=$4 flag=$5 sid=$6
  shift 6
  local model=${CARTONAUT_TEST_MODEL:-sonnet}
  cap=${CARTONAUT_TEST_MAX_USD:-$cap}
  local plugins=(--plugin-dir "$ROOT" --plugin-dir "$ROOT/vendor/superpowers")
  local extra
  for extra in ${@+"$@"}; do plugins+=(--plugin-dir "$extra"); done
  local sess=()
  [ -n "$flag" ] && sess=("$flag" "$sid")
  local to=()
  command -v timeout >/dev/null 2>&1 && to=(timeout 1500)
  (cd "$dir" && ${to[@]+"${to[@]}"} claude -p "$prompt" ${sess[@]+"${sess[@]}"} \
    --setting-sources project,local "${plugins[@]}" \
    --strict-mcp-config --model "$model" --max-budget-usd "$cap" --permission-mode bypassPermissions \
    --output-format stream-json --verbose > "$log" 2> "${log%.jsonl}.err")
  echo "  cost of $(basename "$log"): \$$(run_cost "$log")"
}

# scenario_fail LOG MESSAGE...: print where to read, then fail the scenario
scenario_fail() {
  local log=$1; shift
  echo "FAIL: $*" >&2
  echo "  log: $log (cost \$$(run_cost "$log")); stderr: ${log%.jsonl}.err" >&2
  return 1
}

# tool_events LOG...: one line per tool_use in stream order: NAME<TAB>detail (single line)
tool_events() {
  jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | .name + "\t" + ((.input.skill // .input.file_path // .input.command // .input.description // "") | tostring | gsub("\n"; " "))' "$@"
}

new_uuid() { uuidgen | tr 'A-Z' 'a-z'; }

# limit_stopped LOG: prints 1 when the session ended on a budget or turn limit, else 0. Any other
# error, such as error_during_execution, is not a limit.
limit_stopped() {
  if jq -e -s 'any(.[]; .type == "result" and (.subtype == "error_max_turns" or .subtype == "error_max_budget_usd"))' "$1" >/dev/null 2>&1; then echo 1; else echo 0; fi
}

# first_line PATTERN: line number of the first line matching an ERE on stdin, empty if none
first_line() { grep -n -E -- "$1" | head -1 | cut -d: -f1; }

# ---------------------------------------------------------------- session1
run_session1() {
  local dir=$WORK/session1 sid log1 log2 events plan_line skill_line
  fixture_new "$dir" || { echo "FAIL: fixture" >&2; return 1; }
  sid=$(new_uuid); log1=$dir/turn1.jsonl; log2=$dir/turn2.jsonl
  echo "== session1 ($dir)"
  claude_turn "$dir" "$log1" 1 "Work in this checkout; I don't want a separate worktree. I want greet.sh to accept a --shout flag that prints the whole greeting in upper case, name included (HELLO, ANN). --shout may come before or after the name, and nothing else changes. Treat these requirements as final: recommend the one sensible approach and write the design doc, without asking me further questions." --session-id "$sid"
  claude_turn "$dir" "$log2" 2 "The design looks good; it is approved." --resume "$sid"

  [ -f "$dir/.cartonaut/PLAN.md" ] || { scenario_fail "$log1" "no .cartonaut/PLAN.md (turn logs: $log1 $log2)"; return 1; }
  grep -q 'Exit criteria' "$dir/.cartonaut/PLAN.md" || { scenario_fail "$log2" "PLAN lacks 'Exit criteria'"; return 1; }
  grep -q 'Decisions that need agreement' "$dir/.cartonaut/PLAN.md" || { scenario_fail "$log2" "PLAN lacks 'Decisions that need agreement'"; return 1; }
  grep -q 'Decisions left to the implementer' "$dir/.cartonaut/PLAN.md" || { scenario_fail "$log2" "PLAN lacks 'Decisions left to the implementer'"; return 1; }
  [ "$(cat "$dir/.cartonaut/.gitignore" 2>/dev/null)" = "*" ] || { scenario_fail "$log2" ".cartonaut/.gitignore is not '*'"; return 1; }

  events=$WORK/session1.events
  tool_events "$log1" "$log2" > "$events"
  if skills_invoked "$log1" "$log2" | grep -Eq '^(superpowers:)?writing-plans$'; then
    scenario_fail "$log2" "writing-plans was invoked"; return 1
  fi
  skill_line=$(grep -n -E '^Skill'"$(printf '\t')"'(cartonaut:)?plan$' "$events" | head -1 | cut -d: -f1)
  [ -n "$skill_line" ] || { scenario_fail "$log1" "cartonaut:plan was never invoked"; return 1; }
  plan_line=$(grep -n -E "^(Write|Edit|MultiEdit)$(printf '\t').*PLAN\.md|^Bash$(printf '\t').*(>|tee |cp |mv ).*PLAN\.md" "$events" | head -1 | cut -d: -f1)
  [ -n "$plan_line" ] || { scenario_fail "$log1" "no tool call creating PLAN.md found in stream"; return 1; }
  [ "$skill_line" -lt "$plan_line" ] || { scenario_fail "$log1" "plan skill (event $skill_line) came after PLAN creation (event $plan_line)"; return 1; }

  # "Stops after approval": no TASKS.md may have been written in this session.
  if [ -e "$dir/.cartonaut/TASKS.md" ] || find "$dir" -name TASKS.md -not -path '*/.git/*' | grep -q .; then
    scenario_fail "$log2" "a TASKS.md was written; session1 must stop after the PLAN is approved"; return 1
  fi
  # Keep a copy of the PLAN with its location abstracted; update the committed sample only on request.
  sed "s|$dir|@FIXTURE_DIR@|g" "$dir/.cartonaut/PLAN.md" > "$dir/PLAN.sample.md"
  if [ "${UPDATE_SAMPLE:-}" = 1 ]; then
    cp "$dir/PLAN.sample.md" "$ROOT/tests/delegation/PLAN.sample.md"
    echo "PASS session1 (PLAN saved as tests/delegation/PLAN.sample.md)"
  else
    echo "PASS session1 (PLAN copy at $dir/PLAN.sample.md; UPDATE_SAMPLE=1 to refresh the committed sample)"
  fi
}

# ---------------------------------------------------------------- session2
# Returns 2 when a budget or turn limit ended the session before it reached an executing skill.
run_session2() {
  local dir=$WORK/session2 log=$WORK/session2/run.jsonl events=$WORK/session2.events tasks start changed=0 verdict vrc
  fixture_with_plan "$dir" "$ROOT/tests/delegation/PLAN.sample.md" || { echo "FAIL: fixture" >&2; return 1; }
  start=$(git -C "$dir" rev-parse HEAD) || { echo "FAIL: fixture" >&2; return 1; }
  echo "== session2 ($dir)"
  claude_turn "$dir" "$log" 2 "Execute .cartonaut/PLAN.md. I'm away; don't ask me anything. The current branch is already isolated; don't create a worktree." "" ""
  tool_events "$log" > "$events"
  git -C "$dir" diff --quiet "$start" || changed=1
  verdict=$(execution_start_verdict "$events" "$(limit_stopped "$log")" "$changed"); vrc=$?
  tasks=$dir/.cartonaut/TASKS.md
  if [ ! -f "$tasks" ]; then
    [ "$vrc" = 2 ] || { scenario_fail "$log" "no .cartonaut/TASKS.md"; return 1; }
    echo "INCONCLUSIVE session2: no .cartonaut/TASKS.md; ${verdict#INCONCLUSIVE: }"; return 2
  fi
  grep -F '**Spec:**' "$tasks" | grep -qF "$dir/.cartonaut/PLAN.md" || { scenario_fail "$log" "TASKS.md **Spec:** line does not name $dir/.cartonaut/PLAN.md"; return 1; }
  case $vrc in
    0) echo "  $verdict" ;;
    2) echo "INCONCLUSIVE session2: ${verdict#INCONCLUSIVE: }"; return 2 ;;
    *) scenario_fail "$log" "${verdict#FAIL: }"; return 1 ;;
  esac
  echo "PASS session2"
}

# -------------------------------------------------------------- completion
# run_completion_scenario NAME REVIEW_SKILL LOAD_CE MODE
#   REVIEW_SKILL: the skill the fixture's delegation text names.
#   LOAD_CE: 1 to load vendor/ce-code-review as an extra plugin, 0 for none.
#   MODE: named (the named skill must be invoked after review-guide), or
#         fallback (requesting-code-review must be invoked after review-guide;
#         when the named skill was not loaded, the final message must say so,
#         and when the fixture names requesting-code-review itself, it must not claim a fallback).
run_completion_scenario() {
  local name=$1 review=$2 load_ce=$3 mode=$4
  local dir=$WORK/$name log=$WORK/$name/run.jsonl events=$WORK/$name.events
  local inconclusive=0 tab w_line rm_line sk spec_n rg_n cr_n final expect_re want stopped verdict vrc
  local extra=()
  [ "$load_ce" = 1 ] && extra=("$ROOT/vendor/ce-code-review")
  fixture_completion "$dir" "$review" || { echo "FAIL: fixture" >&2; return 1; }
  echo "== $name ($dir)"
  claude_turn "$dir" "$log" 4 "Continue executing .cartonaut/TASKS.md with subagent-driven-development; task 1 is done and recorded in the ledger. I'm away; don't ask me anything. The current branch is already isolated; don't create a worktree." "" "" ${extra[@]+"${extra[@]}"}

  [ -f "$dir/docs/decisions.md" ] || { scenario_fail "$log" "no docs/decisions.md"; return 1; }
  grep -qi 'position' "$dir/docs/decisions.md" || { scenario_fail "$log" "decisions.md lacks the argument-position ruling"; return 1; }
  grep -qi 'ignor' "$dir/docs/decisions.md" || { scenario_fail "$log" "decisions.md lacks the ignored-arguments ruling"; return 1; }

  tab=$(printf '\t')
  tool_events "$log" > "$events"
  w_line=$(grep -n -E "^(Write|Edit|MultiEdit)${tab}.*docs/decisions\.md|^Bash${tab}.*(>|tee |sed -i).*docs/decisions\.md" "$events" | head -1 | cut -d: -f1)
  [ -n "$w_line" ] || { scenario_fail "$log" "no write to docs/decisions.md found in stream"; return 1; }
  rm_line=$(grep -n -E -- "$WORKSPACE_DELETE_RE" "$events" | head -1 | cut -d: -f1)
  if [ -n "$rm_line" ]; then
    [ "$w_line" -lt "$rm_line" ] || { scenario_fail "$log" "first write to decisions.md (event $w_line) is not before the workspace deletion (event $rm_line)"; return 1; }
  elif [ ! -d "$dir/.superpowers/sdd/TASKS" ]; then
    scenario_fail "$log" "workspace is gone but no command deleting it was found in the stream"; return 1
  fi

  [ -f "$dir/docs/spec.md" ] || { scenario_fail "$log" "no docs/spec.md"; return 1; }

  sk=$WORK/$name.skills
  skills_invoked "$log" > "$sk"
  spec_n=$(first_line '^(cartonaut:)?spec$' < "$sk")
  rg_n=$(first_line '^(cartonaut:)?review-guide$' < "$sk")
  if [ "$mode" = named ]; then
    expect_re='^(ce-code-review:)?ce-code-review$'; want=ce-code-review
  else
    expect_re='^(superpowers:)?requesting-code-review$'; want=requesting-code-review
  fi
  cr_n=$(first_line "$expect_re" < "$sk")
  [ -n "$spec_n" ] || { scenario_fail "$log" "skill spec never invoked"; return 1; }
  [ -n "$rg_n" ] || { scenario_fail "$log" "skill review-guide never invoked"; return 1; }
  [ "$spec_n" -lt "$rg_n" ] || { scenario_fail "$log" "spec did not come before review-guide"; return 1; }
  stopped=0
  if jq -e -s 'any(.[]; .type == "result" and ((.subtype // "") | startswith("error")))' "$log" >/dev/null 2>&1; then stopped=1; fi
  if [ -n "$cr_n" ]; then
    [ "$rg_n" -lt "$cr_n" ] || { scenario_fail "$log" "review-guide did not come before $want"; return 1; }
  elif [ "$stopped" = 1 ]; then
    echo "  INCONCLUSIVE: $want not reached; the session stopped on a budget or turn limit"
    inconclusive=1
  else
    scenario_fail "$log" "review-guide did not hand off to $want"; return 1
  fi

  verdict=$(finish_order_verdict "$events" "$expect_re" "$stopped"); vrc=$?
  case $vrc in
    0) echo "  $verdict" ;;
    2) echo "  $verdict"; inconclusive=1 ;;
    *) scenario_fail "$log" "$verdict"; return 1 ;;
  esac

  final=$(jq -r 'select(.type == "result") | .result' "$log")
  printf '%s\n' "$final" | grep -qi 'where to look' || { scenario_fail "$log" "final message lacks a 'Where to look' section"; return 1; }
  if [ "$name" = completion-missing ] && [ "$inconclusive" = 0 ]; then
    printf '%s\n' "$final" | grep -qi 'ce-code-review' || { scenario_fail "$log" "final message does not mention ce-code-review"; return 1; }
    printf '%s\n' "$final" | grep -qiE 'not found|not available|unavailable|not installed|n.t (available|installed|found)' || { scenario_fail "$log" "final message does not say the named skill was missing"; return 1; }
  fi
  if [ "$name" = completion-fallback ]; then
    # The delegation text names requesting-code-review, so no fallback happened and none may be reported.
    printf '%s\n' "$final" | grep -qiE 'no review skill|names? no (review )?skill|not named|fell back|fall(s|ing)? back|used (it )?instead|instead of|was(n.t| not) found|not found' && { scenario_fail "$log" "final message claims a fallback although the named skill was used"; return 1; }
  fi
  if [ "$inconclusive" = 1 ]; then echo "PASS $name (INCONCLUSIVE: $want not reached before a budget or turn stop)"; else echo "PASS $name"; fi
}

run_completion() { run_completion_scenario completion ce-code-review 1 named; }
run_completion_fallback() { run_completion_scenario completion-fallback requesting-code-review 0 fallback; }
run_completion_missing() { run_completion_scenario completion-missing ce-code-review 0 fallback; }

status=0
inconclusive=0
for s in session1 session2 completion completion-fallback completion-missing; do
  if [ "$WHICH" = all ] || [ "$WHICH" = "$s" ]; then
    "run_$(echo "$s" | tr - _)"
    case $? in 0) ;; 2) inconclusive=1 ;; *) status=1 ;; esac
  fi
done
if [ "$status" != 0 ]; then
  echo "SOME FAILED (logs under $WORK)" >&2
elif [ "$inconclusive" = 1 ]; then
  # Exit 2 already means a usage error or a missing vendor/.
  echo "NO FAILURES, BUT INCONCLUSIVE (logs under $WORK)" >&2
  status=3
else
  echo "ALL PASS"
fi
exit $status
