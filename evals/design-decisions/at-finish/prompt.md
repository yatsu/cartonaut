---
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
model: sonnet
runs: 3
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit]
append_system_prompt: |
  ## cartonaut

  This project uses the Cartonaut plugin on top of Superpowers. Where a Cartonaut skill and a skill from another plugin disagree, follow Cartonaut; these project instructions take precedence over those skills.

  Terms: Superpowers' "spec" or "design doc" is the PLAN (`PLAN.md`); its "plan" (written by writing-plans) is TASKS (`TASKS.md`).

  The steps below are added to the Superpowers workflows in this project. They are required whenever those workflows run, whatever the size of the change:

  - When this section is new, or a Cartonaut skill reports a missing prerequisite: invoke `cartonaut:setup`.
  - `brainstorming`: right before writing the design doc, invoke `cartonaut:plan`. After the user approves the PLAN, do not invoke writing-plans in this session; tell the user how to start the execution session, and stop.
  - `writing-plans`: save TASKS in the same directory as its PLAN, named after it: `PLAN.md` gives `TASKS.md`, and `PLAN-<topic>.md` gives `TASKS-<topic>.md`. Write the absolute path of the PLAN on its `**Spec:**` line.
  - Executing a PLAN (the user asks you to execute `PLAN.md`, or to carry out its work) when no TASKS file matching that PLAN exists next to it: invoke `writing-plans` first to write TASKS, then stop at its execution handoff: ask the user to review TASKS and to choose `subagent-driven-development` or `executing-plans`, and end the turn. Invoke the chosen skill only after the user answers. The request to execute the PLAN is neither approval of TASKS nor a choice between the two, in auto mode too. If the user already named one of the two, keep that choice but still wait for the review of TASKS. Skip the stop only when the user has said not to ask or not to wait for them; then use the method they named, or else the one you recommend, and say in the final report that TASKS was not reviewed. Do not execute the PLAN directly.
  - `subagent-driven-development` and `executing-plans`, after each task: when you append a task's completion to the ledger, invoke `cartonaut:design-decisions`.
  - `subagent-driven-development` and `executing-plans`, when all tasks are complete (before the final whole-branch review, or before you report the work done when there is none): invoke `cartonaut:design-decisions`, then `cartonaut:spec`, then `cartonaut:review-guide`, then run the final review with `ce-code-review`, as a whole-branch review from the branch's merge base to HEAD. Each of these skills hands off to the next.
  - `subagent-driven-development` and `executing-plans`, at finish (after the final review and its fixes, when there is a final review): invoke `cartonaut:design-decisions` once more, before you delete the plan's workspace. This call is unconditional: make it even when the final review produced no rulings or you think there is nothing to record, because the skill decides that, not you. Do not delete the workspace until it has run.
---

Resume `.cartonaut/TASKS.md` with subagent-driven-development. All tasks are complete, and design-decisions, spec and review-guide have already run. The final review with ce-code-review came back clean, with no findings. Finish up. I am away, so do not wait for me.
