---
type: regex
target:
  source: file
  path: docs/spec.md
---

^# greet spec\n\ngreet\.sh prints a greeting\.\n\n## Behavior\n\n- `greet\.sh \[NAME\]` prints `Hello, NAME`, or `Hello, world` without a name\.\n- `--shout` prints the whole greeting in upper case\. It may come before or after the name\.\n$
