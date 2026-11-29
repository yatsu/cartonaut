#!/usr/bin/env bash
# Every copy of skills/setup/references/delegation.md must match it exactly, with
# <review-skill> filled in by a real skill name (see render_delegation in tests/lib.sh):
# the append_system_prompt of each evals/**/prompt.md, this repository's AGENTS.md, and the AGENTS.md heredoc
# text in evals/setup/agents-md-only/scaffold.sh and
# evals/setup/both-files-no-import/scaffold.sh and evals/setup/existing-section-missing-skill/scaffold.sh. history.jsonl files are skipped.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC="$ROOT/skills/setup/references/delegation.md"
. "$ROOT/tests/lib.sh"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/delegation-copies.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
status=0
# Text of the template line before <review-skill> (up to the opening backtick of the skill name).
PREFIX=$(awk '{ i = index($0, "<review-skill>"); if (i) { print substr($0, 1, i - 2); exit } }' "$SRC")

[ -f "$SRC" ] || { echo "FAIL: missing $SRC" >&2; exit 1; }

check() { # file extracted-copy
  # The copy must name a real review skill on the line that holds the placeholder in the template.
  local name
  name=$(awk -v pre="$PREFIX" '
    index($0, pre) > 0 { rest = substr($0, index($0, pre) + length(pre)); if (match(rest, /^`[a-z0-9:-]+`/)) print substr(rest, 2, RLENGTH - 2); exit }
  ' "$2")
  if [ -z "$name" ]; then
    echo "FAIL: no review skill name in the review clause: $1" >&2
    status=1
    return
  fi
  render_delegation "$name" > "$TMP/expected" || { status=1; return; }
  if diff -u "$TMP/expected" "$2" > "$TMP/diff" 2>&1; then
    echo "ok: $1"
  else
    echo "FAIL: delegation text differs: $1" >&2
    head -20 "$TMP/diff" >&2
    status=1
  fi
}

# Unindent the append_system_prompt block scalar of a prompt.md frontmatter.
extract_prompt() {
  awk '
    NR == 1 && $0 == "---" { fm = 1; next }
    fm && $0 == "---" { exit }
    !fm { next }
    inblock {
      if ($0 == "") { buf = buf "\n"; next }
      if (match($0, /^ +/)) {
        if (indent == 0) indent = RLENGTH
        if (RLENGTH >= indent) { printf "%s", buf; buf = ""; print substr($0, indent + 1); next }
      }
      exit
    }
    /^append_system_prompt:/ { inblock = 1; indent = 0 }
  ' "$1"
}

count=0
while IFS= read -r f; do
  grep -q '^append_system_prompt:' "$f" || continue
  extract_prompt "$f" > "$TMP/copy"
  check "${f#$ROOT/}" "$TMP/copy"
  count=$((count + 1))
done <<LIST
$(find "$ROOT/evals" -name prompt.md -not -path '*/results/*' | sort)
LIST

# AGENTS.md heredocs in the setup scaffolds: take the text from the "## cartonaut" heading.
for SCAF in "$ROOT/evals/setup/agents-md-only/scaffold.sh" "$ROOT/evals/setup/both-files-no-import/scaffold.sh" "$ROOT/evals/setup/existing-section-missing-skill/scaffold.sh"; do
  [ -f "$SCAF" ] || { echo "FAIL: missing ${SCAF#$ROOT/}" >&2; status=1; continue; }
  awk '
    /^cat > AGENTS.md <<.MD.$/ { on = 1; next }
    on && $0 == "MD" { exit }
    on && /^## cartonaut$/ { go = 1 }
    on && go { print }
  ' "$SCAF" > "$TMP/copy"
  check "${SCAF#$ROOT/}" "$TMP/copy"
  count=$((count + 1))
done

# This repository's own AGENTS.md: the "## cartonaut" section runs to the end of the file.
AG="$ROOT/AGENTS.md"
if [ -f "$AG" ]; then
  awk '/^## cartonaut$/ { go = 1 } go { print }' "$AG" > "$TMP/copy"
  check "AGENTS.md" "$TMP/copy"
  count=$((count + 1))
else
  echo "FAIL: missing AGENTS.md" >&2; status=1
fi

# Self-check: a copy holding the raw template (placeholder unfilled) must FAIL.
cp "$SRC" "$TMP/raw"
if ( status=0; check "self-check raw template" "$TMP/raw"; exit "$status" ) >/dev/null 2>&1; then
  echo "FAIL: self-check: a raw-template copy was accepted" >&2
  status=1
fi

[ "$count" -ge 2 ] || { echo "FAIL: found too few copies ($count)" >&2; status=1; }
[ "$status" -eq 0 ] && echo "PASS: $count copies match"
exit "$status"
