---
name: setup
description: Use the first time cartonaut is used in a project, or when the project's CLAUDE.md or AGENTS.md has no "## cartonaut" section, or when the user asks to set up or check cartonaut. Checks that the required Superpowers and Compound Engineering skills are installed and proposes the instruction-file text cartonaut needs.
---

# cartonaut setup

Check that cartonaut can work in this project, and propose the project instruction text it needs. Change nothing without the user's agreement.

## 1. Prerequisites

The skills available in this session must include all of these, matched by name with any `plugin:` prefix removed:

- From Superpowers: `brainstorming`, `writing-plans`, `subagent-driven-development`, `executing-plans`, `using-git-worktrees`
- From Compound Engineering: `ce-code-review`, `ce-compound`, `ce-noslop`

If any is missing, stop. List each missing skill with the plugin that provides it and its install command, and do nothing else: do not read or propose instruction-file changes, and do not edit any file.

- Superpowers skills: `claude plugin install superpowers@claude-plugins-official`
- Compound Engineering skills: `claude plugin install <skill>@cartonaut` for each missing one of `ce-code-review`, `ce-compound`, `ce-noslop`. These come from the `cartonaut` marketplace. Run `claude plugin marketplace list` (it changes nothing) to see whether `cartonaut` is listed and where it was added from. If it is not listed, put `claude plugin marketplace add <source>` first, where `<source>` is the git URL or local path of the cartonaut repository; if you cannot tell the source, say so and ask the user for it. Never invent a URL.

## 2. Delegation text

Read the project's instruction files: `CLAUDE.md`, `AGENTS.md`, and any file they import with `@`.

Claude Code does not always load `AGENTS.md`. Count `AGENTS.md` as loaded only when there is no `CLAUDE.md`, or when `CLAUDE.md` (or a file it imports with `@`) contains `@AGENTS.md`.

If a `## cartonaut` section exists in a loaded file, report that it is present and do not propose it again. If the section exists only in an `AGENTS.md` that is not loaded, report that it is not loaded, and propose adding `@AGENTS.md` to `CLAUDE.md`. Write it only after the user agrees.

Otherwise show the full text of `references/delegation.md` and propose where to add it:

- `AGENTS.md` exists and is loaded: add it to `AGENTS.md`.
- `AGENTS.md` exists but is not loaded: add it to `AGENTS.md`, and add `@AGENTS.md` to `CLAUDE.md` so that Claude Code loads it.
- No `AGENTS.md`: add it to `CLAUDE.md`.

Write it only after the user agrees.

## 3. Locations

If the instructions do not say where the spec and the decision record go, ask the user. Offer these candidates: in a single repository, its `docs/`; in a worktree set, the upstream repository named in the workspace instructions' repository list and dependencies. Propose adding one line for each location to the same instruction file, so later sessions do not ask again. Write the lines only after the user agrees.

## 4. Report

Say what was checked (prerequisites, delegation text, locations) and what changed, including "nothing" when that is the case.
