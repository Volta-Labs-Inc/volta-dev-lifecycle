# AI Solution Development Lifecycle

Eleven agent skills that take a piece of customer work from an agreed problem to a verified change in production and a measured result, and bring what goes wrong afterwards back in as new work. This repository is the one place they are edited. Volta's own sessions use them straight from here, and builders download them from the [releases](https://github.com/Volta-Labs-Inc/volta-dev-lifecycle/releases).

The guide, with a plain-English description, version and download link for each skill, is at https://docs.voltaeffect.com/builders/ai-development-lifecycle (built from `docs/index.html`).

## Verification levels

For an existing project, run [`/guardrails assess`](skills/guardrails/assessment.md) to find gaps before making changes. Add a feature name to narrow the review. The agent checks the latest published verification guide, traces behavior through the code and recommends a first experiment. An offline review uses the installed guide and flags unconfirmed freshness. The assessment makes no changes.

Choose a level for each requirement during scoping. **Every deterministic financial calculation requires Formal verification**, even a one-line fix. If the same inputs and rules always produce the same monetary result, the rule applies.

| Level | Example | What to verify |
|---|---|---|
| Standard | Show a saved invoice amount | Test the behavior and compare the amount in the running application with the saved record. |
| Enhanced | Import each invoice once | Add duplicate rows, reordered inputs and interrupted retries to the Standard checks. Confirm that each invoice still appears once. |
| Formal | Calculate the outstanding balance | Add a machine-checked proof to the Enhanced checks. Show that the verifier rejects a deliberately broken calculation and that the application uses the verified calculation. |

Record the level and expected result in the product contract. Describe the checks in the delivery contract. For Formal work, define units, rounding, credits and how to handle missing inputs. Have an independent reviewer repeat the checks on the exact release candidate. Stop the release if required proof is missing, fails or covers a different calculation.

[Follow the worked examples and release checks](skills/scope/references/verification.md). The contract checker can reject inconsistent plans and incomplete or stale records. For Formal work the release check also reruns a trusted project check on the clean candidate. Require the verifier in project CI and reproduce the checks independently. Install the full set together. Older contracts remain readable. Revisit active work with `/scope` and `/document` to record the levels before building. Technical work without a product contract starts with `/document`.

Use [project verification setup](skills/guardrails/project-verification.md) to turn the checked delivery plan into a local command and a GitHub pull request check. The installer preserves stronger levels. Repository administrators decide which checks are required before merge.

## Quick start for builders

If Volta has asked you to build part of a customer project:

1. **Install the skills** (see Install below) and open your agent tool in the project's repository.
2. **Turn on the guardrails.** Run `/guardrails` once in the repository. It sets up automatic blocks that keep credentials out of git and stop a fix from rewriting its own test, and tells you what to ask the repository's administrator for.
3. **Connect to Sync.** In Claude, open Settings, then Connectors, then Add custom connector. Name it "Volta Sync" and paste `https://sync.voltaeffect.com/mcp`. Sign in with the email Volta has on file and the 6-digit code we send you. If no code arrives, ask Volta to check your email and stage.
   - **Claude Code:** run `claude mcp add --transport http volta-sync https://sync.voltaeffect.com/mcp`, then run `/mcp` in Claude Code and sign in the same way.
   - **Codex:** run `codex mcp add volta-sync --url https://sync.voltaeffect.com/mcp`, then `codex mcp login volta-sync` and sign in the same way.
4. **Work through discovery in Volta Sync.** Volta sets up the Solution Brief on the project in Sync and posts a welcome with what you have to start from and your discovery hours. Run `/solution-brief` and say what you'd build: it tests your idea against the material, ranks the risks worst first, drafts Gap and Experiment posts for the project, and saves discovery versions of the brief under your name. Nothing is posted or saved without your yes. Log the hours you use in Sync as you work, on the project page or from your AI tool, not in posts. You need the Sync connector and an AI tool that can save a file and run a command (Claude Code, Codex or Cursor). Without them, it gives you the brief as a file and the posts as text, and Volta saves for you.
5. **Wait for 1.0.** Volta answers your gaps, agrees each experiment and its hours, and saves version 1.0, "Approved to build". The build is time-boxed in 30-day sprints; each sprint becomes one piece of work.
6. **Write the product contract.** Run `/scope` on the next sprint. It reads the 1.0 brief from Sync and writes what must be true when you're done onto a GitHub issue.
7. **Write the delivery contract.** Run `/document` on that issue. It adds how you'll build it and how each requirement will be proved.
8. **Build it.** Run `/orchestrate` on the issue. It runs builder agents, checks their proof itself and comes back to you only for decisions.
9. **Ship it.** Run `/ship-it`. It commits, opens and merges the pull request, and confirms the change works in production.
10. **When something goes wrong after go-live,** run `/maintain`. It writes up the incident, bug or scan finding on a new GitHub issue, with the test that would have caught it. Once Volta has agreed the hours for the fix, that issue goes back to step 6.

Use `/grill-me` at any point to pressure-test a plan. To see what a finished issue looks like after steps 6 and 7, read [`examples/worked-example.md`](examples/worked-example.md).

**Good to know:** `/ship-it` merges a routine pull request itself once its checks pass. A change that affects who can reach data, or that the repository's owner wants reviewed, waits for a second person's approval first. On a repository you don't administer, every change waits unless its owner has agreed that routine changes merge on green checks. Agree with the customer how changes get reviewed before you use it on their repository.

## The lifecycle

Use them in this order. Each one hands its result to the next.

| Step | Skill | What it does |
|---|---|---|
| 1 | `/problem-brief` | Writes the one-page Problem Brief a customer confirms: the problem, how we will measure it and what done means. Volta-run. |
| 2 | `/solution-brief` | Keeps the short Solution Brief in Volta Sync: the problem and target, what we'll build and how people use it, the risks worst first, and the budget and time box. Its guide helps any builder test their idea against the discovery material, post gaps and experiments to the project, and save discovery versions; set-up, review and the build gate (1.0) are Volta-run. |
| 3 | `/scope` | Writes the **product contract** on the work's GitHub issue: outcome, who it is for, boundaries and numbered requirements. It says what, never how. One run per sprint. |
| 4 | `/document` | Writes the **delivery contract** under it: how the change will be built, and the tests and checks that prove each requirement. |
| Before building | `/guardrails` | Sets up automatic blocks in the project's repository, once: they stop credentials reaching git, stop a fix from rewriting its own failing test, and stop commands that skip checks or change production without a person's approval. They act in the agent's session, at every commit and on every pull request. It installs missing verification tools and prepares project packages locally and in CI. |
| 5 | `/orchestrate` | Runs one or more `/start-work` builder agents, re-checks their proof independently, and is your single point of contact until the work is verified. |
| – | `/start-work` | What each builder agent runs: builds against the contracts, test-first, and reports proof for every requirement. You rarely call it yourself. |
| 6 | `/ship-it` | Security checks, commit, pull request, merge, branch cleanup, then confirms the change works in production. |
| 7 | `/outcome-brief` | Writes the Outcome Brief a customer confirms once the work has been in use: whether the problem was solved against the target, what that did for the business, how much the solution is used and what happens next. Every number is labelled as a reading, an estimate or a verbal report. Volta-run. First version. |
| 8 | `/maintain` | Turns a production incident, a reported bug or a scheduled scan's finding into a Maintenance Report on a new GitHub issue: what happened, which approved requirement it broke, and the test that would have caught it. The issue goes back to `/scope`. After the fix ships, `/maintain close` shows that the test failed before the fix, passes now and stays in the project's checks. A person starts it; nothing runs by itself. First version. |
| Optional | `/grill-me` | Interviews you one question at a time about a plan you already have and pushes back on weak answers. Try it before `/scope` to test the solution brief's approach, before `/document` to challenge a risky technical approach, or whenever a decision feels shaky. Works in the Claude app too. |

The lifecycle is a loop. `/maintain` hands its report to `/scope`, so a problem found in live use goes back through steps 3 to 6 and leaves a permanent test behind.

Both contracts live on the work's GitHub issue, as its first two sections. A small script that ships with the scope skill, `skills/scope/scripts/contract.py`, writes and reads them and fingerprints the product contract, so builders stop if it changed after the plan was made.

## Asked, and enforced

A skill asks an agent to follow a rule. `/guardrails` stops the action when the rule is broken, in three layers that back each other up: in the agent's session (Claude Code), at every commit (any tool, and people too), and on every pull request (GitHub). The last one, once the repository's administrator makes it a required check, is the layer nobody on the project can skip. `skills/guardrails/SKILL.md` lists what is blocked and what the limits are.

## One edition, with skips

There is one version of each skill. Steps that need Volta's own systems (its operating database and `outwork` command, project context maps, Linear, the task hub, the orchestrate progress bar) say so at the start and are skipped, with an alternative where one exists, when those systems are not there. Supabase-specific database checks run only when the project uses Supabase.

## What you need

- **Claude Code or Codex**, or another agent tool that loads skills from a folder and can run sub-agents. `/grill-me` works anywhere, including the Claude app. The others need a terminal, git and GitHub.
- **git**, and the project in a **GitHub** repository.
- The **GitHub CLI (`gh`)**, signed in to an account that can read and write issues and pull requests on that repository.
- **Git and Python 3.9+** to start verification. The [dependency guide](skills/guardrails/project-verification.md#install-missing-dependencies) covers first use and private tool installations. Run `/guardrails deps` to repair missing tools. Project verification prepares dependencies automatically both locally and in CI.
- **For Formal work**, declare a verifier such as Dafny and supply a reviewed project check that reruns the proof, confirms the application uses it and rejects a deliberately broken calculation.
- The project's own **test runner** and build commands, documented in the repository so agents can find them.
- Credentials the project needs, provided the way the project documents (a `.env` setup or a secret manager). The skills never ask you to paste a secret into the chat.

Optional, used only when your project has them: Supabase (extra database security checks; the standard is in `skills/document/references/`), a hosting platform that deploys on merge, and browser automation in your agent tool for checking pages.

## Install

Download the full set from the [latest release](https://github.com/Volta-Labs-Inc/volta-dev-lifecycle/releases/latest) and unzip it into your agent tool's skills folder, keeping the skill folders side by side:

| Tool | Every project | One repository |
|---|---|---|
| Claude Code | `~/.claude/skills/` | `.claude/skills/` |
| Codex | `~/.agents/skills/` (older versions: `~/.codex/skills/`) | `.agents/skills/` |
| Cursor | `~/.cursor/skills/` | `.cursor/skills/` |

Keep them together. `/document`, `/orchestrate` and `/start-work` find the contract script at `../scope/scripts/contract.py`, and `/start-work` and `/ship-it` read the database security standard inside `document/`. Scope drafts not yet on GitHub are kept in `~/.local/state/scope-drafts/` unless `SCOPE_DRAFTS_DIR` says otherwise.

## Staying up to date

Click **Watch → Custom → Releases** on this repository to be told when a new version comes out. Each skill's `CHANGELOG.md` says what changed.

The easiest way to stay current is to clone the repository once and link the skills into your tool's folder, then update with `git pull`:

```bash
git clone https://github.com/Volta-Labs-Inc/volta-dev-lifecycle.git ~/volta-dev-lifecycle
for s in ~/volta-dev-lifecycle/skills/*/; do ln -s "$s" ~/.claude/skills/; done
```

Change `~/.claude/skills/` to your tool's folder from the table above. If you downloaded a zip instead, download the new one and replace the folders.

## Check it works

```bash
bash skills/scope/scripts/contract.test.sh
bash skills/ship-it/campsite.test.sh
bash skills/guardrails/guard.test.sh
bash skills/solution-brief/scripts/check_brief.test.sh
bash skills/maintain/scripts/check_report.test.sh
node --test skills/scope/scripts/card-check.test.mjs
```

All six run offline, against a stand-in for GitHub and throwaway local repositories, and should report 0 failed.

## Changing a skill

1. Edit the skill under `skills/<name>/`.
2. Raise its `version` in the SKILL.md frontmatter and add an entry to `skills/<name>/CHANGELOG.md`. Use 1.0.1 for wording fixes, 1.1.0 for a new step or behaviour, 2.0.0 when it changes what it hands to the next skill.
3. Raise `VERSION` (the release number) and add an entry to the top-level `CHANGELOG.md`.
4. Run the tests above and `python3 scripts/build.py`, which rebuilds `dist/*.zip` and `docs/index.html`.
5. Commit, push, then publish the release: `gh release create v<VERSION> dist/*.zip`.
6. Republish the guide with Volta's `/doc` skill: `~/.claude/skills/doc/scripts/publish.sh docs/index.html builders/ai-development-lifecycle`.

## Licence

MIT. Use, change and share these skills on any work, keeping the copyright notice. See `LICENSE`.
