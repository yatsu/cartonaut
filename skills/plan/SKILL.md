---
name: plan
description: Use right before brainstorming writes its design doc (the PLAN), to secure the work location and decide where the PLAN is saved, what it is named, and which sections it must have. Does not write the PLAN itself.
---

# Cartonaut plan

Run this once the user has approved the design and brainstorming is about to write the design doc, which Cartonaut calls the PLAN. This skill decides three things: where the work happens, where the PLAN is saved and what it is called, and which sections it has. Brainstorming still writes the PLAN.

## 1. Classify the start directory

Start with the project's instructions. Read the instruction files in effect for the start directory yourself (`CLAUDE.md`, `AGENTS.md`, and any file they import with `@`), and do not rely on what you remember of them. If they say where a change's work happens and how that place is made, follow them. A sentence that only mentions directories, without saying where a change's work happens, is not such a rule.

- If the place they define is a directory holding the repositories' working trees, it is a worktree set, whatever the number of repositories. Sections 2 and 3 take the worktree-set branch. If the session started outside it, for example at the workspace root, §2 applies.
- If the place they define is one repository, it is a single repository, and sections 2 and 3 take that branch.
- If they also say where the PLAN goes, that overrides §3.

Only when the instructions define no work location, look at the directory the session started in, and take the first of these that applies:

1. Two or more git working trees sit directly below it (subdirectories that each have their own `.git`, a directory or a file) that no enclosing repository tracks: a worktree set. This holds even when a parent git repository contains the start directory, for example when the set sits in a directory that repository ignores. A submodule does not count: the repository that contains it tracks it as part of itself, so a repository whose root holds submodules is still a single repository.
2. Otherwise, inside a git repository: a single repository.
3. Neither: ask the user where the work happens, and wait for the answer before going on.

## 2. Secure the work location

Do this before the PLAN is written, so the PLAN can name real paths.

- Single repository: invoke `using-git-worktrees` now. It detects a worktree that already exists and then does nothing.
- Worktree set: if the start directory is already an existing set for this work, use it. Otherwise create the set the way the project's instructions describe, which is the way §1 found when they define the location. If they describe no way, ask the user.

Cartonaut never creates worktrees itself.

## 3. Location and name

- Single repository: `<repository root>/.cartonaut/PLAN.md`. Use the root of the working tree you are in, even if the session started in a subdirectory. Before the first write, create `.cartonaut/.gitignore` containing the single line `*`. Never commit anything under `.cartonaut/`.
- Worktree set: `<set directory>/PLAN.md`, unless the project's instructions say where the PLAN goes (§1). A rule about where to edit, such as "edit files only inside the repositories", covers the change itself and does not say where the PLAN goes: the PLAN still goes in the set directory.

If `PLAN.md` already exists at that location, leave it untouched and use `PLAN-<topic>.md` instead, with a short kebab-case topic. TASKS is named after its PLAN in the same directory: `PLAN.md` pairs with `TASKS.md`, and `PLAN-<topic>.md` with `TASKS-<topic>.md`.

Tell brainstorming's write step this path. It replaces the `docs/superpowers/specs/` location brainstorming would otherwise use.

## 4. Sections

The PLAN has these sections, in this order:

1. Purpose
2. Requirements
3. Non-goals
4. What would make it a failure
5. Design direction, including the approaches considered
6. Decisions that need agreement
7. Decisions left to the implementer
8. Checks before the breakdown, only when spikes are needed
9. How the work is finished. In a worktree set, this holds the user's choice of finishing method.
10. Exit criteria. Each one must be observable and checkable by a command or by a named person.

## 5. What stays with brainstorming

Writing the PLAN, the builder check, and the user's approval all stay with brainstorming. Do not write the PLAN here.

## 6. After approval

Do not invoke `writing-plans` in this session. Give the user the command that starts the execution session, `cd <work location> && claude`, and the one sentence to type there: `Execute <path to the PLAN>.` Then stop.
