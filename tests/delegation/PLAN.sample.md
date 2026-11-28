# PLAN: `--shout` flag for greet.sh

Work location: this checkout (`@FIXTURE_DIR@`), branch `feature/shout`. The user asked for no separate worktree, so none is created.

## 1. Purpose

Let `greet.sh` print its whole greeting in upper case, so `greet.sh --shout Ann` prints `HELLO, ANN`.

## 2. Requirements

- `greet.sh --shout NAME` and `greet.sh NAME --shout` both print the greeting in upper case, name included.
- `--shout` with no name prints the upper-cased default greeting.
- Without `--shout`, behavior is unchanged.
- The user's own example shows the shouted form as `HELLO, ANN`. The current script prints `Hello, NAME` with the comma, so the shouted output is that string upper-cased.

## 3. Non-goals

- No other flags, no `--help`, no long/short alias (`-s`).
- No change to the unshouted greeting text or default name.

## 4. What would make it a failure

- Any change to the output without `--shout`.
- `--shout` being taken as the name (e.g. `Hello, --shout`).
- Upper-casing only the "Hello" or only the name.

## 5. Design direction

Approaches considered:

1. **Loop over the arguments** and pick out `--shout`; the first other argument is the name. Plain bash, no external tools, works in either order. **Chosen.**
2. `getopts`. Rejected: it does not handle long options, so `--shout` would need a workaround.
3. Always take the name from `$1` or `$2` by position. Rejected: fragile, and it breaks when the flag is absent.

Shape: parse args into `shout` (bool) and `name` (default `world`), build `Hello, $name`, and if `shout` is set convert it to upper case with `${msg^^}` or `tr '[:lower:]' '[:upper:]'`, then `echo`. The `tr` form is chosen as my call. macOS ships bash 3.2, where `${var^^}` is unavailable, and the shebang is `#!/usr/bin/env bash`.

Usage comment at the top is updated to `greet.sh [--shout] [NAME]`.

## 6. Decisions that need agreement

None. The user has marked the requirements as final.

## 7. Decisions left to the implementer

- Exact parsing code, and how the name is picked if several non-flag arguments are given. The existing script uses only `$1`, so use the first non-flag argument.
- Whether to add a small test script. A few shell assertions are welcome but not required.

## 8. Checks before the breakdown

None. No spikes are needed.

## 9. How the work is finished

Commit on `feature/shout` in this checkout. No worktree, and no merge or PR unless the user asks.

## 10. Exit criteria

- `bash greet.sh Ann` prints `Hello, Ann`.
- `bash greet.sh` prints `Hello, world`.
- `bash greet.sh --shout Ann` and `bash greet.sh Ann --shout` both print `HELLO, ANN`.
- `bash greet.sh --shout` prints `HELLO, WORLD`.
- The commands above are run, and their output is checked against these lines.
