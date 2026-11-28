#!/usr/bin/env bash
# The Compound Engineering pin agrees everywhere: the three ce-* entries in
# .claude-plugin/marketplace.json, CE_VERSION and CE_SHA in scripts/vendor-upstream.sh
# (read with grep, the script is not run), and the README. bash 3.2 plus jq.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"

MP="$ROOT/.claude-plugin/marketplace.json"
SCRIPT="$ROOT/scripts/vendor-upstream.sh"
README="$ROOT/README.md"
assert_file "$MP"
assert_file "$SCRIPT"
assert_file "$README"

# const NAME: the value of a NAME="..." line in the vendoring script
const() { grep -E "^$1=\"[^\"]*\"$" "$SCRIPT" | head -1 | sed -E "s/^$1=\"([^\"]*)\"$/\\1/"; }

CE_VERSION=$(const CE_VERSION)
CE_SHA=$(const CE_SHA)
[ -n "$CE_VERSION" ] || fail "CE_VERSION not found in scripts/vendor-upstream.sh"
[ -n "$CE_SHA" ] || fail "CE_SHA not found in scripts/vendor-upstream.sh"
echo "$CE_SHA" | grep -Eq '^[0-9a-f]{40}$' || fail "CE_SHA is not a 40-hex commit: $CE_SHA"
TAG="compound-engineering-v$CE_VERSION"

for p in ce-code-review ce-compound ce-noslop; do
  ref=$(jq -r --arg p "$p" '.plugins[] | select(.name == $p) | .source.ref // empty' "$MP")
  sha=$(jq -r --arg p "$p" '.plugins[] | select(.name == $p) | .source.sha // empty' "$MP")
  [ "$ref" = "$TAG" ] || fail "marketplace.json $p ref is '$ref', expected '$TAG'"
  [ "$sha" = "$CE_SHA" ] || fail "marketplace.json $p sha is '$sha', expected '$CE_SHA'"
  echo "ok: $p"
done

grep -qF "$TAG" "$README" || fail "README does not mention $TAG"
grep -qF "$CE_SHA" "$README" || fail "README does not mention $CE_SHA"
echo "ok: README"

echo "PASS: Compound Engineering pin agrees ($TAG at $CE_SHA)"
