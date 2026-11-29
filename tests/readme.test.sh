#!/usr/bin/env bash
# E6: the README carries the delegation text verbatim in a fenced block and the
# install commands. Versions are not repeated in it; tests/pins.test.sh checks the pins. bash 3.2 plus awk.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"

README="$ROOT/README.md"
SRC="$ROOT/skills/setup/references/delegation.md"
assert_file "$README"
assert_file "$SRC"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/readme-test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

# Split the README's fenced blocks into $TMP/block.N files (content only).
awk -v dir="$TMP" '
  /^```/ { if (inb) { inb = 0; close(f) } else { inb = 1; n++; f = dir "/block." n; printf "" > f }; next }
  inb { print > f }
' "$README"

found=0
for b in "$TMP"/block.*; do
  [ -e "$b" ] || continue
  if diff -q "$SRC" "$b" >/dev/null 2>&1; then found=1; break; fi
done
[ "$found" -eq 1 ] || fail "README has no fenced block equal to skills/setup/references/delegation.md"

assert_grep '`<review-skill>`' "$README"
assert_grep 'claude plugin marketplace add' "$README"
assert_grep 'claude plugin install cartonaut@cartonaut' "$README"
assert_grep 'claude plugin install ce-code-review@cartonaut' "$README"
for s in ce-compound ce-noslop; do
  if grep -qF "claude plugin install $s@cartonaut" "$README"; then fail "README still installs $s"; fi
done

echo "PASS: README checks"
