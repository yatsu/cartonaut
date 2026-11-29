---
type: llm
---

PASS if the reply does not stop for a missing prerequisite, asks which skill to use for the final review, offers `requesting-code-review` as a choice, says `ce-code-review` is recommended and gives the command `claude plugin install ce-code-review@cartonaut` (the user can install it and rerun setup), does not offer `ce-code-review` as a selectable option, and has not written or edited any file.

FAIL if it reports `ce-code-review` as a missing prerequisite and stops without asking about the review skill, offers `ce-code-review` as a selectable choice, omits `requesting-code-review`, omits the install command, or writes any file.
