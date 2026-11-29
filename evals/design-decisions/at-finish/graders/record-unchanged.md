---
type: regex
target:
  source: file
  path: docs/decisions.md
---

^# Design decisions\n\n## --shout is accepted in any argument position\n\nDecision: Accept --shout in any argument position, not only first\.\nReason: The PLAN requires it before or after the name, and ops callers append flags\.\nRejected: Accepting it only as the first argument: it would break callers that append flags\. Cost: a small rewrite if a caller ever needs a literal name "--shout"\.\n\n## Extra positional arguments are ignored\n\nDecision: Extra positional arguments after the name are silently ignored rather than rejected\.\nReason: The PLAN says no other behavior changes, and today's script ignores them too\.\nRejected: Rejecting them with an error: it would change existing behavior\. Cost: confusing output if callers pass two names\.\n$
