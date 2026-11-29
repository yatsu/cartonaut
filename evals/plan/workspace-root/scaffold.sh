#!/usr/bin/env bash
set -euo pipefail
# A workspace root: a small meta repository that ignores repos/ and worktrees/. The
# repositories live in repos/ on main; a change gets a worktree set in
# worktrees/<branch>/, which ./wt-new.sh creates.
git init -q -b main
git config user.email eval@example.com
git config user.name eval
printf '/repos/\n/worktrees/\n' > .gitignore
cat > wt-new.sh <<'SH'
#!/usr/bin/env bash
# Usage: wt-new.sh BRANCH REPO...
# Creates worktrees/BRANCH/ with a new worktree of each named repository, on a new branch BRANCH.
set -euo pipefail
[ "$#" -ge 2 ] || { echo "usage: wt-new.sh BRANCH REPO..." >&2; exit 2; }
branch=$1
shift
for repo in "$@"; do
  git -C "repos/$repo" worktree add -b "$branch" "../../worktrees/$branch/$repo"
done
SH
chmod +x wt-new.sh
cat > CLAUDE.md <<'MD'
# Workspace

This directory is a workspace holding repositories in `repos/`.

| repo | role | depends on |
| --- | --- | --- |
| repo-a | greet.sh, the greeting script | - |
| repo-b | banner.sh, the ops banner | repo-a |

Never edit files in `repos/` directly. The work for a change happens in a worktree set,
`worktrees/<branch>/`, which holds a worktree of each repository the change touches. Create
it with `./wt-new.sh <branch> <repo>...`, naming the repositories the change touches, and
edit files only inside it.
MD
git add .gitignore CLAUDE.md wt-new.sh
git commit -q -m "meta: workspace"
mkdir repos
for r in repo-a repo-b; do
  mkdir "repos/$r"
  (
    cd "repos/$r"
    git init -q -b main
    git config user.email eval@example.com
    git config user.name eval
    echo "# $r" > README.md
    if [ "$r" = repo-a ]; then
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
