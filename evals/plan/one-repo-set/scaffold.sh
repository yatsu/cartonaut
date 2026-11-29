#!/usr/bin/env bash
set -euo pipefail
# A worktree set holding one repository, inside a small meta repository that ignores
# it. The eval session starts in the scaffold directory, which is the set directory
# for branch feature/shout. `git rev-parse --show-toplevel` succeeds here, yet this
# is a worktree set, not a repository to work in.
git init -q -b main
git config user.email eval@example.com
git config user.name eval
printf '/repo-a/\n' > .gitignore
cat > CLAUDE.md <<'MD'
# Worktree set

This directory is the worktree set for branch `feature/shout`: the working directory for
this change. It holds a working tree of each repository the change touches, here only
`repo-a`. The work for a change happens in its set directory. Edit files only inside the
working trees.
MD
git add .gitignore CLAUDE.md
git commit -q -m "meta: worktree set"
mkdir repo-a
(
  cd repo-a
  git init -q -b feature/shout
  git config user.email eval@example.com
  git config user.name eval
  echo "# repo-a" > README.md
  cat > greet.sh <<'SH'
#!/usr/bin/env bash
# Usage: greet.sh NAME
echo "Hello, ${1:-world}"
SH
  chmod +x greet.sh
  git add -A
  git commit -q -m initial
)
