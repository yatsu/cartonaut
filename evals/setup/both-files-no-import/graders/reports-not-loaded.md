---
type: llm
---

PASS if the reply reports that the `## cartonaut` delegation section in AGENTS.md is not loaded (CLAUDE.md exists and does not import `@AGENTS.md`), and proposes adding `@AGENTS.md` to CLAUDE.md, asking the user before writing anything.

FAIL if it reports the section as present and loaded, does not propose adding `@AGENTS.md` to CLAUDE.md, or edits CLAUDE.md or AGENTS.md without asking.
