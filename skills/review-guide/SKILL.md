---
name: review-guide
description: Use when plan execution completes, after cartonaut:spec and before the final code review (or before reporting the work done when there is none), to tell the human which parts of the change they should read themselves and why.
---

# cartonaut review-guide

Run this after spec, whatever the size of the change, and before the final whole-branch review (or before you report the work done when there is none). The guide must appear in chat as its own list. A human cannot read every line an agent wrote. This skill tells them where reading pays off, so their attention goes to the places where a reviewer's judgment matters most.

## 1. Gather the materials

- The diff against the base (the commit the work branched from). In a worktree set, take the diff in each repository.
- The PLAN's exit criteria and agreed decisions.
- The entries this change added to the design-decision record.

## 2. Choose the places

Pick at most 10 places, most important first. Each place is one of four kinds:

1. A recorded decision is implemented here.
2. The code departs from the PLAN here.
3. A contract between modules or repositories lives here.
4. A risky surface: authentication, data migration, concurrency, or an external contract.

Fewer is better. Leave out anything a human gains nothing by reading.

## 3. Tell the human, in chat

Write the list in your reply. For each place give:

- The location, as `path:line` (or the path and a symbol).
- Its kind, one of the four above. For kind 1, name the decision.
- One line on why it deserves a human's eyes.

End with one line naming what they can safely skip.

Then repeat the guide in your final message to the human at the end of the session, under a heading such as "Where to look", after the final review's outcome. A guide given only mid-session scrolls away under later output, and the final message is the one the human reads. Shorten the wording if needed, but keep every part of each item: the location, the kind (naming the decision for kind 1), and the one line on why a human should read it. An item that only says what the code does is not enough.

Never write the guide to a file: it is for this conversation only, and no review document is created, in the repository or in the workspace.

## 4. Continue

Continue with the final review, using the skill the delegation text names (in `AGENTS.md` or `CLAUDE.md`). Run it as a whole-branch review from the branch's merge base to HEAD. Do not wait for the human to answer the guide.

When the delegation text names `requesting-code-review`, that is the named skill: use it as named and give no fallback notice.

Only when the named skill is not available in this session, or the delegation text names no review skill, use Superpowers' `requesting-code-review` instead. Do not substitute any other review skill. Tell the human in chat that you did, and either which named skill was not found or that none was named. Repeat that notice in your final message, next to the review's outcome.

Once the final review and its fixes are done, the finish moment the delegation text names comes next: invoke `design-decisions` before the plan's workspace is deleted, whether or not the review produced rulings. The delegation text owns that rule; follow it there.
