# Concepts

The words that mean something specific in Cartonaut. Use them with these meanings in skills, docs, tests and commit messages. This is a glossary: how the parts behave is in the skills and the README, and why they behave that way is in the [Design Doc](design-doc.md). Edit it directly when a term is added, renamed or retired.

## Upstream

### Upstream

Superpowers and the Compound Engineering skill `ce-code-review` that Cartonaut runs on top of; the review skill is optional and chosen per project. Cartonaut adds steps to their workflows and never replaces one. The versions it targets are pinned (see "Pin").

### Executing skill

The Superpowers skill that carries out TASKS: `subagent-driven-development` or `executing-plans`. Most delegation bullets are anchored to a moment inside an executing skill.

### Plan workspace

The git-ignored directory an executing skill keeps for one TASKS file, under `.superpowers/sdd/`. It holds the ledger, briefs and reports. The executing skill deletes it at finish, so anything worth keeping has to leave it first.

### Ledger

The `progress.md` file in the plan workspace. The executing skill appends one line per completed task and one `Ruling:` line per decision it made on its own.

### Ruling

A decision an executing skill made without asking, recorded in the ledger as what was decided, why, and what it costs if wrong. Rulings are the main input of `cartonaut:design-decisions`.

## Instructions

### Instruction file

The project's `CLAUDE.md` or `AGENTS.md`, and any file either imports with `@`. An `AGENTS.md` is loaded only when there is no `CLAUDE.md`, or when `CLAUDE.md` imports it.

### Delegation text

The `## cartonaut` section a project puts in its instruction file. It gives Cartonaut precedence over the upstream skills, maps the upstream terms to PLAN and TASKS, and names the moments at which a Cartonaut skill is invoked. The source copy is `skills/setup/references/delegation.md`; the README block is the raw template, and every other copy is the template with `<review-skill>` filled in with a skill name.

### Execution point

A named moment inside an upstream skill where the delegation text hooks in: right before brainstorming writes its design doc, where writing-plans saves TASKS, at the execution handoff that ends writing-plans, after each ledger completion, when all tasks are complete, and before the plan workspace is deleted. Each one is an upstream dependency to recheck on upgrade.

### Location line

A sentence in the instruction file that says where the spec or the Design Doc lives, such as "Design decisions are recorded in `docs/design-doc.md`." `cartonaut:spec` and `cartonaut:design-decisions` read these lines before anything else.

## Documents

### PLAN

The document that agrees on purpose, design direction and exit criteria before implementation. It is what Superpowers calls the "spec" or "design doc", written by brainstorming in the sections `cartonaut:plan` sets. It is named `PLAN.md` or `PLAN-<topic>.md` and is never committed.

### TASKS

The task breakdown that writing-plans produces from a PLAN, which Superpowers calls the "plan". It sits next to its PLAN and takes its name from it: `PLAN-<topic>.md` gives `TASKS-<topic>.md`. Its `**Spec:**` line holds the PLAN's absolute path.

### Topic

The `<topic>` part of a PLAN or TASKS file name. It keeps several pairs in one location apart, and with them their plan workspaces.

### Exit criteria

The PLAN section that says when the work is done. Each criterion must be checkable by a command or by a named person.

### Decisions that need agreement / decisions left to the implementer

The two decision sections of a PLAN. The first lists what the user has to settle before execution. The second lists what the executing skill may decide, so those rulings are expected rather than surprises.

### Design Doc

The project's permanent record of design decisions, one entry per decision with what was decided, why, and what was rejected. Skills call it the "design-decision record". In this repository it is [docs/design-doc.md](design-doc.md). It is not Superpowers' "design doc", which is the PLAN.

### Spec

The human-facing specification: what the system does, its main parts, and the contracts between them. A person reads it to grasp the design quickly. When it and the code disagree, the code wins and the spec is corrected. Superpowers' "spec" is a different thing, the PLAN.

### Review guide

The list of at most 10 places a human should read in a change, each with the reason. It is printed in chat and repeated in the final message under "Where to look", and never written to a file.

### Selection rule

The single test for what goes into the Design Doc or the spec: keep an item only if a future reader working from the current code and documents could not recover it and would be stuck. It is the counterfactual that Compound Engineering's learnings skill uses.

## Work location

### Work location

Where the work of one PLAN happens: a single repository, or a worktree set. It decides where the PLAN and TASKS go and whose instruction files are read.

### Single repository

A work location that is one git repository. The PLAN and TASKS go in its `.cartonaut/` directory, which ignores everything in it.

### Worktree set

The directory holding the working trees a change touches, of any number of repositories. Either the project's instructions define it, or, when they define no work location, `plan` §1 detects it: two or more git working trees directly below a directory that no enclosing repository tracks, submodules not counted. `plan` §1 owns this classification. The changes of one PLAN may span several of those repositories.

### Set directory

The directory that holds a worktree set. The PLAN, TASKS and the workspace's instruction files live there, never in one of the repositories.

## Workflow

### Completion chain

The sequence that runs when all tasks are complete: `design-decisions`, `spec`, `review-guide`, then the final review with the review skill the delegation text names (`ce-code-review` recommended, `requesting-code-review` when it is missing).

### Hand-off

The last step of a Cartonaut skill in the completion chain, which invokes the next skill itself. The chain relies on hand-offs rather than on the delegation text firing each step separately.

### Prerequisite

An upstream skill Cartonaut needs before it can work. `cartonaut:setup` checks them and stops, changing nothing, when one is missing.

## Distribution and tests

### Marketplace

The `cartonaut` marketplace in `.claude-plugin/marketplace.json`. It offers Cartonaut and the one Compound Engineering skill `ce-code-review`, so the rest of Compound Engineering never enters the session.

### Pin

The exact upstream version Cartonaut is written against: Superpowers by version, the Compound Engineering skill by tag and by that tag's commit. A test keeps the copies of the pin in agreement.

### Vendored copy

The upstream skills that `scripts/vendor-upstream.sh` copies into `vendor/` at the pinned versions. Evals and scenario tests load them as plugins. `vendor/` is not committed.

### Eval case

A `claude plugin eval` case under `evals/<skill>/<case>/`, named `<skill>-<case>`: a prompt, optional scaffold script and recorded history, and graders. Eval cases check whether a skill fires and what it does.

### Scenario test

A script under `tests/` that drives full `claude -p` sessions in a throwaway fixture: `tests/delegation/run.sh` and `tests/e2e/single-repo.sh`. Scenario tests check what single eval cases cannot, such as the order of steps across a whole execution.
