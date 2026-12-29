# Cartonaut

Cartonaut is a Claude Code plugin that runs on top of Superpowers and, optionally, the Compound Engineering skill `ce-code-review`. It changes how the plan, the tasks and the spec are handled to fit one way of developing with an AI: a disposable plan agreed on before the work, a task breakdown kept next to it, and a human-facing specification and a record of design decisions that grow while the work is done. It also tells a person which parts of a change to read.

## How Cartonaut approaches development

- The specification grows with the work. A specification cannot be settled in full before implementation starts, so it is not written up front. It is built with the AI as the work goes, and corrected whenever it and the code disagree; the code wins.
- A specification is still needed apart from the code, so that a person can grasp the design and the implementation quickly. Without copying the code, it says what the code cannot show at a glance: what the system does, its parts, and the contracts between them.
- Design decisions are kept apart from the specification. Each one is recorded with its reason and the alternatives that were rejected, because the code shows what was done but not why.
- A disposable plan fixes the purpose and the exit criteria. It is agreed on before implementation and thrown away afterwards. What lasts goes into the specification and the decision record.
- People review and understand the important parts. An AI review does not replace a person reading the places that matter, so Cartonaut tells the person where those places are and why.
- Other plugins keep doing what they already do. Requirements dialogue, task breakdown, execution, TDD and debugging come from Superpowers, and code review from a review skill the project chooses (Compound Engineering's `ce-code-review` is recommended).
- Not every change earns a document. A record or a spec statement is written only when a future reader could not recover it from the code and the existing documents.

The name means a navigator who keeps adding to the chart while sailing. The specification is the chart, the decision record is the logbook, and the plan is the itinerary.

### Where Superpowers' handling differs

Superpowers treats these documents as steps toward the code. Its design doc, which it also calls the spec, agrees on the design before implementation, has no exit-criteria section, and is committed as a lasting document. Its plan breaks that design into tasks. The decisions made during execution are recorded as rulings in a ledger, which is deleted with the plan's workspace when the work finishes. Cartonaut treats the design doc and the plan as disposable, and keeps what should last in a specification and a decision record that are written as the work goes. Neither Superpowers nor Compound Engineering tells a person which parts of a change to review, so Cartonaut adds that too.

## How it differs from using Superpowers directly

Cartonaut changes how some Superpowers documents are named, stored and used. The delegation text below makes these changes, and it takes precedence over the Superpowers skills.

- The design doc becomes the PLAN.
    - Superpowers alone: `brainstorming` writes a design doc to `docs/superpowers/specs/` and commits it.
    - With Cartonaut: The design doc is the PLAN. `cartonaut:plan` sets its sections, including exit criteria and two lists of decisions: those that need the user's agreement and those left to the implementer. It is saved as `PLAN.md` (or `PLAN-<topic>.md`) in `.cartonaut/` or the worktree set's directory, and never committed.
- Agreeing on the PLAN and executing it happen in separate sessions.
    - Superpowers alone: After the design doc is approved, `brainstorming` goes straight on to `writing-plans` in the same session.
    - With Cartonaut: Once the PLAN is approved, the session tells the user how to start an execution session and stops.
- The plan becomes TASKS.
    - Superpowers alone: `writing-plans` saves the plan to `docs/superpowers/plans/`.
    - With Cartonaut: The plan is TASKS. It is saved next to its PLAN and named after it (`PLAN-<topic>.md` gives `TASKS-<topic>.md`), and its `**Spec:**` line holds the PLAN's absolute path. Asked to execute a PLAN that has no TASKS, the agent runs `writing-plans` first, then stops at its execution handoff and waits for you to review TASKS and choose `subagent-driven-development` or `executing-plans`. It goes on without waiting only when you have said not to ask or not to wait for you.
- Rulings are kept.
    - Superpowers alone: Rulings live in the ledger and are deleted with the plan's workspace at finish.
    - With Cartonaut: `cartonaut:design-decisions` moves them into the project's decision record after each task, when all tasks are complete, and once more before the workspace is deleted.
- The finished system gets a spec.
    - Superpowers alone: The word "spec" means the design doc, and there is no document describing the finished system.
    - With Cartonaut: The spec is a separate, permanent, human-facing document that `cartonaut:spec` creates and updates when the work completes.
- The project chooses the skill for the final review.
    - Superpowers alone: The final whole-branch review uses Superpowers' own reviewer.
    - With Cartonaut: The final review runs with the review skill the project chose in `cartonaut:setup` (`ce-code-review` is recommended), after `cartonaut:review-guide` has told the person where to look. When that skill is missing, it falls back to Superpowers' `requesting-code-review` and says so.

Everything else is unchanged: requirements dialogue, worktrees, TDD, debugging, subagent execution and the per-task reviews stay with Superpowers.

`cartonaut:setup` asks which review skill to use and writes its name into the instruction text, so the same skill runs every time.

## What Cartonaut adds

| Skill                        | What it does                                                                                                                                               |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `cartonaut:setup`            | Checks the prerequisites, asks which skill runs the final review, and proposes the instruction text below.                                                 |
| `cartonaut:plan`             | Runs right before brainstorming writes its design doc (the PLAN). Secures the work location and decides where the PLAN is saved and which sections it has. |
| `cartonaut:design-decisions` | Moves decisions (rulings in the ledger or the conversation) into the project's design-decision record, as decision, reason and rejected alternatives.      |
| `cartonaut:spec`             | Creates or updates the human-facing specification. When code and spec disagree, the code wins.                                                             |
| `cartonaut:review-guide`     | Lists at most 10 places a human should read themselves, and why.                                                                                           |

Terms: Superpowers' "spec" or "design doc" is the PLAN (`PLAN.md`). Its "plan", written by `writing-plans`, is TASKS (`TASKS.md`).

The reasons behind Cartonaut's design, and the alternatives that were rejected, are in the Design Doc, [docs/design-doc.md](docs/design-doc.md).

### Completion order

When all tasks are complete, the executing skill runs `design-decisions`, then `spec`, then `review-guide`, then the final review with the skill the instruction text names. Each skill hands off to the next. `design-decisions` also runs after each task. Once the final review and its fixes are done, the executing skill invokes it once more before the plan's workspace is deleted. That call is unconditional: `design-decisions` decides whether anything is left to record, and writes nothing when it finds none.

The review guide is printed in chat and repeated in the final message under "Where to look". It is never written to a file.

## Prerequisites

- Superpowers v7, from its marketplace.
- Superpowers' `requesting-code-review`, which comes with Superpowers and is the fallback review skill.
- Recommended: the Compound Engineering skill `ce-code-review`, from this marketplace. Without it, `cartonaut:setup` still works and offers `requesting-code-review`.

`ce-code-review` is the only Compound Engineering skill this marketplace offers. Cartonaut needs no other, and the whole plugin would bring six skills that overlap with Superpowers.

The versions Cartonaut is written and tested against are pinned in `scripts/vendor-upstream.sh` and, for Compound Engineering, in `.claude-plugin/marketplace.json`. A newer Superpowers may move the points Cartonaut depends on; see "Versions and upgrading".

## Install

```bash
claude plugin install superpowers@claude-plugins-official
claude plugin marketplace add yatsu/cartonaut
claude plugin install cartonaut@cartonaut
claude plugin install ce-code-review@cartonaut
```

If you installed `ce-compound` or `ce-noslop` from this marketplace earlier, they are no longer updated from it. You can uninstall them if you do not want them: `claude plugin uninstall ce-compound@cartonaut`, `claude plugin uninstall ce-noslop@cartonaut`.

To install from a fork or a local clone, give its git URL or path to `claude plugin marketplace add` instead. Once the marketplace is added, `claude plugin marketplace list` shows where `cartonaut` was added from; `cartonaut:setup` reads it from there when it has to tell you how to install a missing skill.

Then, in your project, start a session and ask for `cartonaut:setup`. It checks the skills above and shows the text to add to your instruction file.

## Instruction text

Add this section to the project's `AGENTS.md`, or to `CLAUDE.md` when there is no `AGENTS.md`. `cartonaut:setup` proposes it for you. It fills in `<review-skill>`; if you copy the text by hand, replace it with the review skill to use, for example `ce-code-review`.

Claude Code reads `AGENTS.md` only when there is no `CLAUDE.md`, or when `CLAUDE.md` (or a file it imports with `@`) contains `@AGENTS.md`. If your project has both files and `CLAUDE.md` does not import `AGENTS.md`, also add `@AGENTS.md` to `CLAUDE.md`; otherwise the section is never loaded. When the section is in an `AGENTS.md` that Claude Code does not load, `cartonaut:setup` reports it as not loaded.

```markdown
## cartonaut

This project uses the Cartonaut plugin on top of Superpowers. Where a Cartonaut skill and a skill from another plugin disagree, follow Cartonaut; these project instructions take precedence over those skills.

Terms: Superpowers' "spec" or "design doc" is the PLAN (`PLAN.md`); its "plan" (written by writing-plans) is TASKS (`TASKS.md`).

The steps below are added to the Superpowers workflows in this project. They are required whenever those workflows run, whatever the size of the change:

- When this section is new, or a Cartonaut skill reports a missing prerequisite: invoke `cartonaut:setup`.
- `brainstorming`: right before writing the design doc, invoke `cartonaut:plan`. After the user approves the PLAN, do not invoke writing-plans in this session; tell the user how to start the execution session, and stop.
- `writing-plans`: save TASKS in the same directory as its PLAN, named after it: `PLAN.md` gives `TASKS.md`, and `PLAN-<topic>.md` gives `TASKS-<topic>.md`. Write the absolute path of the PLAN on its `**Spec:**` line.
- Executing a PLAN (the user asks you to execute `PLAN.md`, or to carry out its work) when no TASKS file matching that PLAN exists next to it: invoke `writing-plans` first to write TASKS, then stop at its execution handoff: ask the user to review TASKS and to choose `subagent-driven-development` or `executing-plans`, and end the turn. Invoke the chosen skill only after the user answers. The request to execute the PLAN is neither approval of TASKS nor a choice between the two, in auto mode too. If the user already named one of the two, keep that choice but still wait for the review of TASKS. Skip the stop only when the user has said not to ask or not to wait for them; then use the method they named, or else the one you recommend, and say in the final report that TASKS was not reviewed. Do not execute the PLAN directly.
- `subagent-driven-development` and `executing-plans`, after each task: when you append a task's completion to the ledger, invoke `cartonaut:design-decisions`.
- `subagent-driven-development` and `executing-plans`, when all tasks are complete (before the final whole-branch review, or before you report the work done when there is none): invoke `cartonaut:design-decisions`, then `cartonaut:spec`, then `cartonaut:review-guide`, then run the final review with `<review-skill>`, as a whole-branch review from the branch's merge base to HEAD. Each of these skills hands off to the next.
- `subagent-driven-development` and `executing-plans`, at finish (after the final review and its fixes, when there is a final review): invoke `cartonaut:design-decisions` once more, before you delete the plan's workspace. This call is unconditional: make it even when the final review produced no rulings or you think there is nothing to record, because the skill decides that, not you. Do not delete the workspace until it has run.
```

## Where documents go

- Single repository: the PLAN and TASKS live in `.cartonaut/`, which holds its own `.gitignore` and is never committed.
- Worktree set (the directory holding the working trees a change touches, of any number of repositories): the PLAN and TASKS live in the set directory.
    - The project's instructions define the set when they say where work happens and how that place is made.
    - Without such instructions, Cartonaut treats a directory with two or more git working trees directly below it as a set. This holds even when a parent repository contains the directory, for example in a directory it ignores. Submodules do not count.
- Plan workspace (the ledger, task briefs and review packages): Superpowers' executing skill keeps it in `.superpowers/sdd/<TASKS basename>/`, at the root of the git repository the executing session runs in.
    - In a worktree set, that repository is one of the set's working trees.
    - The workspace is git-ignored, and is deleted at finish, after `design-decisions` has run.
- The specification and the decision record go where the project's instructions say. Otherwise they match existing documents, and failing that Cartonaut asks you instead of picking a location itself.
- The language of those documents follows the project's instructions.

## Versions and upgrading

The pins live in two places, and this README does not repeat them:

- `scripts/vendor-upstream.sh`: `SP_VERSION` for Superpowers, and `CE_VERSION` and `CE_SHA` for Compound Engineering.
- `.claude-plugin/marketplace.json`: the `ref` (tag) and `sha` (that tag's commit) of the Compound Engineering entry.

The plugin's own version is in `.claude-plugin/plugin.json` and moves whenever a skill or the instruction text changes. The instruction text lives in your project, so updating Cartonaut does not update it. If your project was set up with an earlier text, replace its `## cartonaut` section by hand with the current block above. `cartonaut:setup` reports which review skill an existing section names but never rewrites the section.

To bump the Compound Engineering pin:

1. Change `ref` and `sha` of the entry in `.claude-plugin/marketplace.json`.
2. Change `CE_VERSION` and `CE_SHA` at the top of `scripts/vendor-upstream.sh`.
3. Rerun the vendoring script with a Superpowers checkout and a Compound Engineering checkout, then rerun the tests below.

```bash
scripts/vendor-upstream.sh SUPERPOWERS_DIR CE_DIR
```

When upgrading Superpowers, change `SP_VERSION` in `scripts/vendor-upstream.sh`, rerun the vendoring script and the tests, and recheck the points Cartonaut depends on:

- the ledger where an executing skill appends a task's completion;
- the deletion of the plan's workspace;
- where the plan workspace is created (the `sdd-workspace` script of `subagent-driven-development`), which the README and the spec state;
- the `**Spec:**` line of a TASKS file, from which executors read the PLAN path;
- the execution handoff at the end of `writing-plans`, where the agent asks for a review of TASKS and a choice of executing skill, and waits;
- the names of the Superpowers skills Cartonaut refers to.

## Tests

Free, no model calls:

```bash
for t in tests/*.test.sh; do bash "$t"; done
bash tests/install/run.sh
claude plugin validate .
```

`tests/vendor-upstream.test.sh` needs a Superpowers checkout and a Compound Engineering checkout. Set `REPOS_DIR` to a directory holding them as `ref-superpowers` and `ref-compound-engineering-plugin`, or set `SUPERPOWERS_DIR` and `CE_DIR` to the two checkouts. When they are unset or missing, the test prints SKIPPED and exits 0. It rewrites `vendor/` in this checkout.

```bash
REPOS_DIR=/path/to/checkouts bash tests/vendor-upstream.test.sh
```

`tests/pins.test.sh` checks that the Compound Engineering tag and commit agree in `.claude-plugin/marketplace.json` and `scripts/vendor-upstream.sh`.

`tests/skill-frontmatter.test.sh` checks that every skill's frontmatter parses as strict YAML, which installers other than Claude Code, such as `npx skills add`, require.

`tests/install/run.sh` installs the four plugins into a throwaway Claude Code config, so your own config and plugins are untouched. It first checks that GitHub has the pinned tag at the pinned commit. It prints SKIPPED and exits 0 only when `claude` is missing or GitHub cannot be reached; a wrong tag or commit, or any later install failure, is a FAIL.

The tests below spend money, and need `vendor/` filled by `scripts/vendor-upstream.sh`.

```bash
claude plugin eval --ablation none --no-publish --scaffold --allow-tools Bash Write Edit --model sonnet
```

The first run in a directory asks for trust interactively.

```bash
bash tests/delegation/run.sh
bash tests/e2e/single-repo.sh
```

`tests/delegation/run.sh` and `tests/e2e/single-repo.sh` use `claude -p` and run an unrestricted agent (`--permission-mode bypassPermissions`) inside throwaway fixtures under `$TMPDIR`. Run them only on a machine where that is acceptable.

- `tests/delegation/run.sh` reads two optional environment variables:
    - `CARTONAUT_TEST_MODEL` sets the model for every call (default `sonnet`).
    - `CARTONAUT_TEST_MAX_USD` replaces every call's budget cap (unset keeps the built-in caps).
- `tests/delegation/run.sh` prints INCONCLUSIVE and exits 3 when nothing failed but a budget or turn limit ended `session2` before the agent reached an executing skill.
- `tests/e2e/single-repo.sh` can cost up to $10 and keeps its fixture for inspection.

Markdown is linted with [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) and the rules in `.markdownlint.yaml`. `.markdownlint-cli2.yaml` excludes directories that are not committed:

```bash
markdownlint-cli2 "**/*.md"
```
