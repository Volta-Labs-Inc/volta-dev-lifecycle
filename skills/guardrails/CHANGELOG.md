# Changelog: guardrails

## 0.2.0 (16 Dec 2026)

Three fixes from the first real use, on the lifecycle's own repository.

- A project's own `production_commands` are added to the built-in ones. Before, listing one replaced the built-in list without saying so. An existing settings file that repeats the built-in ones keeps working.
- When install cannot write a file, it sets up the other layers, says which file and which layer is off, and ends with a failure. It used to crash. The usual cause is an agent's sandbox protecting `.claude/settings.json`.
- Install names any file git ignores in the repository and prints the `git add -f` command that adds it.

## 0.1.0 (12 Dec 2026)

- First version. One script, `guard.py`, blocks credentials reaching git, a fix rewriting its own failing test, commands that skip checks or override the repository's rules, and unapproved changes to production. It acts in the agent's session (Claude Code), at every commit (any tool) and on every pull request (GitHub). Not yet used on a customer project.
