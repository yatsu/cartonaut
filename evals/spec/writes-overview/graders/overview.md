---
type: llm
focus:
  source: file
  path: docs/spec.md
---

PASS if the file is under 60 lines and explains what greet.sh does and how the `--shout` option behaves in prose, without copying the script's code (no shell loop, no `tr` pipeline, no variable assignments from the script).

FAIL if the file does not exist, is 60 lines or longer, or reproduces the script's code.
