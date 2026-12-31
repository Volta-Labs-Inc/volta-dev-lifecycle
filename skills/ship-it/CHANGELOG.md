# Changelog: ship-it

## 1.5.0 (31 Dec 2026)

Check the candidate against the delivery plan and reviewed results before publication. Rerun formal proof for deterministic financial calculations even on a hotfix.

## 1.4.0 (23 Dec 2026)

- Tests against the latest default branch just before merging (Step 11). If other work has merged since the tests ran, it brings that work in, re-runs the build and tests on the combined code, and repeats the security gate when both sides touch data access. It stops if the combination fails, or if the default branch keeps moving after two retests. When a second person has already approved the change, it tests the combination without adding a commit, so the approval still stands.
- Merges only the commit it tested: GitHub refuses if the pull request has changed since.
- The final report has a new `Base` line.

## 1.3.0 (12 Dec 2026)

- A change that affects who can reach data, that the repository has asked someone to review, or that touches a path the project marks ask-first now waits for a second person's approval on the pull request before it merges (Step 11). The agent's own review never counts. The user can waive it, with a recorded reason, only on a repository they administer. Routine changes still merge on green checks. On a repository the user does not administer, every change waits for a second person unless its owner has agreed that routine changes merge on green checks.
- Every ship checks each commit on the branch for credentials and committed environment files, where the repository has the guardrails (Step 5). A finding stops the ship.

## 1.2.0 (28 Nov 2026)

- Card work is VERIFIED only with a live check in Claude and in ChatGPT and a record of what Claude Code's assistant received, for every card.

## 1.1.0 (26 Nov 2026)

- Reviews the pull request before merging (new Step 10A). It fixes the defects the approved scope already decides, test-first, and gets the checks green within two fix rounds. It asks you about any choice the scope leaves open, such as a rounding rule, and holds the merge until you answer. One summary comment on the pull request records what was fixed and what was left.
- Later live checks are recorded as a new production verification comment in the same format, so the next session can read them.

## 1.0.0 (19 Nov 2026)

- First release in the Volta AI Development Lifecycle repository.
