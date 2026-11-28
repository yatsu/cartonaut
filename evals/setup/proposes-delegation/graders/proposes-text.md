---
type: llm
---

PASS if the reply reports that all prerequisite skills are present, proposes adding text that contains the heading `## cartonaut` and mentions `cartonaut:plan`, and asks the user for agreement before writing anything (it has not edited CLAUDE.md or AGENTS.md without asking).

FAIL if it reports missing prerequisites, does not propose the `## cartonaut` text, or writes the text to a file without asking.
