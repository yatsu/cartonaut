---
name: spec
description: Use when plan execution completes (all tasks done, wrapping up or finishing up, with or without a ledger or a plan, even when the work was done inline), after the last task and before the review guide and the final review, to create or update the human-facing specification so a person can grasp the design and implementation quickly. Also use when the code and the spec disagree.
---

# cartonaut spec

Run this when all tasks are done or the user asks you to wrap up or finish up, even when the work was done inline, with or without a ledger or a plan, before the review guide and the final whole-branch review, and whenever you notice the spec and the code disagree. It keeps the specification, the document a person reads to grasp what was built and how it fits together, in step with the code. Run it even when the change is small: the check in step 3 may conclude that nothing needs writing.

## 1. Find the spec

Use the first of these that applies:

1. The project's instructions say where the specification lives: use that. Read the instruction files of the work location yourself (the set directory in a worktree set, else the repository root): `CLAUDE.md`, `AGENTS.md`, and any file they import with `@`. Do not rely on what you remember of them.
2. Otherwise, existing spec or decision documents: use them, matching their split and format.
3. Otherwise, ask the user where to keep it, and do not write anything until they answer. Offer candidates:
   - Single repository: its `docs/`.
   - Worktree set: the upstream repository, read from the workspace instructions' repository list and dependencies.

   Create one file each. Never put the spec at the workspace root. cartonaut never picks a default location by itself.

## 2. Read what changed

- The change itself: the diff against the base.
- The PLAN, for the purpose and the design direction.
- The design-decision record, so the spec can point to it instead of repeating it.
- The current spec, if it exists.

## 3. Decide whether anything needs writing

When the change alters nothing a reader of the overview needs (a comment fix, a rename inside one module, a refactor with no visible effect), say so in your reply, write nothing, and leave the spec file byte-for-byte as it is. Do not commit.

## 4. Write the spec

Update the spec in place, matching its existing structure. When there is none, write one. It covers:

- What the system does.
- Its main parts and how they connect.
- The contracts between modules or repositories.
- Pointers to the design-decision record, where the reasons live.

Keep it short enough to read in a few minutes. Describe behavior in prose; do not paste code.

Selection rule: keep an item only if, without it, a future reader working from the current code and documents could not recover it and would be stuck. The code shows what was done, but not why or what was rejected, and not how the parts fit together at a glance. Leave out what the code shows plainly: signatures, option lists, constants, and the body of any function. A short account of what the program does and how its parts relate stays in, because a reader should not have to reverse-engineer it from the code.

## 5. Where the spec and the code disagree

The code wins. Correct the spec to say what the code does, whatever else the change touched. Do not change the code to match the spec. If you suspect the code is the mistake, tell the user instead of editing either.

## 6. Commit

Commit in the repository that holds the spec, with the message `docs: update spec`.

## 7. Hand off to the review guide

When you were invoked because all tasks are complete and review-guide has not run yet in this session, whether or not the spec changed, continue by invoking `review-guide` next. The review guide is not optional there and is not replaced by mentioning review points in a final summary. When the user asked for a spec update on its own, do not hand off: end after the commit or the "nothing to write" reply.
