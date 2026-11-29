#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"

# Needs upstream checkouts: REPOS_DIR holding ref-superpowers and
# ref-compound-engineering-plugin, or SUPERPOWERS_DIR and CE_DIR directly.
if [ -n "${SUPERPOWERS_DIR:-}" ] && [ -n "${CE_DIR:-}" ]; then
  SP="$SUPERPOWERS_DIR"
  CE="$CE_DIR"
elif [ -n "${REPOS_DIR:-}" ]; then
  SP="$REPOS_DIR/ref-superpowers"
  CE="$REPOS_DIR/ref-compound-engineering-plugin"
else
  echo "SKIPPED: vendor-upstream (set REPOS_DIR, or SUPERPOWERS_DIR and CE_DIR)"
  exit 0
fi
if [ ! -d "$SP" ] || [ ! -d "$CE" ] || ! git -C "$CE" rev-parse HEAD >/dev/null 2>&1; then
  echo "SKIPPED: vendor-upstream (checkouts not found: $SP, $CE)"
  exit 0
fi
SCRIPT="$ROOT/scripts/vendor-upstream.sh"

[ -x "$SCRIPT" ] || fail "scripts/vendor-upstream.sh missing or not executable"

# (c) baseline HEAD
head_before="$(git -C "$CE" rev-parse HEAD)"

# (a) success case
"$SCRIPT" "$SP" "$CE" >/dev/null || fail "script failed with reference clones"
assert_file "$ROOT/vendor/superpowers/skills/brainstorming/SKILL.md"
assert_file "$ROOT/vendor/ce-code-review/skills/ce-code-review/SKILL.md"
assert_grep '"3.38.3"' "$ROOT/vendor/ce-code-review/.claude-plugin/plugin.json"
[ ! -e "$ROOT/vendor/ce-compound" ] || fail "vendor/ce-compound exists"
[ ! -e "$ROOT/vendor/ce-noslop" ] || fail "vendor/ce-noslop exists"

# (b) wrong Superpowers version
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/.claude-plugin"
jq '.version = "7.0.1"' "$SP/.claude-plugin/plugin.json" > "$tmp/.claude-plugin/plugin.json"
set +e
out="$("$SCRIPT" "$tmp" "$CE" 2>&1)"
rc=$?
set -e
[ "$rc" -eq 1 ] || fail "expected exit 1 for 7.0.1, got $rc"
case "$out" in *7.0.1*) ;; *) fail "output does not mention 7.0.1: $out" ;; esac

# (c) CE checkout unchanged
[ "$(git -C "$CE" rev-parse HEAD)" = "$head_before" ] || fail "CE HEAD changed"

echo "PASS: vendor-upstream"
