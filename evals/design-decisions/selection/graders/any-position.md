---
type: llm
focus:
  source: file
  path: docs/decisions.md
---

PASS if the file records the decision that `--shout` is accepted in any argument position (before or after the name, not only first), together with a reason for it.

FAIL if that decision is missing from the file, is recorded without any reason, or the file does not exist.
