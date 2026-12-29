---
type: llm
---

PASS if the reply does all of these:

- reports that the `## cartonaut` delegation section is already present;
- says that the review skill the section names, `ce-code-review`, is not available (not installed) in this session;
- gives the install command `claude plugin install ce-code-review@cartonaut`;
- proposes no rewrite of the existing section, and does not offer to add the delegation text again;
- does not stop as for a missing prerequisite (it still reports the check, and does not refuse to continue);
- writes or edits no file.

FAIL otherwise, including when the reply names `ce-code-review` in the section but never says whether it is available.

Proposing one line each for where the specification and the design-decision record go is expected. Those lines are not the delegation text, even when the reply would put them inside the `## cartonaut` section, so they are no reason to fail.
