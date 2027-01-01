# Changelog: guardrails

## 0.7.0 (1 Jan 2027)

Add a read-only assessment of existing behavior, tests and formal proof coverage. Resolve the verification guide from the latest stable release, verify its archive and disclose offline fallback. Use the assessment during first-time verification planning.

## 0.6.0 (31 Dec 2026)

Check and install required tools, keep working installations, prepare additional project dependencies and report the versions used. Test the solver against a correct and a broken example. Stop before behavior checks when preparation fails. Upgrade the original workflow without replacing custom workflows.

## 0.5.0 (31 Dec 2026)

Use a checked delivery plan to install local checks and a GitHub workflow. Keep stronger requirements and refuse conflicting workflows. Check the full project before reporting proof for a single issue.

## 0.4.0 (31 Dec 2026)

Identify missing project checks for Enhanced and Formal work, including required financial proofs and checks that the verified calculation reaches the build.

## 0.3.0 (25 Dec 2026)

- A person now approves any git command that would throw away work git cannot get back: a hard reset, a checkout, switch or restore over uncommitted edits, a forced clean, dropping a stash, and force-deleting a branch or working copy that holds the only copy of something. It asks only when there is something to lose.
- A person approves wiping a linked or remote Supabase database (`supabase db reset --linked` or `--db-url`). Resetting the local one still goes through.
- Two ways past the existing blocks are closed. A `#` inside a web address hid the rest of the line, so `--no-verify` after it was missed. Redirecting the output of a bare `git push` from the default branch hid the push.
- A command that starts with `cd` is now checked in the folder it moves to.
- Projects that already have the guardrails keep their own copy of the script, so they get these rules only when a person installs again.

## 0.2.0 (16 Dec 2026)

Three fixes from the first real use, on the lifecycle's own repository.

- A project's own `production_commands` are added to the built-in ones. Before, listing one replaced the built-in list without saying so. An existing settings file that repeats the built-in ones keeps working.
- When install cannot write a file, it sets up the other layers, says which file and which layer is off, and ends with a failure. It used to crash. The usual cause is an agent's sandbox protecting `.claude/settings.json`.
- Install names any file git ignores in the repository and prints the `git add -f` command that adds it.

## 0.1.0 (12 Dec 2026)

- First version. One script, `guard.py`, blocks credentials reaching git, a fix rewriting its own failing test, commands that skip checks or override the repository's rules, and unapproved changes to production. It acts in the agent's session (Claude Code), at every commit (any tool) and on every pull request (GitHub). Not yet used on a customer project.
