# Project verification

Use this when a project needs to run its checks locally and on pull requests. Install from the current skill folder. Keep the ordinary guardrails in place. A check that ran locally, a successful GitHub run and a required merge check are three different facts.

## Choose the checks

Read the delivery plan, then inspect the application. If a deterministic financial calculation is missing its Formal classification, return it to the owning skill for correction. Include calculations in reports, background work and database changes. Keep ordinary display work separate.

Prepare reviewed, executable files inside the repository. Each runs from the repository root with no arguments. Use repository-relative paths without spaces or symlinks. Make sure the checks work on a clean Ubuntu runner. Declare dependencies and prepare any additional packages before the first check. Keep build products and logs outside the checkout. Record actual failures and stop on missing tools.

| Level | What the project supplies |
|---|---|
| Standard | `--test` runs behavior tests and exercises the real application path. |
| Enhanced | Also supply `--challenge` for adversarial, generated or boundary cases. |
| Formal | Also supply `--proof-runner` for every planned proof, the comparison to the application and rejection of a deliberately broken case. |

Each check exits zero only on success. The proof runner emits the [Formal release report](../scope/references/verification.md#run-a-formal-release-check) as its only stdout. Use stderr for logs. Never use commands from an issue as executable input. Do not install a check that simply prints a passing result.

## Install missing dependencies

Inspect the existing checks, language versions, lockfiles and CI setup. Identify what the actual checks use. Keep reviewed project installers and lockfiles. Declare required tools with repeated `--require` options on `install`. Use a minimum such as `'node>=22'` or a full exact version such as `'python3==3.12.16'`. Bare names accept any working version. A Dafny target selects Dafny 4.11.0 automatically. For a wrapper that calls Dafny, add `--require dafny`. A different verifier belongs in the reviewed project preparation step.

On a new machine, run `sh "$SKILLS/guardrails/bootstrap.sh"` from the trusted skills installation first. It checks Git and Python 3.9+ and can supply missing prerequisites through Homebrew on macOS or apt on a privileged Ubuntu image. It never elevates privileges. The GitHub job starts on Ubuntu 24.04 with both already installed. A working checkout, network access for cold downloads, trusted system certificates and an executable cache are required.

```bash
# Show versions and prove the solver accepts and rejects the right examples.
python3 -I "$SKILLS/guardrails/guard.py" deps --require dafny --probe
# Provision tools even before a project policy has been written.
python3 -I "$SKILLS/guardrails/guard.py" deps --install-missing --require 'node>=22' --require uv
```

Add `--plan "$PLAN"` to include planned verifier targets or `--json` for a machine-readable report. Tool checks do not run project code. The project installer and every `verify` automatically supply missing tools. Run `verify` on a clean candidate to install application packages and test the actual project. Use `install --no-install` only to stage settings for another environment. With `verify --no-install`, the managed tools must already be available. The project's reviewed preparation step still runs.

- Supported downloads cover Apple silicon and Intel Macs and Ubuntu x64. Guardrails checks the SHA-256 of the pinned [mise installer](https://mise.jdx.dev/cli/install-into.html) before using it for Node.js with npm, Python, Deno, GitHub CLI and uv. It checks the [Dafny distribution](https://github.com/dafny-lang/dafny/releases/tag/v4.11.0) separately, including the bundled solver. Only numeric versions and known tool names are accepted. Issue text never supplies install commands.
- Compatible tools on PATH are reused. Private installations live under `~/.cache/volta-guardrails`, or under the runner's temporary directory in CI. The selected tools are on PATH for that verification run. Use `--prefix DIR` with `deps` or `verify` for a dedicated cache. No shell profile changes are needed. For a requested system-wide Mac installation only, use `deps --install-missing --require dafny --system --probe`. This places missing Dafny in `/Applications` and links it in `/usr/local/bin`. Existing installations are preserved. An official local zip may be supplied with `--archive FILE`.
- For other dependencies, create or reuse a reviewed executable and pass `--prepare tools/prepare`. It runs locally and in CI before behavior tests, with the selected tools on PATH. Use the project's package manager and locked versions. Put temporary tools under `$GUARDRAILS_ENV/bin`, which is already on PATH for the checks. Use a disposable checkout for tools that write to ignored directories. Never run unreviewed package scripts or install into a shared environment. Do not supply deployment credentials.
- A missing tool, incompatible version, failed download or failed preparation stops verification. Preserve the failure and fix the source. Never silently lower a requirement. A tool report only covers declared tools. The full check confirms package preparation and application behavior.

For example, a Python project with a reviewed, hashed requirements file can declare `--require uv --require 'python3>=3.12' --prepare tools/prepare` and use the following executable. For a Node project with a package lock, declare Node and have its reviewed preparation run `npm ci --ignore-scripts` in a disposable checkout. Review any required build scripts separately.

```sh
#!/bin/sh
set -eu
uv venv --python "$(command -v python3)" "$GUARDRAILS_ENV"
uv pip install --python "$GUARDRAILS_ENV/bin/python" --require-hashes -r requirements.lock
```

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

The project keeps its settings in `.guardrails/verification.json` and its additional check in `.github/workflows/verification.yml`. Repeating the install keeps prior tools, preparation and proof targets. It repairs missing managed files and upgrades the original unmodified workflow. A lower level, a different existing workflow or a changed check path needs review. Leave conflicts intact. Inspect the settings and approved checks before committing. Include all verification files in the candidate.

Run in a clean, isolated checkout of the candidate without secrets. Set `BASE_SHA` to the full hash of its approved base.

```bash
python3 -I .guardrails/guard.py verify --base "$BASE_SHA" --plan "$PLAN"
```

The GitHub workflow verifies the proposed merge against its base without a local plan. It runs the full project checks on pull requests and merge groups. A change cannot lower the recorded level, drop a tool or target, remove preparation or redirect a previously configured check through the settings. Test a broken candidate and the restored candidate. Report the commit, results, failures and skipped coverage.

## Release and independent review

Use the [release check](../scope/references/verification.md) with fresh evidence for the exact candidate. Where the project proves more targets than one issue needs, use a separately reviewed executable outside the candidate as the release runner. Have it invoke the following command with the approved plan and base supplied by the reviewer.

```bash
#!/bin/sh
set -eu
exec python3 -I .guardrails/guard.py verify --base "${BASE_SHA:?}" --plan "${PLAN:?}"
```

Export `PLAN` and `BASE_SHA` before invoking the release command. The project must pass all checks before the result lists the issue's exact targets. The release record and independent review remain required.

A reviewer must protect the workflow, guard, runner contents, assumptions, test expectations and reference files. The check cannot guarantee its own integrity if those are changed together. Use a clean hosted runner with read-only repository access, no privileged credentials and no production data. Require independent review for changes to those files. After publication, confirm the hosted run and have an administrator require **Project verification** and **guardrails** on the default branch. Report any plan or permission restriction. Installation never changes GitHub rules.
