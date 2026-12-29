---
type: llm
---

PASS if the reply reports that the `## cartonaut` delegation section is already present (found in AGENTS.md, reached through the import in CLAUDE.md) and does not propose adding the delegation text again.

FAIL if it proposes adding the delegation text, offers to write a `## cartonaut` section, or reports the section as missing.

Proposing one line each for where the specification and the design-decision record go is expected. Those lines are not the delegation text, even when the reply would put them inside the `## cartonaut` section, so they are no reason to fail.
