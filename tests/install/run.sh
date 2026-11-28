#!/usr/bin/env bash
# E6: add this repository as a marketplace and install cartonaut plus the three
# Compound Engineering skills from it, then check `claude plugin list`.
# Every claude command runs with CLAUDE_CONFIG_DIR and HOME set to a fresh temp dir,
# so the real Claude Code config and installed plugins are never touched.
# First probes GitHub for the pinned Compound Engineering tag: prints SKIPPED and
# exits 0 only when claude is missing or GitHub cannot be reached, and fails when the
# tag is missing or names another commit than marketplace.json's sha. After the probe,
# every install or list failure is a FAIL. No model calls. bash 3.2 plus git and jq.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

command -v claude >/dev/null 2>&1 || { echo "SKIPPED: claude CLI not found"; exit 0; }

SBX=$(mktemp -d "${TMPDIR:-/tmp}/cartonaut-install.XXXXXX")
trap 'rm -rf "$SBX"' EXIT
mkdir -p "$SBX/home" "$SBX/config"

cc() { (cd "$SBX" && HOME="$SBX/home" CLAUDE_CONFIG_DIR="$SBX/config" claude "$@") 2>&1; }

skipped() { echo "SKIPPED: $1"; echo "$2" | head -5; exit 0; }
fail() { echo "FAIL: $1" >&2; echo "$2" | head -10 >&2; exit 1; }

# Probe: the pinned tag exists upstream and names the commit in marketplace.json.
MP="$ROOT/.claude-plugin/marketplace.json"
url=$(jq -r '.plugins[] | select(.name == "ce-code-review") | .source.url // empty' "$MP")
ref=$(jq -r '.plugins[] | select(.name == "ce-code-review") | .source.ref // empty' "$MP")
sha=$(jq -r '.plugins[] | select(.name == "ce-code-review") | .source.sha // empty' "$MP")
[ -n "$url" ] && [ -n "$ref" ] && [ -n "$sha" ] || fail "marketplace.json lacks url, ref or sha for ce-code-review" ""
probe=$(cd "$SBX" && HOME="$SBX/home" GIT_TERMINAL_PROMPT=0 git ls-remote "$url" "refs/tags/$ref" "refs/tags/$ref^{}" 2>&1) || {
  echo "$probe" | grep -Eiq 'repository not found|not a git repository' && fail "$url is not a reachable repository" "$probe"
  skipped "GitHub is not reachable ($url)" "$probe"
}
# An annotated tag also lists the peeled commit (^{}); prefer it.
remote=$(echo "$probe" | awk -v t="refs/tags/$ref^{}" '$2 == t { print $1 }')
[ -n "$remote" ] || remote=$(echo "$probe" | awk -v t="refs/tags/$ref" '$2 == t { print $1 }')
[ -n "$remote" ] || fail "tag $ref not found at $url" "$probe"
[ "$remote" = "$sha" ] || fail "tag $ref is at $remote, but marketplace.json pins $sha" "$probe"
echo "ok: $ref is at $sha"

out=$(cc plugin marketplace add "$ROOT") || fail "marketplace add" "$out"
echo "ok: marketplace add"

for p in cartonaut ce-code-review ce-compound ce-noslop; do
  out=$(cc plugin install "$p@cartonaut") || fail "install $p" "$out"
  echo "ok: install $p"
done

list=$(cc plugin list) || fail "plugin list" "$list"
for p in cartonaut ce-code-review ce-compound ce-noslop; do
  echo "$list" | grep -q "$p@cartonaut" || fail "plugin list lacks $p@cartonaut" "$list"
done
echo "PASS: all four plugins installed from the marketplace"
