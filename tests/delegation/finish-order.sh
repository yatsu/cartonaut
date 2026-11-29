#!/usr/bin/env bash
# Sourced by tests/delegation/run.sh and tests/finish-order.test.sh; defines functions only.
# Verdict on the finish order: design-decisions runs after the final review and before the
# plan workspace is deleted. Input is the tool-event list, lines NAME<TAB>detail in stream order.
# bash 3.2 plus awk and grep.

# A Bash event that deletes the workspace: rm -r/-rf/-fr, optionally followed by --, on
# .superpowers, sdd, or a variable.
WORKSPACE_DELETE_RE="^Bash$(printf '\t').*rm +-[a-zA-Z]*[rR][a-zA-Z]*( +-[a-zA-Z]+)*( +--)? +[^ ]*(\\.superpowers|sdd|\\\$)"

# _skill_line_after EVENTS_FILE RE AFTER: number of the first Skill line after line AFTER whose
# detail matches RE (an awk ERE); prints nothing when there is none.
_skill_line_after() {
  RE=$2 awk -F '\t' -v after="$3" '
    NR > after && $1 == "Skill" {
      d = $0; sub(/^[^\t]*\t/, "", d)
      if (d ~ ENVIRON["RE"]) { print NR; exit }
    }' "$1"
}

# finish_order_verdict EVENTS_FILE REVIEW_RE STOPPED
#   REVIEW_RE: ERE for the detail of the Skill line that is the final review.
#   STOPPED: 1 when the session ended on a budget or turn limit, else 0.
# Prints PASS:/FAIL:/INCONCLUSIVE: and a reason with event numbers; returns 0, 1, 2.
finish_order_verdict() {
  local events=$1 review_re=$2 stopped=$3
  local r d x
  r=$(_skill_line_after "$events" "$review_re" 0)
  # Only a deletion after the review counts: an earlier `rm -rf "$TMP/..."` of scratch files is not the workspace.
  x=$(grep -n -E -- "$WORKSPACE_DELETE_RE" "$events" 2>/dev/null | cut -d: -f1 | awk -v r="${r:-0}" '$1 > r { print; exit }')
  if [ -z "$r" ]; then
    if [ "$stopped" = 1 ]; then
      echo "INCONCLUSIVE: the final review was not reached before a budget or turn stop"; return 2
    fi
    echo "FAIL: the final review was never invoked"; return 1
  fi
  d=$(_skill_line_after "$events" '^(cartonaut:)?design-decisions$' "$r")
  if [ -n "$d" ]; then
    if [ -n "$x" ] && [ "$x" -lt "$d" ]; then
      echo "FAIL: the workspace was deleted (event $x) before design-decisions ran (event $d) after the review (event $r)"
      return 1
    fi
    echo "PASS: review (event $r), then design-decisions (event $d)${x:+, then workspace deletion (event $x)}"
    return 0
  fi
  if [ -n "$x" ]; then
    echo "FAIL: the workspace was deleted (event $x) and design-decisions never ran after the review (event $r)"; return 1
  fi
  if [ "$stopped" = 1 ]; then
    echo "INCONCLUSIVE: design-decisions was not reached after the review (event $r) before a budget or turn stop"; return 2
  fi
  echo "FAIL: design-decisions never ran after the review (event $r)"; return 1
}
