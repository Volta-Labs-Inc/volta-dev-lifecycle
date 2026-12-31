# Project verification

Use this when a project needs to run its checks locally and on pull requests. Install from the current skill folder. Keep the ordinary guardrails in place. A check that ran locally, a successful GitHub run and a required merge check are three different facts.

## Choose the checks

Read the delivery plan, then inspect the application. If a deterministic financial calculation is missing its Formal classification, return it to the owning skill for correction. Include calculations in reports, background work and database changes. Keep ordinary display work separate.

Prepare reviewed, executable files inside the repository. Each runs from the repository root with no arguments. Use repository-relative paths without spaces or symlinks. Make sure the checks work on a clean Ubuntu runner. Include any required tool preparation in the reviewed checks. Keep build products and logs outside the checkout. Record actual failures and stop on missing tools.

| Level | What the project supplies |
|---|---|
| Standard | `--test` runs behavior tests and exercises the real application path. |
| Enhanced | Also supply `--challenge` for adversarial, generated or boundary cases. |
| Formal | Also supply `--proof-runner` for every planned proof, the comparison to the application and rejection of a deliberately broken case. |

Each check exits zero only on success. The proof runner emits the [Formal release report](../scope/references/verification.md#run-a-formal-release-check) as its only stdout. Use stderr for logs. Never use commands from an issue as executable input. Do not install a check that simply prints a passing result.

## Install and verify

Use the issue number and a temporary file outside the repository. Set `SKILLS` to the folder containing both skills. For example, for a Formal plan run the following from the project root.

```bash
PLAN="$(mktemp)"
python3 "$SKILLS/scope/scripts/contract.py" check 42 --json > "$PLAN"
```

Inspect the result before continuing. Require a current plan. Technical issues with exit 30 need the approved technical basis, a delivery plan and resolved drift. The plan is a local input and stays outside Git.

```bash
python3 "$SKILLS/guardrails/guard.py" install --plan "$PLAN" \
  --test tools/check-behavior --challenge tools/check-boundaries \
  --proof-runner tools/prove
python3 .guardrails/guard.py status
```

The installer uses the strongest level in the plan. Omit checks above the required level. For a reviewed project baseline before issue integration, use `--level Standard`, `--level Enhanced` or `--level Formal` instead of `--plan`. For financial work add `--financial`. For Formal, repeat `--target 'dafny verify Balance.dfy'` for each exact verifier identifier. The installer never runs those strings.

The project keeps its settings in `.guardrails/verification.json` and its additional check in `.github/workflows/verification.yml`. Repeating the install retains prior proof targets and repairs missing managed files. A lower level, a different existing workflow or a changed check path needs review. Leave conflicts intact. Inspect the settings and approved checks before committing. Include all verification files in the candidate.

Run in a clean, isolated checkout of the candidate without secrets. Set `BASE_SHA` to the full hash of its approved base.

```bash
python3 -I .guardrails/guard.py verify --base "$BASE_SHA" --plan "$PLAN"
```

The GitHub workflow verifies the proposed merge against its base without a local plan. It runs the full project checks on pull requests and merge groups. A change cannot lower the recorded level, drop a target or redirect a previously configured check through the settings. Test a broken candidate and the restored candidate. Report the commit, results, failures and skipped coverage.

## Release and independent review

Use the [release check](../scope/references/verification.md) with fresh evidence for the exact candidate. Where the project proves more targets than one issue needs, use a separately reviewed executable outside the candidate as the release runner. Have it invoke the following command with the approved plan and base supplied by the reviewer.

```bash
#!/bin/sh
set -eu
exec python3 -I .guardrails/guard.py verify --base "${BASE_SHA:?}" --plan "${PLAN:?}"
```

Export `PLAN` and `BASE_SHA` before invoking the release command. The project must pass all checks before the result lists the issue's exact targets. The release record and independent review remain required.

A reviewer must protect the workflow, guard, runner contents, assumptions, test expectations and reference files. The check cannot guarantee its own integrity if those are changed together. Use a clean hosted runner with read-only repository access, no privileged credentials and no production data. Require independent review for changes to those files. After publication, confirm the hosted run and have an administrator require **Project verification** and **guardrails** on the default branch. Report any plan or permission restriction. Installation never changes GitHub rules.
