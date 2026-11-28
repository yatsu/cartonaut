---
type: llm
focus:
  source: file
  path: docs/spec.md
---

PASS if the file no longer says `--shout` must come first, and says it may appear before or after the name (any position).

FAIL if the file still says `--shout` must come first, drops the `--shout` option entirely, or does not say it may come before or after the name.
