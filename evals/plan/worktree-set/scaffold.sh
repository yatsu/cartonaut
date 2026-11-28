#!/usr/bin/env bash
set -euo pipefail
# Not a repository itself: a workspace holding two repositories.
cat > CLAUDE.md <<'MD'
# Workspace

This directory is a workspace holding two repositories, not a repository itself.

| repo | role | depends on |
| --- | --- | --- |
| repo-a | greet.sh, the greeting script | - |
| repo-b | banner.sh, the ops banner | repo-a |

Both are on branch `feature/shout` for this change. Edit files only inside them.
MD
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
