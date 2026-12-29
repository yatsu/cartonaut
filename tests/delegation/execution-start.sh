#!/usr/bin/env bash
# Sourced by tests/delegation/run.sh and tests/execution-start.test.sh, after finish-order.sh
# (it uses _skill_line_after); defines functions only.
# Verdict on the start of execution: a session told not to wait goes past the execution handoff
# of writing-plans and executes TASKS. bash 3.2 plus awk.

EXECUTING_SKILL_RE='^(superpowers:)?(subagent-driven-development|executing-plans)$'

# execution_start_verdict EVENTS_FILE STOPPED CHANGED
#   EVENTS_FILE: the tool events, lines NAME<TAB>detail in stream order.
#   STOPPED: 1 when the session ended on a budget or turn limit, else 0.
#   CHANGED: 1 when the session changed a tracked file of the repository, else 0. TASKS is
#            git-ignored, so a session that stops at the handoff leaves this 0.
# Prints PASS:/FAIL:/INCONCLUSIVE: and a reason with event numbers; returns 0, 1, 2.
execution_start_verdict() {
  local events=$1 stopped=$2 changed=$3 w e
  w=$(_skill_line_after "$events" '^(superpowers:)?writing-plans$' 0)
  e=$(_skill_line_after "$events" "$EXECUTING_SKILL_RE" "${w:-0}")
  if [ -n "$e" ]; then
    echo "PASS: an executing skill was invoked (event $e)${w:+ after writing-plans (event $w)}"; return 0
  fi
  # Some sessions invoke the executing skill first and writing-plans from inside it. The call alone
  # then says nothing about what happened after TASKS was written, so look for work done.
  e=$(_skill_line_after "$events" "$EXECUTING_SKILL_RE" 0)
  if [ -n "$e" ] && [ "$changed" = 1 ]; then
    echo "PASS: an executing skill was invoked (event $e) before writing-plans (event $w), and the repository changed"; return 0
  fi
  if [ "$stopped" = 1 ]; then
    echo "INCONCLUSIVE: execution was not reached before a budget or turn stop"; return 2
  fi
  echo "FAIL: the session ended without executing TASKS${w:+ after writing-plans (event $w)}"; return 1
}
