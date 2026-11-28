# cartonaut

cartonaut is a Claude Code plugin that adds five skills on top of Superpowers (v7.0.2) and three Compound Engineering skills (v3.38.3). It grows a specification and a record of design decisions while the work is done, and tells the human which parts of the change to read.

It does not replace anything those plugins do. Requirements dialogue, task breakdown, execution, TDD and debugging stay with Superpowers. Code review and capturing learnings stay with Compound Engineering.

## What cartonaut adds

| Skill                        | What it does                                                                                                                                               |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `cartonaut:setup`            | Checks the prerequisites and proposes the instruction text below.                                                                                          |
| `cartonaut:plan`             | Runs right before brainstorming writes its design doc (the PLAN). Secures the work location and decides where the PLAN is saved and which sections it has. |
| `cartonaut:design-decisions` | Moves decisions (rulings in the ledger or the conversation) into the project's design-decision record, as decision, reason and rejected alternatives.      |
| `cartonaut:spec`             | Creates or updates the human-facing specification. When code and spec disagree, the code wins.                                                             |
| `cartonaut:review-guide`     | Lists at most 10 places a human should read themselves, and why.                                                                                           |

Terms: Superpowers' "spec" or "design doc" is the PLAN (`PLAN.md`). Its "plan", written by `writing-plans`, is TASKS (`TASKS.md`).

The reasons behind cartonaut's design, and the alternatives that were rejected, are in [docs/decisions.md](docs/decisions.md).

### Completion order

When all tasks are complete, the executing skill runs `design-decisions`, then `spec`, then `review-guide`, then the final review with `ce-code-review`. Each skill hands off to the next. `design-decisions` also runs after each task, and once more before the plan's workspace is deleted.

The review guide is printed in chat and repeated in the final message under "Where to look". It is never written to a file.

## Prerequisites

- Superpowers 7.0.2, from its marketplace.
- Three Compound Engineering skills, `ce-code-review`, `ce-compound` and `ce-noslop`, from this marketplace.

This marketplace offers those three skills one by one instead of the whole Compound Engineering plugin. The whole plugin brings six skills that overlap with Superpowers, and cartonaut needs only these three.

## Install

```bash
claude plugin install superpowers@claude-plugins-official
claude plugin marketplace add <this repository: a git URL or a local path>
claude plugin install cartonaut@cartonaut
claude plugin install ce-code-review@cartonaut
claude plugin install ce-compound@cartonaut
claude plugin install ce-noslop@cartonaut
```

Replace `<this repository: a git URL or a local path>` with where you got this repository. That placeholder is for you to fill in; cartonaut never fills it in for you. Once the marketplace is added, `claude plugin marketplace list` shows where `cartonaut` was added from; `cartonaut:setup` reads it from there when it has to tell you how to install a missing skill.

Then, in your project, start a session and ask for `cartonaut:setup`. It checks the skills above and shows the text to add to your instruction file.

## Instruction text

Add this section to the project's `AGENTS.md`, or to `CLAUDE.md` when there is no `AGENTS.md`. `cartonaut:setup` proposes it for you.

Claude Code reads `AGENTS.md` only when there is no `CLAUDE.md`, or when `CLAUDE.md` (or a file it imports with `@`) contains `@AGENTS.md`. If your project has both files and `CLAUDE.md` does not import `AGENTS.md`, also add `@AGENTS.md` to `CLAUDE.md`; otherwise the section is never loaded. `cartonaut:setup` reports a section in an `AGENTS.md` that is not loaded as not loaded.

```markdown
## cartonaut

This project uses the cartonaut plugin on top of Superpowers. Where a cartonaut skill and a Superpowers or Compound Engineering skill disagree, follow cartonaut; these project instructions take precedence over those skills.

Terms: Superpowers' "spec" or "design doc" is the PLAN (`PLAN.md`); its "plan" (written by writing-plans) is TASKS (`TASKS.md`).

The steps below are added to the Superpowers workflows in this project. They are required whenever those workflows run, whatever the size of the change:

- When this section is new, or a cartonaut skill reports a missing prerequisite: invoke `cartonaut:setup`.
- `brainstorming`: right before writing the design doc, invoke `cartonaut:plan`. After the user approves the PLAN, do not invoke writing-plans in this session; tell the user how to start the execution session, and stop.
- `writing-plans`: save TASKS in the same directory as its PLAN, named after it: `PLAN.md` gives `TASKS.md`, and `PLAN-<topic>.md` gives `TASKS-<topic>.md`. Write the absolute path of the PLAN on its `**Spec:**` line.
- Executing a PLAN (the user asks you to execute `PLAN.md`, or to carry out its work) when no TASKS file matching that PLAN exists next to it: invoke `writing-plans` first to write TASKS, then execute TASKS with `subagent-driven-development` or `executing-plans`. Do not execute the PLAN directly.
- `subagent-driven-development` and `executing-plans`, after each task: when you append a task's completion to the ledger, invoke `cartonaut:design-decisions`.
- `subagent-driven-development` and `executing-plans`, when all tasks are complete (before the final whole-branch review, or before you report the work done when there is none): invoke `cartonaut:design-decisions`, then `cartonaut:spec`, then `cartonaut:review-guide`, then run the final whole-branch review with `ce-code-review`. Each of these skills hands off to the next.
- `subagent-driven-development` and `executing-plans`, at finish: before you delete the plan's workspace, invoke `cartonaut:design-decisions` once more for any rulings the final review produced. Do not delete the workspace until it has run.
```

## Where documents go

- Single repository: the PLAN and TASKS live in `.cartonaut/`, which holds its own `.gitignore` and is never committed.
- Worktree set (a directory with two or more git working trees directly below it, even when a parent repository contains the directory, for example in a directory it ignores; submodules of a repository do not count): the PLAN and TASKS live in the set directory.
- The specification and the decision record go where the project's instructions say. Otherwise they match existing documents, and failing that cartonaut asks you. It never picks a location by itself.
- The language of those documents follows the project's instructions.

## Versions and upgrading

Superpowers is pinned to 7.0.2. The Compound Engineering skills are pinned to tag `compound-engineering-v3.38.3`, commit `fcb5e3adc1890db34f482f73e2449f3c57a2f423` (the `sha` field in `.claude-plugin/marketplace.json`).

To bump the Compound Engineering pin:

1. Change `ref` and `sha` for all three entries in `.claude-plugin/marketplace.json`.
2. Change the version, tag and commit at the top of `scripts/vendor-upstream.sh`, and the versions in this README.
3. Rerun the vendoring script with a Superpowers checkout and a Compound Engineering checkout, then rerun the tests below.

```bash
scripts/vendor-upstream.sh SUPERPOWERS_DIR CE_DIR
```

When upgrading Superpowers, recheck the points cartonaut depends on:

- the ledger where an executing skill appends a task's completion;
- the deletion of the plan's workspace;
- the `**Spec:**` line of a TASKS file, from which executors read the PLAN path;
- the names of the Superpowers skills cartonaut refers to.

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

`tests/pins.test.sh` checks that the Compound Engineering tag and commit agree in `.claude-plugin/marketplace.json`, `scripts/vendor-upstream.sh` and this README.

`tests/install/run.sh` installs the four plugins into a throwaway Claude Code config, so your own config and plugins are untouched. It first checks that GitHub has the pinned tag at the pinned commit. It prints SKIPPED and exits 0 only when claude is missing or GitHub cannot be reached; a wrong tag or commit, or any later install failure, is a FAIL.

The tests below spend money, and need `vendor/` filled by `scripts/vendor-upstream.sh`.

```bash
claude plugin eval --ablation none --no-publish --scaffold --allow-tools Bash Write Edit --model sonnet
```

The first run in a directory asks for trust interactively.

```bash
bash tests/delegation/run.sh
bash tests/e2e/single-repo.sh
```

`tests/delegation/run.sh` and `tests/e2e/single-repo.sh` use `claude -p` and run an unrestricted agent (`--permission-mode bypassPermissions`) inside throwaway fixtures under `$TMPDIR`. Run them only on a machine where that is acceptable. `tests/e2e/single-repo.sh` can cost up to $10 and keeps its fixture for inspection.

Markdown is linted with [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) and the rules in `.markdownlint.yaml`:

```bash
markdownlint-cli2 "**/*.md" "#vendor" "#evals/results" "#.superpowers"
```
