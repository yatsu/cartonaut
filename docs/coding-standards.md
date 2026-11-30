# Coding Standards

Review criteria for every change in this repository: skills, the delegation text, scripts, tests, evals and docs. Authors follow `AGENTS.md`; reviewers grade against this file. Terms are used as [concepts.md](concepts.md) defines them, and the reasons behind several rules are in the [Design Doc](design-doc.md).

## What counts as a finding

Raise a finding only when all of these hold:

- It reproduces on the change as it stands, and the change introduced it or made it worse.
- The rule it cites covers the file it is raised against.
- The Design Doc does not already record it as a deliberate cost. If it does, argue with that entry instead.
- A claim about how Claude Code, Superpowers or Compound Engineering behaves is backed by a run, `--help` output or the pinned upstream source, not by memory or general documentation.

When a second finding lands on the same piece of prose or the same check, stop patching cases. Ask for the condition to be restated or for the approach to change.

## Stay a thin add-on

- A change adds a step to an upstream workflow or a document upstream lacks. It does not re-implement brainstorming, planning, execution, TDD, debugging, code review or learning capture.
- A change that depends on an upstream detail names it as an execution point in the delegation text and in the README's upgrade checklist. A dependency on upstream internals that is in neither place is a finding.
- No hooks, and no script reads Claude Code environment variables.
- A skill never overrides an upstream question that belongs to the user, such as the consent question before creating a worktree. A user's preference comes from the conversation, and an eval expresses it in the case's history.

## Skills

- Skills follow the Agent Skills format. They say what to do ("delegate to a subagent if one is available"), not which tool to call. Scripts are bash only.
- A skill's `description` states when it fires, written as the condition an agent checks. Each behavior that must fire has an eval case that checks it fires and, where a neighboring request should not trigger it, one that checks it does not.
- A skill's frontmatter is strict YAML: one-line `key: value` entries, and an unquoted value never holds a colon followed by a space or a space followed by `#`; reword it or quote the value. Installers other than Claude Code, such as `npx skills add`, use a strict parser and skip a skill they cannot read. `tests/skill-frontmatter.test.sh` checks it.
- Every path through a skill ends in a written result, a hand-off, a question to the user, or a stop that names what is missing. A path that can run unattended does not end on a question.
- A step that writes or commits says where, and that location comes from the project's instructions, existing documents or the user. A skill never picks a default location.
- `cartonaut:setup`, and any step that edits an instruction file, changes nothing without the user's agreement. A missing prerequisite stops the skill before any edit.
- A skill in the completion chain ends by invoking the next one, and says how control continues after it.

## One text, one owner

- `skills/setup/references/delegation.md` owns the delegation text. The README block is the template itself, with `<review-skill>` left in, and `tests/readme.test.sh` checks it byte for byte. The other copies are the template with `<review-skill>` filled in with a skill name: the `append_system_prompt` of every eval case, the setup scaffolds and this repository's `AGENTS.md`. `tests/delegation-copies.test.sh` checks each against the rendered template. A change to the text updates every copy in the same commit, and both tests pass.
- The Compound Engineering pin is stated in `.claude-plugin/marketplace.json` and `scripts/vendor-upstream.sh`, and the Superpowers version in `scripts/vendor-upstream.sh`. A change to one changes the other, and `tests/pins.test.sh` passes. The README and other docs point to these files instead of repeating exact versions; the README names only the required Superpowers major version.
- A rule that several skills share has one owning statement, and the others point to it. A paraphrase kept next to its owner drifts from it.
- A restated count ("five skills", "the one Compound Engineering skill", "at most 10 places") is checked against its source whenever the source changes.

## Docs follow behavior

- A change that makes a statement in the README untrue updates the README in the same commit. That covers the skill table, prerequisites, install commands, where documents go, the upgrade checklist and test commands.
- A new, renamed or retired term updates [concepts.md](concepts.md).
- A decision that passes the selection rule, from a ruling or from the conversation, gets a Design Doc entry with Decision, Reason and Rejected. Existing entries are corrected when they become untrue, not left beside a newer contradicting one.
- The PLAN, TASKS and the ledger are not committed, and no committed file depends on them.
- Markdown passes `markdownlint-cli2` with `.markdownlint.yaml`.

## Tests and evals

- A check that cannot fail is worse than none. Each new check goes red on the regression it guards against, and a count of zero, an empty log or a missing file fails rather than passes.
- A test that needs something absent (an upstream checkout, `claude`, network access) prints SKIPPED and exits 0. Everything else that goes wrong is a FAIL. A scenario cut short by a budget or turn limit reports INCONCLUSIVE, never PASS.
- Graders that judge a written record or guide use an LLM judge on meaning, not a regex on wording. Whether a skill fired is graded from the tool call, for example `tool_used` with `input_match` on `Skill`.
- An LLM grader with `focus: trace` sees only the start and end of a long run. What it must see goes in the final message, and the grader uses `focus: last_message`.
- A fixture tells a consistent story. Its scaffold, history and documents agree with each other and with what its code does when run. Cases for completion steps start from a resumed execution, not from the history of an inline change.
- Committed histories contain no absolute paths, no account email and no user name.
- Scenario tests create their fixture with `mktemp -d`, write stream logs and stderr to separate files, bound each `claude -p` call with a budget and a timeout, and run unrestricted agents only inside that fixture.
- Shell code builds commands as arrays, never as a string to be split.
- Tests run on bash 3.2 and write only inside their own temporary directory, except `tests/vendor-upstream.test.sh`, which rewrites `vendor/` by design.
