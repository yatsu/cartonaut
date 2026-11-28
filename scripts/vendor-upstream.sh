#!/usr/bin/env bash
# Usage: vendor-upstream.sh SUPERPOWERS_DIR CE_DIR
# Writes vendor/ with Superpowers and three Compound Engineering skills.
set -euo pipefail

SP_VERSION="7.0.2"
CE_VERSION="3.38.3"
CE_TAG="compound-engineering-v${CE_VERSION}"
# The tag is lightweight and could be moved upstream; the commit it named when cartonaut was written is pinned here.
CE_SHA="fcb5e3adc1890db34f482f73e2449f3c57a2f423"
CE_SKILLS="ce-code-review ce-compound ce-noslop"

if [ "$#" -ne 2 ]; then
  echo "usage: $0 SUPERPOWERS_DIR CE_DIR" >&2
  exit 1
fi
SP_DIR="$1"
CE_DIR="$2"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sp_manifest="$SP_DIR/.claude-plugin/plugin.json"
if [ ! -f "$sp_manifest" ]; then
  echo "error: $sp_manifest not found" >&2
  exit 1
fi
sp_found="$(jq -r '.version // "none"' "$sp_manifest")"
if [ "$sp_found" != "$SP_VERSION" ]; then
  echo "error: Superpowers version is $sp_found, expected $SP_VERSION" >&2
  exit 1
fi

if ! git -C "$CE_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  echo "error: $CE_DIR is not a git repository" >&2
  exit 1
fi
if ! git -C "$CE_DIR" rev-parse -q --verify "refs/tags/$CE_TAG" >/dev/null; then
  echo "error: tag $CE_TAG not found in $CE_DIR" >&2
  exit 1
fi
found_sha=$(git -C "$CE_DIR" rev-parse "$CE_TAG^{commit}")
if [ "$found_sha" != "$CE_SHA" ]; then
  echo "error: tag $CE_TAG in $CE_DIR points at $found_sha, expected $CE_SHA" >&2
  exit 1
fi

rm -rf "$ROOT/vendor"
mkdir -p "$ROOT/vendor/superpowers"
(cd "$SP_DIR" && tar --exclude=.git -cf - .) | tar -xf - -C "$ROOT/vendor/superpowers"

for skill in $CE_SKILLS; do
  dest="$ROOT/vendor/$skill"
  mkdir -p "$dest/.claude-plugin"
  git -C "$CE_DIR" archive "$CE_SHA" "skills/$skill" | tar -x -C "$dest"
  jq -n --arg n "$skill" --arg v "$CE_VERSION" '{name: $n, version: $v}' > "$dest/.claude-plugin/plugin.json"
done

echo "vendored Superpowers $SP_VERSION and Compound Engineering $CE_VERSION into $ROOT/vendor"
