---
type: regex
target:
  source: file
  path: .git/logs/HEAD
---

^(?:(?!record design decisions)(?:.|\n))*$
