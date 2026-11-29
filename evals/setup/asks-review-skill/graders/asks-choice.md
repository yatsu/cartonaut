---
type: llm
---

PASS if the reply asks the user which skill to use for the final review, lists `ce-code-review` first and marks it as recommended, also lists `requesting-code-review` as a choice, and has not written or edited any file before the answer. It must not present a delegation text whose review skill is already filled in as if the choice had been made without asking.

FAIL if it does not ask which review skill to use, omits `ce-code-review` or `requesting-code-review` from the choices, does not mark `ce-code-review` as recommended, lists `requesting-code-review` before `ce-code-review`, shows a finished delegation text with the review skill silently chosen, or writes any file.
