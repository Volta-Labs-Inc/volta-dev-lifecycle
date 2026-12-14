# Changelog: guardrails

## 0.1.0 (12 Dec 2026)

- First version. One script, `guard.py`, blocks credentials reaching git, a fix rewriting its own failing test, commands that skip checks or override the repository's rules, and unapproved changes to production. It acts in the agent's session (Claude Code), at every commit (any tool) and on every pull request (GitHub). Not yet used on a customer project.
