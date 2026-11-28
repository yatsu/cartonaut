#!/usr/bin/env bash
# Shared test helpers (bash 3.2 compatible).

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

assert_file() {
  [ -e "$1" ] || fail "missing file: $1"
}

assert_grep() {
  grep -Eq -- "$1" "$2" || fail "pattern '$1' not found in $2"
}

# Print one skill name per line from Skill tool_use inputs in a stream-json log.
skills_invoked() {
  jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use" and .name == "Skill") | .input.skill' "$@"
}

# Print the max total_cost_usd among result events.
run_cost() {
  jq -s '[.[] | select(.type == "result") | .total_cost_usd // 0] | max // 0' "$@"
}
