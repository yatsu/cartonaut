#!/usr/bin/env bash
# Sourced by tests/delegation/run.sh and tests/execution-start.test.sh, after finish-order.sh
# (it uses _skill_line_after); defines functions only.
# Verdict on the start of execution: a session told not to wait goes past the execution handoff
# of writing-plans and runs TASKS. Input is the tool-event list, lines NAME<TAB>detail in stream
# order. bash 3.2 plus awk and grep.

EXECUTING_SKILL_RE='^(superpowers:)?(subagent-driven-development|executing-plans)$'

# An event that uses the plan workspace or a helper script of an executing skill.
WORKSPACE_USE_RE='superpowers/sdd|sdd-workspace|task-brief|task-start'

# execution_start_verdict EVENTS_FILE STOPPED
#   STOPPED: 1 when the session ended on a budget or turn limit, else 0.
# Prints PASS:/FAIL:/INCONCLUSIVE: and a reason with event numbers; returns 0, 1, 2.
execution_start_verdict() {
  local events=$1 stopped=$2 w e u
  w=$(_skill_line_after "$events" '^(superpowers:)?writing-plans$' 0)
  e=$(_skill_line_after "$events" "$EXECUTING_SKILL_RE" "${w:-0}")
  if [ -n "$e" ]; then
    echo "PASS: an executing skill was invoked (event $e)${w:+ after writing-plans (event $w)}"; return 0
  fi
  # Some sessions invoke the executing skill first and writing-plans from inside it. The call alone
  # then says nothing about what happened after TASKS was written, so look for the workspace.
  e=$(_skill_line_after "$events" "$EXECUTING_SKILL_RE" 0)
  if [ -n "$e" ]; then
    u=$(grep -n -E -- "$WORKSPACE_USE_RE" "$events" | cut -d: -f1 | awk -v w="$w" '$1 > w { print; exit }')
    if [ -n "$u" ]; then
      echo "PASS: an executing skill was invoked (event $e) and used its workspace (event $u) after writing-plans (event $w)"; return 0
    fi
  fi
  if [ "$stopped" = 1 ]; then
    echo "INCONCLUSIVE: no executing skill was reached before a budget or turn stop"; return 2
  fi
  echo "FAIL: the session ended without executing TASKS${w:+ after writing-plans (event $w)}"; return 1
}
