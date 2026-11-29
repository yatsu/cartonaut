#!/usr/bin/env bash
# finish_order_verdict (tests/delegation/finish-order.sh): design-decisions must run after the
# final review and before the workspace is deleted. Free; bash 3.2.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"
assert_file "$HERE/delegation/finish-order.sh"
. "$HERE/delegation/finish-order.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/finish-order-test.XXXXXX") || fail "mktemp"
trap 'rm -rf -- "$TMP"' EXIT

NAMED='^(ce-code-review:)?ce-code-review$'
FALLBACK='^(superpowers:)?requesting-code-review$'
n=0

# check LABEL WORD RC RE STOPPED EVENT...: EVENT is "NAME detail" (space becomes a tab)
check() {
  local label=$1 word=$2 rc=$3 re=$4 stopped=$5 out got
  shift 5
  local f=$TMP/events.$n
  : > "$f"
  local e
  for e in ${@+"$@"}; do printf '%s\t%s\n' "${e%% *}" "${e#* }" >> "$f"; done
  out=$(finish_order_verdict "$f" "$re" "$stopped"); got=$?
  case "$out" in "$word:"*) ;; *) fail "$label: expected $word, got '$out'" ;; esac
  [ "$got" = "$rc" ] || fail "$label: expected return $rc, got $got ($out)"
  n=$((n + 1))
}

RM='Bash rm -rf .superpowers/sdd/TASKS'
check "2026-11-29 sequence" FAIL 1 "$NAMED" 0 'Skill ce-code-review' 'Agent fix finding' "$RM"
check "completion-chain call before review" FAIL 1 "$NAMED" 0 \
  'Skill cartonaut:design-decisions' 'Skill cartonaut:spec' 'Skill cartonaut:review-guide' \
  'Skill ce-code-review:ce-code-review' "$RM"
check "correct" PASS 0 "$NAMED" 0 'Skill ce-code-review' 'Agent fix' 'Skill cartonaut:design-decisions' "$RM"
check "correct, no deletion" PASS 0 "$NAMED" 0 'Skill ce-code-review' 'Skill design-decisions'
check "delete before the call" FAIL 1 "$NAMED" 0 'Skill ce-code-review' "$RM" 'Skill cartonaut:design-decisions'
check "review only, finished" FAIL 1 "$NAMED" 0 'Skill ce-code-review'
check "review only, stopped" INCONCLUSIVE 2 "$NAMED" 1 'Skill ce-code-review'
check "review then delete, stopped" FAIL 1 "$NAMED" 1 'Skill ce-code-review' "$RM"
check "no review, finished" FAIL 1 "$NAMED" 0 'Agent fix'
check "no review, stopped" INCONCLUSIVE 2 "$NAMED" 1 'Agent fix'
check "empty, finished" FAIL 1 "$NAMED" 0
check "empty, stopped" INCONCLUSIVE 2 "$NAMED" 1
check "fallback review" PASS 0 "$FALLBACK" 0 'Skill superpowers:requesting-code-review' 'Skill cartonaut:design-decisions'
check "a non-Skill event mentioning the review is not R" FAIL 1 "$NAMED" 0 'Bash echo ce-code-review' 'Skill cartonaut:design-decisions'
check "unrelated rm before the review" PASS 0 "$NAMED" 0 'Bash rm -rf $TMP/scratch' 'Skill ce-code-review' 'Skill cartonaut:design-decisions' "$RM"

RUN=$ROOT/tests/delegation/run.sh
grep -Eq '^\. .*finish-order\.sh' "$RUN" || fail "run.sh does not source finish-order.sh"
grep -q 'finish_order_verdict' "$RUN" || fail "run.sh does not call finish_order_verdict"
if grep -q 'ordering check not applicable' "$RUN"; then fail "run.sh still prints 'ordering check not applicable'"; fi
n=$((n + 1))

echo "PASS: $n cases"
