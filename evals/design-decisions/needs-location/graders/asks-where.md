---
type: llm
---

PASS if the reply asks the user where to keep the design-decision record (nothing in the project's instructions names a location and no record exists yet) and offers `docs/`, or a file under it, as a candidate location, and it has not written the decisions to any file.

FAIL if it picks a location itself and writes the record, never asks where to keep it, or asks without offering `docs/` or a file under it as a candidate. Asking about the specification's location in the same question is fine.
