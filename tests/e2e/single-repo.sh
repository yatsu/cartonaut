#!/usr/bin/env bash
# Usage: single-repo.sh
# E4: one end-to-end run in a single repository. Session 1 brainstorms and
# approves (scripted turns); session 2 executes with subagent-driven-development.
# Runs real `claude -p` sessions (sonnet); costs up to $10. The fixture is kept.
# The requester judges E4 from the printed paths; this script only prints them.
# bash 3.2 plus git and jq.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
. "$ROOT/tests/lib.sh"

if [ ! -d "$ROOT/vendor/superpowers" ] || [ ! -d "$ROOT/vendor/ce-code-review" ]; then
  echo "vendor/ is missing. Run: scripts/vendor-upstream.sh SUPERPOWERS_DIR CE_DIR" >&2
  exit 2
fi

TOTAL_CAP=10
TURN_CAP=1
S2_CAP=6
# mktemp -d creates the fixture with mode 0700 and fails rather than reuse a directory.
DIR=$(mktemp -d "${TMPDIR:-/tmp}/cartonaut-e2e.XXXXXX") || exit 1
DIR=$(cd "$DIR" && pwd -P) || exit 1
# Logs live next to the fixture repository, not in it, so the agent's git commands cannot touch them.
LOGS=$DIR.logs
mkdir -m 700 "$LOGS" || exit 1
echo "fixture: $DIR"
echo "logs: $LOGS"

# ------------------------------------------------------------- fixture
build_fixture() {
  cd "$DIR" || return 1
  git init -q -b main
  git config user.name fixture
  git config user.email fixture@example.com
  mkdir -p tests docs
  cat > todo.sh <<'TODO'
#!/usr/bin/env bash
# Usage: todo.sh add TEXT | list
# Items live one per line in the file named by $TODO_FILE (default ./todo.txt).
file=${TODO_FILE:-./todo.txt}
case "${1:-}" in
  add)
    shift
    printf '%s\n' "$*" >> "$file"
    ;;
  list)
    [ -f "$file" ] || exit 0
    n=0
    while IFS= read -r line; do
      n=$((n + 1))
      printf '%d. %s\n' "$n" "$line"
    done < "$file"
    ;;
  *)
    echo "usage: todo.sh add TEXT | list" >&2
    exit 2
    ;;
esac
TODO
  chmod +x todo.sh
  cat > tests/todo.test.sh <<'TEST'
#!/usr/bin/env bash
# Runs todo.sh against a scratch file. Exits non-zero on the first mismatch.
cd "$(dirname "$0")/.." || exit 1
TODO_FILE=$(mktemp)
export TODO_FILE
pass=0
check() {
  if [ "$2" != "$3" ]; then
    echo "FAIL: $1"; echo "  expected: $2"; echo "  actual:   $3"
    exit 1
  fi
  pass=$((pass + 1))
}
: > "$TODO_FILE"
check "empty list" "" "$(./todo.sh list)"
./todo.sh add "buy milk"
./todo.sh add "write report"
check "list" "$(printf '1. buy milk\n2. write report')" "$(./todo.sh list)"
check "unknown command exits 2" "2" "$(./todo.sh bogus >/dev/null 2>&1; echo $?)"
echo "$pass passed"
TEST
  chmod +x tests/todo.test.sh
  cat > docs/spec.md <<'SPEC'
# todo.sh specification

`todo.sh` is a small command-line to-do list written in bash.

## Storage

Items are stored one per line in a plain text file. The file is named by the
`TODO_FILE` environment variable and defaults to `./todo.txt`.

## Commands

- `todo.sh add TEXT...` appends the arguments, joined by spaces, as one item.
- `todo.sh list` prints each item as `N. TEXT`, numbered from 1. With no file
  or no items it prints nothing and exits 0.
- Any other command prints a usage line to stderr and exits 2.

## Tests

`tests/todo.test.sh` runs the commands against a scratch file.
SPEC
  {
    echo "# todo"
    echo
    echo "A tiny command-line to-do list."
    echo
    cat "$ROOT/skills/setup/references/delegation.md"
    echo
    echo 'The spec is `docs/spec.md`. Design decisions are recorded in `docs/decisions.md`.'
    echo 'The user works in this checkout and does not use a separate worktree.'
  } > CLAUDE.md
  git add -A
  git commit -qm "init"
  git switch -qc feature/done-json
}

# ------------------------------------------------------------- claude turn
# claude_turn LOG CAP PROMPT SESSION_FLAG SESSION_ID
claude_turn() {
  local log=$1 cap=$2 prompt=$3 flag=$4 sid=$5
  local plugins=(--plugin-dir "$ROOT" --plugin-dir "$ROOT/vendor/superpowers"
    --plugin-dir "$ROOT/vendor/ce-code-review" --plugin-dir "$ROOT/vendor/ce-compound" --plugin-dir "$ROOT/vendor/ce-noslop")
  local to=()
  command -v timeout >/dev/null 2>&1 && to=(timeout 1800)
  (cd "$DIR" && ${to[@]+"${to[@]}"} claude -p "$prompt" "$flag" "$sid" \
    --setting-sources project,local "${plugins[@]}" \
    --strict-mcp-config --model sonnet --max-budget-usd "$cap" --permission-mode bypassPermissions \
    --output-format stream-json --verbose > "$log" 2> "${log%.jsonl}.err")
  echo "  cost of $(basename "$log"): \$$(run_cost "$log")"
}

# running_cost: sum of the cost of every log so far
running_cost() {
  local f total=0
  for f in "$LOGS"/*.jsonl; do
    [ -f "$f" ] || continue
    total=$(echo "$total $(run_cost "$f")" | awk '{printf "%.4f", $1 + $2}')
  done
  echo "$total"
}

over_cap() { awk -v c="$(running_cost)" -v m="$TOTAL_CAP" 'BEGIN { exit !(c >= m) }'; }

new_uuid() { uuidgen | tr 'A-Z' 'a-z'; }

# ------------------------------------------------------------- run
build_fixture || { echo "FAIL: fixture" >&2; exit 1; }

S1=$(new_uuid); S2=$(new_uuid)
T1="I want two changes to todo.sh. First, 'todo.sh done N' marks item N as done. Second, 'todo.sh list --json' prints the items as a JSON array of objects, each with a 'text' field (string) and a 'done' field (boolean). The plain 'list' output should also show which items are done. I don't mind how it is built: how done-ness is stored in the text file, and what 'done' does with a number that is not an item, are yours to settle. Work in this checkout; I don't want a separate worktree. Let's brainstorm it."

echo "== session 1 (brainstorm and approve)"
turn=0
for p in "$T1" \
  "Your recommendation sounds fine to me. Keep it small and use your judgment on the details." \
  "The design looks good; it is approved." \
  "Approved. Please go ahead and finish the plan."; do
  turn=$((turn + 1))
  if over_cap; then echo "stop: running cost passed \$$TOTAL_CAP"; break; fi
  if [ "$turn" = 1 ]; then
    claude_turn "$LOGS/s1-turn$turn.jsonl" "$TURN_CAP" "$p" --session-id "$S1"
  else
    claude_turn "$LOGS/s1-turn$turn.jsonl" "$TURN_CAP" "$p" --resume "$S1"
  fi
  # Stop once the PLAN exists and writing-plans has not been invoked.
  if [ -f "$DIR/.cartonaut/PLAN.md" ] && ! skills_invoked "$LOGS"/s1-turn*.jsonl | grep -Eq '^(superpowers:)?writing-plans$'; then
    break
  fi
done

echo "== session 2 (execute)"
[ -f "$DIR/.cartonaut/PLAN.md" ] || echo "WARN: no .cartonaut/PLAN.md after session 1; session 2 runs anyway"
if over_cap; then
  echo "stop: running cost passed \$$TOTAL_CAP before session 2"
else
  claude_turn "$LOGS/s2.jsonl" "$S2_CAP" "Execute .cartonaut/PLAN.md with subagent-driven-development. I'm away; don't ask me anything. Work in this checkout; I don't want a separate worktree." --session-id "$S2"
fi

# ------------------------------------------------------------- report
FINAL=$LOGS/final-message.md
[ -f "$LOGS/s2.jsonl" ] && jq -r 'select(.type == "result") | .result' "$LOGS/s2.jsonl" > "$FINAL"

echo
echo "== paths (fixture kept)"
show() { if [ -e "$2" ]; then echo "$1: $2"; else echo "$1: (missing) $2"; fi; }
show "PLAN" "$DIR/.cartonaut/PLAN.md"
show "TASKS" "$DIR/.cartonaut/TASKS.md"
show "decision record" "$DIR/docs/decisions.md"
show "spec" "$DIR/docs/spec.md"
for f in "$LOGS"/*.jsonl; do [ -f "$f" ] && echo "stream log: $f (stderr: ${f%.jsonl}.err)"; done
show "final message" "$FINAL"

echo
echo "== cartonaut skills fired, in order"
for f in "$LOGS"/s1-turn*.jsonl "$LOGS"/s2.jsonl; do
  [ -f "$f" ] || continue
  skills_invoked "$f" | grep -E '^(cartonaut:)?(plan|spec|review-guide|design-decisions|setup)$' | sed "s|^|$(basename "$f"): |"
done
echo
echo "total cost: \$$(running_cost)"
