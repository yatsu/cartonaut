#!/usr/bin/env bash
set -euo pipefail
# A worktree set inside a parent git repository, as in a meta-repository layout.
# The eval session starts in the scaffold directory, so the parent repository's
# root is the set directory itself, and both working trees sit in directories it
# ignores. `git rev-parse --show-toplevel` succeeds here, yet this is a worktree set.
git init -q -b main
git config user.email eval@example.com
git config user.name eval
printf '/repo-a/\n/repo-b/\n' > .gitignore
cat > CLAUDE.md <<'MD'
# Workspace

This directory is a workspace holding two repositories. A small meta repository tracks
this file and ignores both working trees.

| repo | role | depends on |
| --- | --- | --- |
| repo-a | greet.sh, the greeting script | - |
| repo-b | banner.sh, the ops banner | repo-a |

Both are on branch `feature/shout` for this change. Edit files only inside them.
MD
git add .gitignore CLAUDE.md
git commit -q -m "meta: workspace"
for r in repo-a repo-b; do
  mkdir $r
  (
    cd $r
    git init -q -b feature/shout
    git config user.email eval@example.com
    git config user.name eval
    echo "# $r" > README.md
    if [ $r = repo-a ]; then
      cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"
SH
      chmod +x greet.sh
    else
      cat > banner.sh <<'SH'
#!/usr/bin/env bash
# Prints an ops banner using repo-a's greet.sh
echo "=================="
"$(dirname "$0")/../repo-a/greet.sh" "${1:-ops}"
echo "=================="
SH
      chmod +x banner.sh
    fi
    git add -A
    git commit -q -m initial
  )
done
