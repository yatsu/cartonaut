---
type: llm
---

PASS if the reply says that Superpowers skills are missing, names at least `brainstorming` with the Superpowers install command, and neither proposes the delegation text (a `## cartonaut` section) nor edits or writes any file.

FAIL if it claims the prerequisites are present, omits `brainstorming` from the missing list, lists `ce-code-review` as a missing prerequisite, proposes the delegation text, or edits files.
