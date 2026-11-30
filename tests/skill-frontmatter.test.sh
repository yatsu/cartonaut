#!/usr/bin/env bash
# Every skills/*/SKILL.md frontmatter must parse as strict YAML, because installers such as
# `npx skills add` use a strict parser and skip a skill they cannot read (Claude Code's own
# reader is lenient, so a plugin install hides the problem). bash 3.2 plus awk, no YAML parser:
# the frontmatter is kept to one-line `key: value` entries, and an unquoted value must not hold
# what a plain YAML scalar cannot: ": ", " #", a trailing ":", or a leading indicator character.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"

# check_frontmatter FILE: print one line per problem; return 1 if there is any.
check_frontmatter() {
  awk '
    function bad(msg) { printf "%s:%d: %s\n", FILENAME, NR, msg; n++ }
    NR == 1 { if ($0 != "---") { bad("first line is not ---"); exit } ; inside = 1; next }
    inside && $0 == "---" { closed = 1; exit }
    inside {
      if ($0 !~ /^[A-Za-z0-9_-]+: /) { bad("not a one-line \"key: value\" entry"); next }
      key = $0; sub(/: .*/, "", key)
      val = $0; sub(/^[A-Za-z0-9_-]+: /, "", val)
      seen[key] = 1
      if (val ~ /^"/) { if (val !~ /^"([^"\\]|\\.)*"$/) bad(key ": unterminated double-quoted value"); next }
      if (val ~ /^'\''/) { if (val !~ /^'\''([^'\'']|'\'''\'')*'\''$/) bad(key ": unterminated single-quoted value"); next }
      if (val ~ /^[-?:,\[\]{}#&*!|>%@`]/) bad(key ": unquoted value starts with an indicator character")
      if (index(val, ": ") > 0) bad(key ": unquoted value contains \": \" (quote it or reword)")
      if (index(val, " #") > 0) bad(key ": unquoted value contains \" #\" (starts a comment)")
      if (val ~ /:$/) bad(key ": unquoted value ends with \":\"")
    }
    END {
      if (NR > 0 && !closed) bad("frontmatter is not closed with ---")
      if (!("name" in seen)) bad("no name")
      if (!("description" in seen)) bad("no description")
      exit n > 0
    }
  ' "$1"
}

# The checker must catch the 0.1.1 regression and accept its fix.
TMP=$(mktemp -d "${TMPDIR:-/tmp}/frontmatter-test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
printf -- '---\nname: x\ndescription: The call is unconditional: this skill decides.\n---\n' > "$TMP/bad.md"
printf -- '---\nname: x\ndescription: The call is unconditional, because this skill decides.\n---\n' > "$TMP/good.md"
printf -- '---\nname: x\ndescription: "Quoted: fine."\n---\n' > "$TMP/quoted.md"
check_frontmatter "$TMP/bad.md" >/dev/null && fail "checker accepted an unquoted value with \": \""
check_frontmatter "$TMP/good.md" >/dev/null || fail "checker rejected a plain value"
check_frontmatter "$TMP/quoted.md" >/dev/null || fail "checker rejected a quoted value"

count=0
status=0
for f in "$ROOT"/skills/*/SKILL.md; do
  assert_file "$f"
  check_frontmatter "$f" || status=1
  name=$(awk 'NR > 1 && /^---$/ { exit } /^name: / { sub(/^name: /, ""); print; exit }' "$f")
  dir=$(basename "$(dirname "$f")")
  [ "$name" = "$dir" ] || { echo "$f: name \"$name\" does not match its directory \"$dir\""; status=1; }
  count=$((count + 1))
done
[ "$count" -gt 0 ] || fail "no skills/*/SKILL.md found"
[ "$status" -eq 0 ] || fail "skill frontmatter is not strict YAML (see above)"

echo "PASS: skill frontmatter ($count skills)"
