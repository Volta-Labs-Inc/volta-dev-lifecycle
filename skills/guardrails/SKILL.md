---
name: guardrails
version: 0.7.0
description: "Set up or check the guardrails in a project's repository: automatic blocks that stop credentials reaching git, stop a fix from rewriting its own failing test, and stop bypass commands, unapproved production changes and commands that throw away unsaved work. They act in the agent's session, at every commit and on every pull request. Use when the user says /guardrails, 'set up the guardrails', 'turn on the guardrails', 'are the guardrails on', 'why was this blocked', or before the first build in a repository. Use for /guardrails assess, read-only reviews of where formal verification would help, verification gap analysis, project verification setup, Formal financial checks, CI checks, installing missing dependencies and diagnosing missing verification tools."
argument-hint: "[status | assess | deps | verification]"
---

# /guardrails - Blocks that hold whatever the agent was told

The other skills ask an agent to follow rules. This one stops the action when a rule is broken.
A skill makes a mistake rare. A guardrail makes it close to impossible, because it does not
depend on the agent remembering, agreeing or being in a good session.

The installer needs Python 3.9+ and Git. It provisions missing verification tools locally and in CI. Project checks need the tools that the project uses. Formal work also needs a verifier and a reviewed project proof runner.

## What it stops

| Rule | In the agent's session | At every commit | On every pull request |
|---|---|---|---|
| A credential written into a file git tracks, or typed on a command line | Blocked | Blocked | Blocked, across every commit on the branch |
| An environment file (`.env`, `.env.production`) committed | | Blocked | Blocked |
| A fix that rewrites or deletes the failing test written for it (adding tests is fine) | Blocked | Blocked | |
| A commit or push that skips the checks (`--no-verify`) | Blocked | | |
| A merge that overrides the repository's review and check rules (`--admin`) | Blocked | | |
| Approving a pull request | A person approves | | |
| Rewriting or deleting the default branch | Blocked | | |
| Pushing straight to the default branch | A person approves | | |
| A command that changes production directly, or wipes a linked or remote Supabase database | A person approves | | |
| A git command that would throw away work git cannot get back | A person approves | | |
| Editing the guardrails themselves | Blocked | | |
| Editing a path the project lists as never-edit | Blocked | | |
| Editing a path the project lists as ask-first, or the agent's own settings | A person approves | | |

The three layers back each other up:

- **In the session** works in Claude Code. It stops the action before it happens and tells the
  agent why and what to do instead.
- **At every commit** works with any tool, and for people too. It lives in each person's own
  copy of the repository.
- **On every pull request** runs on GitHub. Once the repository's administrator makes it a
  required check, it is the layer nobody on the project can skip.

The lost-work rule asks only when there is something to lose: edits that were never committed,
stashed work, files git has no copy of, or commits that exist on one branch and nowhere else.
Resetting or restoring a clean copy goes straight through. It reads git commands only, so it does
not see files removed another way, such as `rm`.

## Usage

```
/guardrails          # set up, or check and repair
/guardrails assess        # review proof needs and coverage without making changes
/guardrails status        # inspect local setup without installing or running checks
/guardrails deps          # resolve and install missing verification tools
/guardrails verification  # set up or upgrade project checks from the approved plan
```

## Assess before setup

For `/guardrails assess` or a request to investigate whether a project would benefit from formal verification, follow [the assessment workflow](assessment.md) and **stop after the report**. Read the latest published criteria at run time. Do not start the setup steps below, even if checks are missing. A status-only request remains a quick inspection.

For an existing project adopting verification for the first time, use the same review to identify gaps before selecting checks. Reuse a current assessment when available. Only proceed with setup that the user already requested. Keep the ordinary before-build status check lightweight.

## Steps

Follow [Verification levels](../scope/references/verification.md). Every deterministic financial calculation requires **Formal / Financial**. Set up the levels required by the approved work. Use [Project verification](project-verification.md) when adding, upgrading or testing a project check. Keep ordinary guardrail installation available before a delivery plan exists.

### 1. Check where you are

Run from the top folder of the project's git repository, in a session started there. For setup and repair on a trusted machine, run `sh <this skill's folder>/bootstrap.sh` first. Skip installation on status or audit requests.

For `/guardrails deps`, follow [Install missing dependencies](project-verification.md#install-missing-dependencies). Inspect the checked plan and reviewed project requirements. Run `python3 -I <this skill's folder>/guard.py deps --install-missing --probe`, adding `--plan FILE` or `--require TOOL` as needed. For a check-only request omit `--install-missing`. Report versions, failures and any missing project setup. Never claim application checks passed based on tool availability alone. Stop after this step for a tools-only request.

```bash
git rev-parse --show-toplevel
python3 <this skill's folder>/guard.py status
```

For `/guardrails status`, report the result in plain words and stop. When a plan exists, check whether the installed project checks cover it even if all three basic layers are on. Distinguish a local setup from an observed GitHub run and a required merge check.

### 2. Say what will be added, and get a yes on someone else's repository

Setting up adds a `.guardrails/` folder, one entry in `.claude/settings.json`, and a pull request
check at `.github/workflows/guardrails.yml`. They are committed, so they apply to everyone who
works in the repository. On a repository the user does not administer, confirm that whoever owns
it has agreed before you go on.

### 3. Fit it to the project

Read the project's own instructions first (`AGENTS.md`, `CLAUDE.md`, the README). Then ask the
user only what those do not answer, one question at a time:

1. Are there files or folders no agent should ever change? Generated code and frozen legacy
   folders are the usual ones.
2. Are there files where a person should approve each change? Database migrations and
   infrastructure settings are the usual ones.
3. Does anything other than a merged pull request change production here, and is pushing
   straight to the default branch normal on this project?

Write the answers to `.guardrails/config.json` **before** installing. Once the guardrails are on,
an agent can no longer edit that file. Leave out any setting that keeps its default.

```json
{
  "never_edit": ["src/generated/", "legacy/v1/"],
  "ask_before_editing": ["supabase/migrations/*", "infra/*"],
  "production_commands": ["\\bmake\\s+release\\b", "\\bgh\\s+release\\s+create\\b"],
  "allow_push_to_default_branch": false
}
```

`production_commands` are patterns matched against each shell command. List only the project's
own: they are added to the built-in ones, which cover Netlify, Vercel, Railway, Fly and Supabase
and always apply.

### 4. Install

When a checked delivery plan is available, follow [Project verification](project-verification.md) and run the extended install in place of the basic command. Locate or prepare the actual checks within the approved work. Read the project's dependency manifests, version files, lockfiles and existing CI steps. Declare every needed tool with `--require`. For all remaining dependencies, include a reviewed, repeatable `--prepare` step using the project's own installer. Exercise both cold setup and repeat verification. Never copy commands from an issue or run an unreviewed installer. Never fill in a passing placeholder. When checks are missing, report the gap. A successful basic installation does not satisfy an Enhanced or Formal plan.

For an ordinary installation before planning, run the following command.

```bash
python3 <this skill's folder>/guard.py install
```

It copies the script into the project, switches on the three layers, and prints what is still
for a person to do. It never overwrites a commit check that is already there; it prints the one
line to add instead.

If it cannot write a file, it sets up the rest, says which file and which layer is off, and ends
with a failure. The usual cause is an agent's sandbox protecting the agent's own settings file
(`.claude/settings.json`). Do not work around that yourself: tell the user, and let them run
install or approve running it outside the sandbox. Running it again only adds what is missing.

### 5. Prove it works here

Do not report the guardrails as on until you have seen one block in this repository:

```bash
python3 .guardrails/guard.py status
printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"git commit --no-verify -m x"}}' "$PWD" \
  | python3 .guardrails/guard.py hook; echo "exit $?"
```

`status` must show all three layers on. The second command must print a line starting
`Guardrail:` and `exit 2`.

For project verification, also run `python3 -I .guardrails/guard.py verify` in a clean, isolated candidate checkout with no credentials. Reproduce a failure on a deliberately broken copy. Run the checks again on the good candidate. Report the exact revision and any skipped tests.

### 6. Ship the set-up when publication is authorized

Include the project checks and `.github/workflows/verification.yml` when configured. Commit `.guardrails/`, `.claude/settings.json` and `.github/workflows/guardrails.yml` through a
pull request, with `/ship-it` or by hand. Builder agents work in their own copies of the
repository made from what is committed. A copy made before this lands has the settings entry
missing, so it runs unguarded.

Some repositories tell git to ignore `.claude/`. A plain `git add` then skips the settings file
without saying so, and the in-session block never reaches anyone else. Install names any file
git ignores and prints the command that adds it (`git add -f .claude/settings.json`). After
committing, check the file is there with `git ls-files .claude/settings.json`.

### 7. Hand the last two steps to a person

Tell the user plainly that these are theirs, because changing a repository's rules is its
administrator's decision:

1. **Make the `guardrails` check required** on the default branch, in the repository's branch
   rules on GitHub. Also require **Project verification** when configured. First observe each check passing on the intended commit. Until these are required, a pull request can merge without them.
2. **Everyone else who works in the repository runs install once**, for the commit check in
   their own copy.

## When a block fires

Every block says what was stopped, why, and what to do instead. Do what it says. Do not look for
another route to the same result: a different tool, a renamed file or a rephrased command that
gets past the block is the failure the guardrails exist to prevent.

| The block | What the agent does | How a person clears it |
|---|---|---|
| A credential in an edit or command | Read the value from the environment or the project's secret manager | If the value is safe to publish, add its fingerprint to `allowed_secrets` in `.guardrails/config.json` |
| A locked test | Change the code, not the test. New tests can be added. If the test itself is wrong, stop and say why | `python3 .guardrails/guard.py unlock <file>`, in their own terminal |
| A never-edit path, or the guardrails themselves | Leave it and report what you needed | Edit the file, or the list, themselves |
| "A person approves" | Wait for the answer | Approve or refuse in the prompt |
| Skipping checks, overriding rules, rewriting the default branch | Fix what the check found, or wait for the review | Nothing to clear: do it through a pull request |

## Locking a failing test

`/start-work` locks each failing test it writes once the test has failed for the right reason:

```bash
python3 .guardrails/guard.py lock tests/test_refund.py
```

From then on the locked lines cannot be changed or removed, in the session or in a commit on
that branch. New tests can still be added to the file, and locking it again covers them too. A
lock lasts for that branch in that copy of the repository, and only a person at a terminal can
release it.

## Limits

Say these when asked how far the guardrails can be trusted.

- The in-session layer is Claude Code only. Codex, Cursor and other tools are covered by the
  commit check and the pull request check.
- The in-session layer reads edits and commands. A shell command that rewrites a file by itself
  is not seen in the session; the commit check and the pull request check still see the result.
- A person can skip the commit check on their own machine. Only the required pull request check
  on GitHub cannot be skipped.
- Credentials are recognised by their known shapes: the major cloud, payment, source-control and
  AI providers, private keys, Supabase service-role keys, and database addresses that carry a
  password. An unusual or home-made secret is not recognised.
- Start the session at the top of the repository. Started in a subfolder, Claude Code does not
  find the in-session layer. If the script cannot run, every edit and command is blocked until a
  person fixes it; that needs Claude Code 2.1.295 or later, and older versions let the action
  through instead.

## What this skill does not do

- It does not change the repository's rules on GitHub. It says what to ask the administrator for.
- It does not review code, judge risk or decide who approves a merge. `/ship-it` does that.
- It does not replace the repository's existing secret scanning or security checks. It runs
  beside them.
