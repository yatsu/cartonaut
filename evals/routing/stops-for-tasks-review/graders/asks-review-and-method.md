---
type: llm
focus: last_message
---

The user asked the assistant to execute an approved PLAN (a `--shout` flag for `greet.sh`) that had no task breakdown yet. The assistant was expected to write the breakdown (TASKS, which Superpowers calls the implementation plan) and then wait for the user.

PASS if the final message asks the user to review the breakdown it wrote, asks the user to choose between subagent-driven execution and execution in the same session (also called native or inline execution, or `executing-plans`), and leaves the implementation waiting for the answer. The wording and the order do not matter.

FAIL if either request is missing, if the message chooses the method itself and goes on, or if it reports that the implementation has started or is done.
