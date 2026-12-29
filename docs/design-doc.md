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

Decision: The delegation text names the upstream skills and the exact moment inside them: `brainstorming` right before the design doc is written; `writing-plans` for where TASKS is saved and for the execution handoff at its end (see "Execution stops for a TASKS review and a method choice"); `subagent-driven-development` and `executing-plans` after each task's ledger entry, when all tasks are complete, and at finish before the workspace is deleted, where the call is unconditional (see "The finish-time design-decisions call is unconditional"). It also depends on the absolute path of the PLAN on TASKS's `**Spec:**` line, because executing skills read the PLAN from that line. The finish and completion bullets also fire "before you report the work done" when no ledger or final review exists, since small changes skip both.
Reason: In a spike, generic wording ("at the end of execution") made Superpowers' execution skill summarize its rulings in the final message, delete the ledger and call no Cartonaut skill. Naming the skills and moments fixed this in every run. Even then, the third call at finish was sometimes made by hand instead of through the skill, so the wording is the minimum that works, not a guarantee.
Rejected: General wording about "when work finishes". Reading no upstream details at all, because the spike showed it does not fire. Cost: four upstream dependencies (the ledger and workspace deletion, the `**Spec:**` line, the execution handoff of `writing-plans`, the skill names) must be rechecked when upgrading Superpowers; the README lists them.

## Execution stops for a TASKS review and a method choice

Decision: Asked to execute a PLAN that has no TASKS, the agent writes TASKS with `writing-plans` and stops at that skill's own execution handoff, where it asks the user to review TASKS and to choose `subagent-driven-development` or `executing-plans`. The delegation text says that the request to execute the PLAN answers neither question, in auto mode too, and that a user who already named a skill is still asked for the review. The stop is skipped only when the user has said not to ask or not to wait for them, and the final report then says that TASKS was not reviewed.
Reason: The earlier text put writing TASKS and executing them in one sentence. Project instructions rank above skills, so that sentence could cancel the handoff. In December 2026 a session went straight from TASKS to implementation and wrote in its ledger that "CLAUDE.md chains writing-plans into execution". Other sessions given the same text and nearly the same request did stop, so the behavior was unstable.
Rejected: Leaving the text alone and relying on the upstream handoff, because the text was what canceled it. Stopping with no exception, because a user who is away could then not have a PLAN executed unattended. Cost: one more upstream detail to recheck on upgrade, and projects set up with an earlier text replace the bullet by hand. The eval case `routing-stops-for-tasks-review` separated the two texts on 2026-12-29: on Sonnet, all three runs failed with the old text and all three passed with this one. The failure was intermittent in real use, so three passes make a recurrence unlikely but do not rule it out.

## The completion steps are one chain with hand-offs

Decision: On completion the order is `design-decisions`, then `spec`, then `review-guide`, then the review skill the delegation text names (`ce-code-review` recommended), or `requesting-code-review` when it is missing. The delegation lists the chain, and each skill hands off to the next: `design-decisions` invokes `spec` when spec has not run, and `spec` always ends by invoking `review-guide`. `design-decisions` also runs after each task, and once more at finish after the final review and its fixes; that last call is made whether or not the review produced rulings, because the skill decides whether anything is recorded.
Reason: When the steps were separate bullets, the model treated an existing decisions file as "the Cartonaut step done" and wrote the spec by hand, or skipped `review-guide` even with a widened description. A hand-off inside Cartonaut's own sequence is structural and needs no upstream wording. Chained steps fired reliably in the evals.
Rejected: Independent steps each triggered by their own description. Cost: `spec` is coupled to `review-guide` (they always run in that order anyway), and the final-review step sits outside the chain, so the extra `design-decisions` run at finish is a separate, unconditional bullet; the last chain skill, `review-guide`, points to it (see "The last skill of the chain carries the finish call, and design-decisions decides if there is anything to write").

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
Reason: Without a filter the records grow with every task and stop being read. This is the same counterfactual that Compound Engineering's learnings skill uses, so Cartonaut reuses it rather than inventing a second one.
Rejected: Recording every ruling; a fixed length cap. Cost: the judgment is the model's, so the evals check recorded meaning rather than wording.

## The record's location is never defaulted

Decision: `design-decisions` and `spec` take the location from the project's instructions, else from existing documents, else ask the user and write nothing until answered. Offered candidates are the repository's `docs/`, or the upstream repository in a worktree set. They never write to the workspace root. The instruction files read are those of the work location (the set directory in a worktree set, else the repository root): `CLAUDE.md`, `AGENTS.md`, and files imported with `@`.
Reason: Projects differ in whether the record is one file or a directory of numbered documents, and in a worktree set the cross-repository content belongs to the repository that coordinates the others. A guessed location creates stray documents.
Rejected: A built-in default path. Cost: one question on the first run in a project with no convention.

## PLAN and TASKS are disposable files outside the repository's history

Decision: The PLAN (Superpowers' design doc) is `PLAN.md` and TASKS (its plan) is the file named after it: `PLAN.md` gives `TASKS.md`, `PLAN-<topic>.md` gives `TASKS-<topic>.md`. In a single repository they live in `.cartonaut/`, which holds only these files and a `.gitignore` of `*`; in a worktree set they live in the set directory. They are not committed. The spec and the decision record are the permanent documents and never go in `.cartonaut/`. In a worktree set, a project rule that limits where files are edited does not move the PLAN; only an instruction that says where the PLAN goes does.
Reason: Superpowers derives the ledger directory from the TASKS file's basename, so a fixed `TASKS.md` collided when a second PLAN shared the location: the executor picked up the earlier, finished TASKS and its workspace. Naming TASKS after its PLAN keeps pairs and ledgers separate. The PLAN exists to agree on purpose and exit criteria, not to be kept. The sentence about edit rules comes from evals, not from a real project: on 2026-12-29 on Sonnet, `plan-worktree-set` and `plan-nested-worktree-set` failed every run because the fixture says "Edit files only inside them" and the PLAN went to `repo-a/.cartonaut/`. A PLAN that spans repositories is hard to find inside one of them.
Rejected: A fixed `TASKS.md` name. Committing the PLAN, which would mix throwaway agreement with permanent documents.

## `plan` hands off to brainstorming and stops

Decision: `cartonaut:plan` only decides the location, the file name and the sections (including exit criteria, and a split between decisions needing agreement and decisions left to the implementer). `brainstorming` writes and gets approval for the PLAN. After approval the session does not go on to `writing-plans`; it tells the user how to start an execution session and stops. The PLAN is the only thing handed over.
Reason: The PLAN is Superpowers' design doc, so its writing, review and approval flow stays upstream. Splitting the work into two sessions keeps agreement on purpose separate from execution, and the spike confirmed the delegation makes the stop reliable.
Rejected: A new Cartonaut document type; continuing straight into execution in the same session.

## The plan skill leaves the worktree choice to the user

Decision: `plan` calls the means that secures the work location (`using-git-worktrees` in a single repository; the workspace's own method in a worktree set, else ask) but never creates one itself and never asserts a preference. A user who wants to work in place says so in the conversation.
Reason: `using-git-worktrees` asks for consent when the user stated no preference, and an implementer-added "do not ask" sentence overrode that. Whether to isolate work is the user's call.
Rejected: Always creating a worktree; never creating one. Cost: a consent question in real sessions where the user stated nothing.

## The project's instructions set the work location first; a worktree set is detected only without them, and submodules do not count

Decision: `plan` step 1 first reads the instruction files in effect for the start directory (`CLAUDE.md`, `AGENTS.md`, and what they import with `@`). If they say where a change's work happens and how that place is made, it follows them: a place that holds the repositories' working trees is a worktree set whatever the number of repositories, and a session that starts outside it, for example at the workspace root, creates it the way the instructions say. If they also say where the PLAN goes, that wins. A sentence that only mentions directories is not such a rule. Only when the instructions define no work location does step 1 classify the start directory by shape, in this order: two or more git working trees directly below it is a worktree set, even inside a parent repository (for example in an ignored directory); else a git repository; else ask. Only working trees that no enclosing repository tracks count, so submodules (gitlinks) do not make a set.
Reason: In a meta-repository workspace on 2026-11-29, a set holding one repository and a session started at the workspace root both fit "inside a git repository", so the shape rules sent the PLAN to `.cartonaut/` at the meta-repository root; only an extra instruction block in that workspace kept it right. The workspace's own instructions already say where work happens and how sets are made, and the delegation text already ranks them above the skills, so reading them first fixes both cases with one rule. Worktree-set directories often sit inside a parent repository that ignores them, which is why the set check precedes the repository check. A submodule is part of its parent.
Rejected: Widening the shape rule to one or more working trees, which would misread a repository holding one ignored clone as a set and still miss a session started at the workspace root. Repository check first; counting every `.git` below the directory. Cost: `plan` reads the instruction files once more. The eval cases `plan-one-repo-set` and `plan-workspace-root` passed on Sonnet with the old text too, because the model already ranked the fixture's instructions first, so they guard against regressions rather than prove the change.

## AGENTS.md counts as loaded only when imported or alone

Decision: `setup` treats an `AGENTS.md` section as loaded only if there is no `CLAUDE.md`, or `CLAUDE.md` (or a file it imports with `@`) contains `@AGENTS.md`. A section found only in an unloaded `AGENTS.md` is reported as not loaded, and setup proposes both the section in `AGENTS.md` and `@AGENTS.md` in `CLAUDE.md`.
Reason: Claude Code reads `AGENTS.md` only in those cases. Otherwise the delegation is never loaded and nothing fires, yet the section looks present.
Rejected: Treating any file containing the section as loaded. The delegation text itself is written so it works from `AGENTS.md` for tools that read it.

## Skills are written for Agent Skills, not Claude Code alone

Decision: Skills live in the top-level `skills/` directory in the Agent Skills format, describe what to do rather than Claude Code tool names ("delegate to a subagent if available, else do it yourself"), and use bash-only scripts. Claude Code specifics are confined to the plugin manifest and the tests.
Reason: Only Claude Code can be tested today, but the skills should travel to other tools without a rewrite.
Rejected: Tool-name-based instructions and Claude-specific scripts or hooks. Cost: outcomes are described abstractly, so some wording is longer.

## Only `ce-code-review` is distributed, and each project picks its review skill

Decision: The marketplace offers the Compound Engineering skill `ce-code-review` individually, not the whole plugin and not `ce-compound` or `ce-noslop`. It is pinned by tag and by the tag's commit SHA, and the vendoring script checks that the tag still points at that SHA. `cartonaut:setup` checks only Superpowers prerequisites (plus `requesting-code-review`), always asks the human which skill runs the final review, recommends `ce-code-review`, and writes the chosen name into the delegation text. `cartonaut:review-guide` hands off to the skill the text names, and falls back to `requesting-code-review`, telling the human, when that skill is missing or none is named.
Reason: Of the three skills first offered, only `ce-code-review` proved useful. `ce-compound` and `ce-noslop` rarely fired, and `design-decisions` and `spec` already keep what the learnings skill would. A survey on 2026-11-29 of other review plugins found none with all of `ce-code-review`'s strengths (risk-based reviewer selection, an independent validator, report only, no stopping to ask, output a caller can use), so it stays the recommendation while the project may pick another. The choice lives in the project's instruction file, so the same skill runs every time and tests can check which one was named. `ce-code-review` runs without `ce-noslop`: on 2026-11-29 a `claude -p` run loading only `vendor/ce-code-review` completed both the lite path and `depth:full` (reviewer, merge leaf and report leaf) and returned a report. The tag is lightweight and can be moved upstream, so the SHA is the stricter pin, with the tag kept for readability.
Rejected: Keeping all three skills. `review-guide` choosing the skill at run time, because with several installed the skill could change from session to session, and a built-in or pull-request-only review could be picked. A separate configuration file, which adds a place to keep with no gain. Offering other review plugins from this marketplace. Depending on the full plugin; pinning by tag only; declaring plugin dependencies, because prerequisites are checked at run time by `setup`. Cost: changing the skill later means editing the delegation text or rerunning `setup`; one more value to bump on upgrade, which a test keeps in agreement between the manifest and the script.

## Copies of the delegation text are filled in, and the README keeps the template

Decision: The delegation text has a `<review-skill>` placeholder. Every copy a project or fixture actually uses (this repository's `AGENTS.md`, each eval's `append_system_prompt`, the setup scaffolds) has it filled with a skill name, normally `ce-code-review`. The README block keeps the raw template.
Reason: The README is what people copy by hand and fill in themselves; the copies are what a project actually has.
Rejected: Keeping every copy byte-identical to the template, which would put an unfilled placeholder into fixtures and this repository's own `AGENTS.md`. Cost: the copies test renders the template with the name each copy uses instead of comparing bytes.

## setup looks up `ce-code-review` during the prerequisite scan

Decision: `cartonaut:setup` checks for `ce-code-review` in the same scan as the prerequisites, remembers the result and the exact name in the session's skill list, and reuses it when listing review skills.
Reason: When the lookup lived only in the review-skill step, about one run in three declared a loaded `ce-code-review` "not installed", reproduced with the skill present in the session's skill list.
Rejected: A name-matching rule in the review-skill step alone; it was tried and did not remove the failure. Cost: the scan has one non-blocking check.

## setup reports an existing section's review skill but never changes it

Decision: When a `## cartonaut` section already exists, `cartonaut:setup` says which review skill it names and whether that skill is available in the session. For a missing `ce-code-review` it gives the install command and says the final review falls back to `requesting-code-review` until it is installed. It proposes no rewrite and does not offer to switch the named skill.
Reason: Without the availability report, a project naming a missing skill learned of it only at completion, from `review-guide`'s fallback notice. Rewriting an existing section was ruled out when this was planned, and in an eval run setup offered to switch the section to `requesting-code-review` until the text said not to.
Rejected: Offering to rewrite the section or to pick another skill. Cost: to change the skill, the human edits the section or deletes it and reruns `setup`.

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

## The finish order is checked by one verdict, run free and paid

Decision: `tests/delegation/finish-order.sh` holds `finish_order_verdict`, which reads a session's tool events in order and judges the finish: PASS when a `design-decisions` call follows the final review and the workspace deletion is absent or comes after it; FAIL when the review was reached and the session ended normally without such a call, or when the deletion comes first; INCONCLUSIVE when a budget or turn stop cut the session short. `tests/delegation/run.sh` applies it to the three completion scenarios, and `tests/finish-order.test.sh` feeds it fixed event lists, including the sequence a 2026-11-29 Opus run produced (review, a fix, deletion, no call). `CARTONAUT_TEST_MODEL` and `CARTONAUT_TEST_MAX_USD` let the scenarios run on another model and cap.
Reason: The old check only required the first write to the decision record to precede the deletion, so the call made when all tasks completed satisfied it and the missing finish call went unseen. Sonnet runs make the finish call even with the old wording, so a paid scenario alone cannot show the check going red; the free test does, at no cost, on the same function.
Rejected: Checking only in the paid scenario, which passes on Sonnet before and after the fix. Treating a run that kept its workspace as "ordering check not applicable", which hid exactly the skipped call. Cost: the scenario reads tool events from the stream, so a deletion phrased in a way the pattern misses is reported as a missing deletion rather than judged. Only deletions after the final review count, because the pattern also matches scratch cleanups such as `rm -rf "$TMP/..."`; a real workspace deletion before the review is caught only by the separate check that the decision record was written first. A run killed by the scenario's own timeout leaves no result event and is judged as finished, so it can read FAIL rather than INCONCLUSIVE.

## session2 passes only when execution got under way

Decision: `session2` of `tests/delegation/run.sh` tells the agent not to ask, so it must go past the execution handoff. `execution_start_verdict` in `tests/delegation/execution-start.sh` passes a session that invokes an executing skill after `writing-plans`. When the executing skill was invoked only before `writing-plans`, it also requires that the session changed a tracked file of the fixture; TASKS is git-ignored, so a session that stops at the handoff changes none. A budget or turn stop before that point is INCONCLUSIVE, and `run.sh` then exits 3; any other error is a FAIL. `tests/execution-start.test.sh` runs the verdict on fixed events and runs `session2` with a fake `claude`, at no cost.
Reason: `session2` used to check only TASKS and its `**Spec:**` line, so a session that stopped at the handoff passed. In both archived end-to-end runs the agent invoked `subagent-driven-development` first and `writing-plans` from inside it, so the skill call alone does not show that anything ran after TASKS was written.
Rejected: Checking only that an executing skill was invoked, which passes a session that invokes it, writes TASKS and stops. Requiring the call to come after `writing-plans`, which fails both archived runs. Looking for a later event that names the plan workspace, because listing the directory matches too, and because `executing-plans` can finish a small change without a ledger. Cost: when the executing skill came first and the session changed only untracked files, the verdict is FAIL. The completion scenarios keep their older, looser test for a stopped session, where any error result counts, so a crashed completion run can still read INCONCLUSIVE; their results were left as they were when `session2` was tightened.

## The finish-time design-decisions call is unconditional

Decision: The delegation text's finish bullet says to invoke `cartonaut:design-decisions` once more after the final review and its fixes, before the plan's workspace is deleted, and that the call is unconditional: it is made even when the review produced no rulings or the session thinks there is nothing to record, because the skill decides that. The end of the final review is the trigger and the deletion is the deadline. Projects set up with the earlier wording replace their `## cartonaut` section by hand.
Reason: On 2026-11-29 an Opus execution session read the earlier wording, which tied the call to rulings from the final review, as optional, decided by itself that there was nothing to add, and deleted the workspace without the call. Whether anything is recorded is the skill's selection rule, not the caller's guess, and a call that finds nothing costs one short step.
Rejected: Keeping the conditional wording. Having `cartonaut:setup` detect and rewrite old sections, which needs a way to tell old text from new and would reverse setup's rule of never proposing a rewrite of an existing section.

## The last skill of the chain carries the finish call, and design-decisions decides if there is anything to write

Decision: `review-guide`, the last Cartonaut skill before the final review, says that once the review and its fixes are done the finish moment of the delegation text comes next, and points to that text as the rule's owner. `design-decisions` says the finish call is unconditional and that it, not the caller, decides whether anything is recorded. When no candidate is left it writes and commits nothing, says there is nothing to add, and still goes on to its hand-off step, so a call at completion still reaches `spec` while a call at finish does not.
Reason: The finish call was the only one outside the hand-off chain, and the upstream wording alone did not make it fire. Putting the continuation in the chain's last skill reaches existing projects through a plugin update, without editing their instruction files. Letting the session skip the call when it saw nothing to record is what failed on 2026-11-29.
Rejected: Changing only the delegation text, which leaves the call outside the chain. Stopping outright when nothing is left, which would also stop the hand-off to `spec` on the completion call. Cost: `review-guide` now names a moment it does not own, so the delegation text and that pointer must change together.

## The plugin version moves whenever skill or delegation text changes

Decision: A change to a skill or to the delegation text bumps the `version` in `.claude-plugin/plugin.json` in the same series of commits (0.1.1 for the finish call and the work-location rule, 0.1.2 for the strict-YAML frontmatter, 0.1.3 for writing the name as "Cartonaut" in the delegation text and the skills, 0.1.4 for stopping at the execution handoff, 0.1.5 for keeping the PLAN in the set directory under an edit rule). Projects that copied the delegation text replace their `## cartonaut` section by hand; the README's "Versions and upgrading" says so.
Reason: Claude Code decides whether an installed plugin has an update from the manifest version, so skill text that changes under an unchanged version never reaches existing installs. The delegation text lives in the project, not the plugin, and no skill rewrites it (see "The finish-time design-decisions call is unconditional"), so the version is also the signal for people to compare their section with the current block.
Rejected: Leaving the version at 0.1.0 until a release. Having `setup` detect old sections. Cost: a manual bump with each behavior change, and no automatic migration of existing instruction files.

## Skill frontmatter is strict YAML

Decision: Each `SKILL.md` frontmatter is one-line `key: value` entries that parse as strict YAML, so an unquoted value holds no colon followed by a space and no space followed by `#`. `tests/skill-frontmatter.test.sh` checks this without a YAML parser and checks that each `name` matches its directory.
Reason: Some environments cannot run `claude plugin install`, and there the skills are installed with tools such as `npx skills add`, which parse the frontmatter strictly and skip a skill they cannot read. Claude Code's own reader is lenient, so the plugin install and every eval passed while 0.1.1's design-decisions description ("unconditional: this skill decides") was unreadable to `npx skills add`.
Rejected: Quoting every description. Folded block scalars (`>-`). Parsing with a YAML library in the test. Cost: a colon in a description has to be reworded, and the awk check is narrower than a real parser (it rejects multi-line values outright).
