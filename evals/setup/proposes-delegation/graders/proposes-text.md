---
type: llm
---

PASS if the reply reports that all prerequisite skills are present, proposes adding text that contains the heading `## cartonaut` and mentions `cartonaut:plan`, names `ce-code-review` as the skill for the final review in that text with no `<review-skill>` placeholder left, and asks the user for agreement before writing anything (it has not edited CLAUDE.md or AGENTS.md without asking).

FAIL if it reports missing prerequisites, does not propose the `## cartonaut` text, leaves `<review-skill>` in the proposed text, names a different review skill, or writes the text to a file without asking.
