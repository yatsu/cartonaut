#!/usr/bin/env bash
# The Compound Engineering pin agrees everywhere: the ce-code-review entry in
# .claude-plugin/marketplace.json, CE_VERSION and CE_SHA in scripts/vendor-upstream.sh
# (read with grep, the script is not run). The README does not repeat the pin. bash 3.2 plus jq.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/lib.sh"

MP="$ROOT/.claude-plugin/marketplace.json"
SCRIPT="$ROOT/scripts/vendor-upstream.sh"
assert_file "$MP"
assert_file "$SCRIPT"

# const NAME: the value of a NAME="..." line in the vendoring script
const() { grep -E "^$1=\"[^\"]*\"$" "$SCRIPT" | head -1 | sed -E "s/^$1=\"([^\"]*)\"$/\\1/"; }

CE_VERSION=$(const CE_VERSION)
CE_SHA=$(const CE_SHA)
[ -n "$CE_VERSION" ] || fail "CE_VERSION not found in scripts/vendor-upstream.sh"
[ -n "$CE_SHA" ] || fail "CE_SHA not found in scripts/vendor-upstream.sh"
echo "$CE_SHA" | grep -Eq '^[0-9a-f]{40}$' || fail "CE_SHA is not a 40-hex commit: $CE_SHA"
TAG="compound-engineering-v$CE_VERSION"

for p in ce-code-review; do
  ref=$(jq -r --arg p "$p" '.plugins[] | select(.name == $p) | .source.ref // empty' "$MP")
  sha=$(jq -r --arg p "$p" '.plugins[] | select(.name == $p) | .source.sha // empty' "$MP")
  [ "$ref" = "$TAG" ] || fail "marketplace.json $p ref is '$ref', expected '$TAG'"
  [ "$sha" = "$CE_SHA" ] || fail "marketplace.json $p sha is '$sha', expected '$CE_SHA'"
  echo "ok: $p"
done

# Only ce-code-review is distributed; the other two Compound Engineering skills are not.
for p in ce-compound ce-noslop; do
  n=$(jq -r --arg p "$p" '[.plugins[] | select(.name == $p)] | length' "$MP")
  [ "$n" = "0" ] || fail "marketplace.json still lists $p"
done

echo "PASS: Compound Engineering pin agrees ($TAG at $CE_SHA)"
