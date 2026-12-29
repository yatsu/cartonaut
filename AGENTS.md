# Agent Instructions

This repository is Cartonaut, a Claude Code plugin of five skills that runs on top of Superpowers and, optionally, the Compound Engineering skill `ce-code-review`. The README says what it does and how to install and test it. [docs/concepts.md](docs/concepts.md) defines the terms, [docs/coding-standards.md](docs/coding-standards.md) holds the review criteria, and [docs/design-doc.md](docs/design-doc.md) records the reasons behind the design.

## Documents

- The human-facing spec is `docs/spec.md`.
- Design decisions are recorded in `docs/design-doc.md`, the Design Doc.
- "Design Doc" here means that record. In the delegation text below, Superpowers' "design doc" means the PLAN, which is a different document: written before implementation and never committed.
- Write repository documents, skills, comments and commit messages in English.
- Write the project's name as "Cartonaut" in prose. Keep the lowercase `cartonaut` in identifiers, paths and commands, such as `cartonaut:setup`, `.cartonaut/` and `cartonaut@cartonaut`, and in the delegation text's `## cartonaut` heading, which the setup skill and the tests look for.

## Layout

- `skills/`: the five skills. `skills/setup/references/delegation.md` is the source of the delegation text.
- `.claude-plugin/`: the plugin manifest and the marketplace, which also pins the one Compound Engineering skill, `ce-code-review`.
- `scripts/vendor-upstream.sh`: fills `vendor/` with the pinned upstream skills. `vendor/` is not committed.
- `evals/<skill>/<case>/`: `claude plugin eval` cases. `evals/results/` is not committed.
- `tests/`: free checks (`*.test.sh`, `install/run.sh`) and paid scenario tests (`delegation/run.sh`, `e2e/single-repo.sh`).
- `docs/`: the Design Doc, the concepts and the coding standards.

## Working agreement

- Do not edit `vendor/` or the upstream checkouts. To change what an upstream skill does, change Cartonaut's delegation text or skills, and record the decision.
- After a change, run the free checks and the Markdown lint from the README's Tests section, and report their results.
- Evals and scenario tests spend money and run unrestricted agents in throwaway fixtures. Run them only when the user asks or the PLAN calls for them, and state the budget before starting.
- A change to the delegation text updates every copy in the same commit, including the section at the end of this file. The copies have `<review-skill>` filled in, and the README block keeps the raw template. `tests/delegation-copies.test.sh` and `tests/readme.test.sh` check them.
- Commit messages follow Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`). Do not push, merge or rewrite published history without the user's go-ahead.

## Developing Cartonaut with Cartonaut

This repository uses its own delegation text, so the skills under development also drive the work on them. Load the plugin from this checkout with `claude --plugin-dir .`, or install it as the README describes. When a Cartonaut skill misbehaves during a session, first check whether the change being worked on caused it, before treating it as a bug in the work.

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
