# Spec

What Cartonaut does, what it is made of, and what it relies on. Read this first; the reasons behind each choice are in the [Design Doc](design-doc.md), and the terms are defined in [concepts.md](concepts.md). Where this document and the code disagree, the code wins.

## What Cartonaut does

Cartonaut is a Claude Code plugin that runs on top of Superpowers. It adds four things Superpowers lacks and changes how two of its documents are named and kept:

- The design doc of `brainstorming` becomes the PLAN, a disposable file agreed before the work and never committed. The plan of `writing-plans` becomes TASKS, stored next to its PLAN.
- Decisions made during the work are moved into a permanent record, the Design Doc.
- A human-facing spec of the finished system is created and kept in step with the code.
- A short review guide tells the person which places in the change to read, before the final review runs.

Everything else (requirements dialogue, worktrees, task execution, TDD, debugging, per-task reviews) stays with Superpowers. Cartonaut does not drive the workflow. It adds steps at named points of the upstream skills, through a block of text in the project's instruction file.

## Main parts

| Part                                    | Role                                                                                                                                      |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `skills/setup`                          | Checks the prerequisites, asks which skill runs the final review, and proposes the delegation text with that choice filled in.            |
| `skills/plan`                           | Runs before the PLAN is written. Classifies the start directory, secures the work location, and fixes the PLAN's path, name and sections. |
| `skills/design-decisions`               | Moves rulings from the ledger or the conversation into the project's decision record, applying the selection rule.                        |
| `skills/spec`                           | Creates or updates the human-facing spec.                                                                                                 |
| `skills/review-guide`                   | Lists at most 10 places a human should read, then hands off to the final review.                                                          |
| `skills/setup/references/delegation.md` | The source of the delegation text.                                                                                                        |
| `.claude-plugin/`                       | The plugin manifest and the marketplace.                                                                                                  |
| `scripts/vendor-upstream.sh`            | Fills `vendor/` with the pinned upstream skills for tests.                                                                                |
| `tests/` and `evals/`                   | The checks (see below).                                                                                                                   |

The skills are written in the Agent Skills format and ship no hooks. The skills never create worktrees themselves and never pick a default location for a document.

### The delegation text

The delegation text is the only thing that connects the skills to the upstream workflow. It sets precedence (Cartonaut wins over Superpowers and Compound Engineering where they disagree), defines the terms PLAN and TASKS, and lists the steps to add at each upstream execution point. The project keeps it in its instruction file, `AGENTS.md` or `CLAUDE.md`. `AGENTS.md` counts as loaded only when there is no `CLAUDE.md`, or when `CLAUDE.md` imports it with `@AGENTS.md`.

The source has one placeholder, `<review-skill>`, the name of the skill that runs the final review. `cartonaut:setup` lists the review skills available in the session, always includes `requesting-code-review`, recommends `ce-code-review` when it is installed, and never chooses for the user. It writes the chosen name into the text and proposes where to add it. Copies in use (this repository's `AGENTS.md`, eval fixtures, setup scaffolds) carry the filled-in name; the README keeps the raw template for people who fill it in by hand. `tests/delegation-copies.test.sh` and `tests/readme.test.sh` keep the copies in agreement with the source.

### The marketplace

The marketplace offers two plugins: Cartonaut itself, and the single Compound Engineering skill `ce-code-review`, pulled from the upstream repository as a subdirectory at a pinned tag and commit. Nothing else from Compound Engineering is offered.

## How the parts connect

The flow follows the Superpowers workflow, in two sessions.

1. Agreement session. At the point where `brainstorming` is about to write its design doc, the delegation text invokes `cartonaut:plan`. It decides the work location, first from the project's instructions and only without them from the shape of the start directory, and the PLAN's path (`.cartonaut/PLAN.md` in a single repository, the set directory in a worktree set), and the sections of the PLAN, including exit criteria and the split between decisions that need the user's agreement and decisions left to the implementer. `brainstorming` writes and gets the PLAN approved. The session then stops, telling the user how to start the execution session.
2. Execution session. Asked to execute a PLAN with no matching TASKS, the agent runs `writing-plans` first, which saves TASKS beside the PLAN, named after it, with the PLAN's absolute path on its `**Spec:**` line. It then stops at the skill's execution handoff: it asks the user to review TASKS and to choose `subagent-driven-development` or `executing-plans`, and ends the turn. The request to execute the PLAN answers neither question. Once the user has answered, the agent executes TASKS with the chosen skill. It skips the stop only when the user has said not to ask or not to wait for them; it then uses the skill the user named, or else the one it recommends, and says in the final report that TASKS was not reviewed. After each task is appended to the ledger, `cartonaut:design-decisions` runs.
3. Completion chain. When all tasks are complete, the agent runs `design-decisions`, then `spec`, then `review-guide`, then the final whole-branch review from the merge base to HEAD. Each Cartonaut skill invokes the next itself, so the chain does not depend on separate triggers. `review-guide` prints its list in chat and repeats it in the final message under "Where to look"; it is never written to a file. It then runs the review skill the delegation text names. If that skill is not available, or none is named, it falls back to Superpowers' `requesting-code-review` and tells the human.
4. Finish. After the final review and its fixes, and before the plan's workspace is deleted, the delegation text has the executing skill invoke `design-decisions` once more. The call is unconditional: `design-decisions` decides whether anything is left to record, and writes nothing when it finds none. `review-guide` points to this moment, so existing projects get it through a plugin update.

`design-decisions` and `spec` take their location from the project's instructions, else from existing documents, else they ask and write nothing until answered. `spec` skips writing when a change alters nothing a reader of the overview needs. Both apply the selection rule: keep an item only if a future reader could not recover it from the code and the documents.

## Where working files live

| File                                             | Single repository                                                           | Worktree set                                                                             |
| ------------------------------------------------ | --------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| PLAN and TASKS                                   | `.cartonaut/` in the repository; decided by `cartonaut:plan`; not committed | The set directory; `.cartonaut/` is not used; decided by `cartonaut:plan`; not committed |
| Plan workspace (ledger, briefs, review packages) | `<repository root>/.superpowers/sdd/<TASKS basename>/`                      | The same, in the repository whose working tree the executing session runs in             |
| Spec and decision record                         | Where the project's instructions say; committed; permanent                  | Where the project's instructions say; committed; permanent                               |

- PLAN and TASKS are deleted by the user when they are no longer wanted. `.cartonaut/` ignores its own contents.
- The plan workspace is created and deleted by Superpowers' executing skill, and its location comes from Superpowers' `sdd-workspace` script: the root of the git repository the executing session runs in, git-ignored through a `.gitignore` of `*` that the script creates in `.superpowers/sdd/`. It is not committed. It is deleted at finish, after `design-decisions` has run, so anything worth keeping must leave it first.
- The spec and the decision record are never put in `.cartonaut/`, in the set directory's PLAN files, or in the workspace.

## Contracts with upstream

Cartonaut depends on Superpowers at these points, named in the delegation text and listed in the README's upgrade checklist:

- `brainstorming`: the moment right before the design doc is written, and the choice of its save path.
- `writing-plans`: where TASKS is saved; the `**Spec:**` line, from which executors read the PLAN path; and the execution handoff at its end, where it asks for a review of TASKS and a choice of executing skill.
- `subagent-driven-development` and `executing-plans`: the ledger where a task's completion is appended, the end of all tasks, and the deletion of the plan's workspace at finish.
- `sdd-workspace`, the script of `subagent-driven-development` that decides where the plan workspace is.
- `using-git-worktrees`, invoked by `plan` in a single repository, which keeps asking the user for consent.
- `requesting-code-review`, the fallback review skill.
- The names of the Superpowers skills that `setup` requires: if any is missing, setup stops and edits nothing.

From Compound Engineering only `ce-code-review` is used, as the recommended review skill. A good review skill reviews the whole branch from the merge base, does not edit code, does not stop to ask questions, and works without a pull request; setup tells the user this, and accepts any choice.

The pins are in `scripts/vendor-upstream.sh` (Superpowers, and Compound Engineering tag and commit) and `.claude-plugin/marketplace.json` (the Compound Engineering tag and commit). `tests/pins.test.sh` keeps the two in agreement. No other document repeats a version.

## Tests and evals

- Free checks: the `tests/*.test.sh` scripts (pins, the delegation copies, the README block, the skill frontmatter, vendoring, and the finish-order and execution-start verdicts that `tests/delegation/run.sh` also uses) and `tests/install/run.sh`, which installs the plugins into a throwaway config.
- Paid scenario tests: `tests/delegation/run.sh` and `tests/e2e/single-repo.sh` run `claude -p` in throwaway fixtures. They need `vendor/` filled by the vendoring script, and run an unrestricted agent. The completion scenarios judge the finish order with the first verdict, and `session2` judges with the second whether a session told not to wait went on to execute TASKS.
- Evals: `evals/<skill>/<case>/` holds `claude plugin eval` cases per skill, plus routing cases. Judges grade meaning, not wording.

## Where the reasons are

| Topic                                     | Design Doc entry                                                                                                                                                                                                                                                                                                                            |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Why a thin add-on, and why no hooks       | "A thin add-on, not an orchestrator or an instruction file alone"; "No hooks"                                                                                                                                                                                                                                                               |
| Why the delegation names upstream moments | "The delegation names upstream execution points"                                                                                                                                                                                                                                                                                            |
| Why execution waits for the user          | "Execution stops for a TASKS review and a method choice"                                                                                                                                                                                                                                                                                    |
| Why the completion steps are chained      | "The completion steps are one chain with hand-offs"; "The last skill of the chain carries the finish call, and design-decisions decides if there is anything to write"; "The finish-time design-decisions call is unconditional"                                                                                                            |
| The review guide in the final message     | "The review guide is also repeated in the final message"                                                                                                                                                                                                                                                                                    |
| What gets recorded                        | "A single selection rule decides what is recorded"; "design-decisions reads the conversation when there is no ledger"                                                                                                                                                                                                                       |
| Where documents go                        | "The record's location is never defaulted"; "PLAN and TASKS are disposable files outside the repository's history"                                                                                                                                                                                                                          |
| The plan skill                            | "`plan` hands off to brainstorming and stops"; "The plan skill leaves the worktree choice to the user"; "The project's instructions set the work location first; a worktree set is detected only without them, and submodules do not count"                                                                                                 |
| Setup and the review skill                | "Only `ce-code-review` is distributed, and each project picks its review skill"; "Copies of the delegation text are filled in, and the README keeps the template"; "setup looks up `ce-code-review` during the prerequisite scan"; "AGENTS.md counts as loaded only when imported or alone"                                                 |
| Tests and evals                           | "Evals grade meaning, and resumed-execution fixtures replace recorded histories"; "The finish order is checked by one verdict, run free and paid"; "session2 passes only when execution got under way"; "Scenario scripts run unrestricted agents in throwaway fixtures"; "Recorded eval histories are scrubbed of paths and personal data" |
| Versions                                  | "Version numbers live only in the files that pin them"; "The plugin version moves whenever skill or delegation text changes"                                                                                                                                                                                                                |
