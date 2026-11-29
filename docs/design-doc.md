# Design Doc

Why Cartonaut is shaped the way it is, what was tried and rejected, and what each choice costs.

This is Cartonaut's own design-decision record, the document `cartonaut:design-decisions` writes to. It is not Superpowers' "design doc": in the delegation text that term means the PLAN, which is written before implementation and never committed.

## A thin add-on, not an orchestrator or an instruction file alone

Decision: Cartonaut is a plugin of five small skills plus a short delegation text that the project puts in its instruction file. The text sets precedence (Cartonaut wins where it disagrees with Superpowers or Compound Engineering) and says at which points of the upstream workflows to call a Cartonaut skill. The skills add only what upstream lacks: where the PLAN goes, a record of design decisions, a human-facing spec, and a review guide.
Reason: Superpowers states that user instructions outrank its skills, so the instruction file is the one place that can legitimately reorder them; skills carry the procedures. Keeping the skills small avoids two failure modes: fighting `using-superpowers` for control of the session, and breaking on every upstream edit.
Rejected: An orchestrator skill that drives the whole workflow, because it competes with Superpowers for control and re-implements brainstorming, planning and execution. Instructions only, with no skills, because the procedures (selection rule, entry format, where documents go) are too long and too testable to live in a project file. Depending on upstream skill internals widely, because it breaks on upgrades; the dependencies are limited to the few named in "The delegation names upstream execution points".

## No hooks

Decision: The plugin ships no hooks, and no script depends on Claude Code environment variables.
Reason: Superpowers' own session hook only injects `using-superpowers`, and Cartonaut's skills are already subject to that routing. The delegation text was shown to work without hooks (see the next entries). Hooks also tie the plugin to one tool.
Rejected: Hooks that force the completion steps. Revisit only if a failure that prose cannot prevent actually occurs. Cost: compliance depends on the model following the delegation text, which is why the routing evals exist.

## The delegation names upstream execution points

Decision: The delegation text names the upstream skills and the exact moment inside them: `brainstorming` right before the design doc is written; `writing-plans` for where TASKS is saved; `subagent-driven-development` and `executing-plans` after each task's ledger entry, when all tasks are complete, and at finish before the workspace is deleted. It also names a third dependency, the absolute path of the PLAN on TASKS's `**Spec:**` line, because executing skills read the PLAN from that line. The finish and completion bullets also fire "before you report the work done" when no ledger or final review exists, since small changes skip both.
Reason: In a spike, generic wording ("at the end of execution") made Superpowers' execution skill summarize its rulings in the final message, delete the ledger and call no Cartonaut skill. Naming the skills and moments fixed this in every run. Even then, the third call at finish was sometimes made by hand instead of through the skill, so the wording is the minimum that works, not a guarantee.
Rejected: General wording about "when work finishes". Reading no upstream details at all, because the spike showed it does not fire. Cost: three upstream dependencies (the ledger and workspace deletion, the `**Spec:**` line, the skill names) must be rechecked when upgrading Superpowers; the README lists them.

## The completion steps are one chain with hand-offs

Decision: On completion the order is `design-decisions`, then `spec`, then `review-guide`, then `ce-code-review`. The delegation lists the chain, and each skill hands off to the next: `design-decisions` invokes `spec` when spec has not run, and `spec` always ends by invoking `review-guide`. `design-decisions` also runs after each task and once more at finish, for rulings the final review produces.
Reason: When the steps were separate bullets, the model treated an existing decisions file as "the Cartonaut step done" and wrote the spec by hand, or skipped `review-guide` even with a widened description. A hand-off inside Cartonaut's own sequence is structural and needs no upstream wording. Chained steps fired reliably in the evals.
Rejected: Independent steps each triggered by their own description. Cost: `spec` is coupled to `review-guide` (they always run in that order anyway), and the final-review step sits outside the chain, so the one extra `design-decisions` run is a separate bullet.

## The review guide is also repeated in the final message

Decision: `review-guide` prints at most 10 places to read in chat, then repeats the guide in the final message under "Where to look". It is never written to a file.
Reason: The person reads the final message. A guide printed mid-run scrolls away under the long output of the final review, and an eval judge only sees the last message. A file would be one more document to maintain and delete.
Rejected: Guide only mid-run; guide as a file. Cost: a slightly longer final message.

## design-decisions reads the conversation when there is no ledger

Decision: With no ledger, `design-decisions` takes its candidates from the session conversation, and it runs at wrap-up even if the user earlier asked to hold off on records. Once the record's location is settled by the project's instructions or by existing documents, it writes without asking for confirmation.
Reason: Superpowers' `executing-plans` skips the ledger for small changes, and in the spikes the rulings then existed only in the conversation. An early "no docs yet" request is about implementing, and wrapping up is the later moment it deferred to.
Rejected: Running only when a ledger exists (small changes lose their decisions); asking for confirmation on every write (stalls an unattended run). Cost: candidates from conversation are less structured than ledger rulings.

## A single selection rule decides what is recorded

Decision: A decision or spec statement is kept only if a future maintainer working from the current code and documents could not recover it and would be stuck. A ruling that carries a reason and a rejected alternative is kept even when the code shows what was done, since the code never shows why or what was ruled out. Process-only items are dropped.
Reason: Without a filter the records grow with every task and stop being read. This is the same counterfactual that Compound Engineering's `ce-compound` uses, so Cartonaut reuses it rather than inventing a second one.
Rejected: Recording every ruling; a fixed length cap. Cost: the judgment is the model's, so the evals check recorded meaning rather than wording.

## The record's location is never defaulted

Decision: `design-decisions` and `spec` take the location from the project's instructions, else from existing documents, else ask the user and write nothing until answered. Offered candidates are the repository's `docs/`, or the upstream repository in a worktree set. They never write to the workspace root. The instruction files read are those of the work location (the set directory in a worktree set, else the repository root): `CLAUDE.md`, `AGENTS.md`, and files imported with `@`.
Reason: Projects differ in whether the record is one file or a directory of numbered documents, and in a worktree set the cross-repository content belongs to the repository that coordinates the others. A guessed location creates stray documents.
Rejected: A built-in default path. Cost: one question on the first run in a project with no convention.

## PLAN and TASKS are disposable files outside the repository's history

Decision: The PLAN (Superpowers' design doc) is `PLAN.md` and TASKS (its plan) is the file named after it: `PLAN.md` gives `TASKS.md`, `PLAN-<topic>.md` gives `TASKS-<topic>.md`. In a single repository they live in `.cartonaut/`, which holds only these files and a `.gitignore` of `*`; in a worktree set they live in the set directory. They are not committed. The spec and the decision record are the permanent documents and never go in `.cartonaut/`.
Reason: Superpowers derives the ledger directory from the TASKS file's basename, so a fixed `TASKS.md` collided when a second PLAN shared the location: the executor picked up the earlier, finished TASKS and its workspace. Naming TASKS after its PLAN keeps pairs and ledgers separate. The PLAN exists to agree on purpose and exit criteria, not to be kept.
Rejected: A fixed `TASKS.md` name. Committing the PLAN, which would mix throwaway agreement with permanent documents.

## `plan` hands off to brainstorming and stops

Decision: `cartonaut:plan` only decides the location, the file name and the sections (including exit criteria, and a split between decisions needing agreement and decisions left to the implementer). `brainstorming` writes and gets approval for the PLAN. After approval the session does not go on to `writing-plans`; it tells the user how to start an execution session and stops. The PLAN is the only thing handed over.
Reason: The PLAN is Superpowers' design doc, so its writing, review and approval flow stays upstream. Splitting the work into two sessions keeps agreement on purpose separate from execution, and the spike confirmed the delegation makes the stop reliable.
Rejected: A new Cartonaut document type; continuing straight into execution in the same session.

## The plan skill leaves the worktree choice to the user

Decision: `plan` calls the means that secures the work location (`using-git-worktrees` in a single repository; the workspace's own method in a worktree set, else ask) but never creates one itself and never asserts a preference. A user who wants to work in place says so in the conversation.
Reason: `using-git-worktrees` asks for consent when the user stated no preference, and an implementer-added "do not ask" sentence overrode that. Whether to isolate work is the user's call.
Rejected: Always creating a worktree; never creating one. Cost: a consent question in real sessions where the user stated nothing.

## A worktree set is detected first, and submodules do not count

Decision: `plan` step 1 classifies the start directory in this order: two or more git working trees directly below it is a worktree set, even inside a parent repository (for example in an ignored directory); else a git repository; else ask. Only working trees that no enclosing repository tracks count, so submodules (gitlinks) do not make a set.
Reason: Worktree-set directories often sit inside a parent repository that ignores them, so "inside a git repository" first sent the PLAN to `.cartonaut/` when it belonged in the set directory. A submodule is part of its parent, so a repository holding submodules is still one repository.
Rejected: Repository check first; counting every `.git` below the directory. Cost: one more check in step 1.

## AGENTS.md counts as loaded only when imported or alone

Decision: `setup` treats an `AGENTS.md` section as loaded only if there is no `CLAUDE.md`, or `CLAUDE.md` (or a file it imports with `@`) contains `@AGENTS.md`. A section found only in an unloaded `AGENTS.md` is reported as not loaded, and setup proposes both the section in `AGENTS.md` and `@AGENTS.md` in `CLAUDE.md`.
Reason: Claude Code reads `AGENTS.md` only in those cases. Otherwise the delegation is never loaded and nothing fires, yet the section looks present.
Rejected: Treating any file containing the section as loaded. The delegation text itself is written so it works from `AGENTS.md` for tools that read it.

## Skills are written for Agent Skills, not Claude Code alone

Decision: Skills live in the top-level `skills/` directory in the Agent Skills format, describe what to do rather than Claude Code tool names ("delegate to a subagent if available, else do it yourself"), and use bash-only scripts. Claude Code specifics are confined to the plugin manifest and the tests.
Reason: Only Claude Code can be tested today, but the skills should travel to other tools without a rewrite.
Rejected: Tool-name-based instructions and Claude-specific scripts or hooks. Cost: outcomes are described abstractly, so some wording is longer.

## Only three Compound Engineering skills, pinned by tag and commit

Decision: The marketplace offers `ce-code-review`, `ce-compound` and `ce-noslop` individually, not the whole Compound Engineering plugin. Each is pinned by tag and by the tag's commit SHA, and the vendoring script checks that the tag still points at that SHA.
Reason: The whole plugin brings six skills overlapping with Superpowers, which would split control; Cartonaut needs only these three. The tag is lightweight and can be moved upstream, so the SHA is the stricter pin, with the tag kept for readability.
Rejected: Depending on the full plugin; pinning by tag only; declaring plugin dependencies, because prerequisites are checked at run time by `setup`. Cost: one more value to bump on upgrade; a test keeps the manifest and the script in agreement.

## Evals grade meaning, and resumed-execution fixtures replace recorded histories

Decision: Graders that judge a record or guide use an LLM judge on meaning (for example "the decision is recorded with a reason"), not regexes on wording. Cases that test completion steps start from a resumed execution (scaffolded TASKS and ledger with every task complete, prompted to resume) rather than from the history of an inline change. Review-guide fixtures start from a stale spec and keep the decisions file.
Reason: A Decision/Reason/Rejected entry rewrites the original ruling, so regexes tested wording rather than behavior. A history of an inline, no-plan change told the model there was no plan or ledger, which made skipping spec defensible, while a resumed execution fired spec reliably. An up-to-date spec read as "finish steps already done" and the steps were skipped.
Rejected: Regexes on text; spec cases built from inline-change histories. Cost: a judge call per run with some noise (a known flake rate of roughly one run in six on a few cases), and longer, pricier runs.

## Scenario scripts run unrestricted agents in throwaway fixtures

Decision: `tests/delegation/run.sh` and `tests/e2e/single-repo.sh` run `claude -p` with `--permission-mode bypassPermissions`, in a fresh `mktemp -d` fixture, with project and local settings only and `--strict-mcp-config`. The README warns that they run an unrestricted agent and should be run only on a machine where that is acceptable.
Reason: The scenarios need git, bash and file writes that an allowlist cannot confine to one directory, and Superpowers' own `claude -p` tests do the same. The fixture path is unpredictable so a pre-created directory cannot plant settings.
Rejected: A tool allowlist; a fixed, timestamped fixture path. Cost: a test agent that could touch files outside the fixture.

## Recorded eval histories are scrubbed of paths and personal data

Decision: Recorded `history.jsonl` fixtures have absolute paths replaced with `.`, the account email replaced with a placeholder, and the user name removed from replayed listings. Histories that must show a particular layout (a nested worktree set) are edited to match their scaffold.
Reason: The histories are committed and published. The sandbox also blocks the original temporary paths, and a transcript's meaning does not depend on them.
Rejected: Committing raw recordings. Cost: histories no longer show where the first turn ran, and plan histories were edited by hand rather than re-recorded, so older commits still hold the data unless history is rewritten.

## Version numbers live only in the files that pin them

Decision: The README and the other docs name no exact upstream version, tag or commit; the README states only the major Superpowers version required (v7). They point to `scripts/vendor-upstream.sh` and `.claude-plugin/marketplace.json`, which hold the pins, and `tests/pins.test.sh` checks only those two.
Reason: Every upgrade otherwise meant rewriting prose in several places, and a test that required the README to repeat the pin turned that chore into a failing build.
Rejected: Stating the versions in the README and testing that it agrees. Cost: a reader has to open a file to see which versions Cartonaut targets.
