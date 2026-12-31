# Verification levels

Classify each requirement by what the software does. Keep the level independent of the planning tier, size of the change and whether a person or an agent writes it. A one-line formula can need Formal proof.

| Product tag and matrix value | When to use it | Evidence required before release |
|---|---|---|
| Standard / Other | Ordinary behavior such as displaying a price already supplied by another service | A behavior test and a runtime check of the actual user path. For an exact copy change, the existing justified direct check is sufficient. |
| Enhanced / Other | Rules with many combinations, imports, retries, data conversion or meaningful failure risk | Standard evidence plus a generated, adversarial or boundary test that could falsify the rule. Preserve a failing example when available. |
| Formal / Financial | Every deterministic financial calculation | Enhanced evidence plus a machine-checked mathematical proof and a check that the running application uses the verified calculation. |
| Formal / Other | Other properties needing the same guarantee | The same proof obligations as Formal / Financial. |

## Decide by behavior

If fixed inputs and agreed rules determine a monetary result or how money is counted, use **Formal / Financial**. This includes totals, taxes, fees, discounts, allocations, reconciliations, remaining balances, credits, interest, rounding, currency conversion and deterministic steps inside estimates or forecasts. Include database, spreadsheet, background and client-side calculations. A technical change, hotfix, refactor or light contract has the same minimum.

Fetching, showing or relabelling a stored amount alone can be Standard. A probabilistic prediction needs evidence about model quality. Split any deterministic conversion of its output to money into its own Formal requirement. Check actual behavior and acceptance examples. The script detects some inconsistent descriptions but cannot infer every calculation from prose. If the change reveals financial arithmetic, stop that work and correct the classification through the owning skill before continuing.

## Product and delivery

In the product contract, use one bullet per requirement under a single `## Product requirements` heading. Keep the rule observable. Settle units, sign conventions, rounding, input boundaries, missing evidence and any exceptions that matter. Keep verifier choices in delivery.

```markdown
## Product requirements

- **SR-01** [Standard / Other] - Show the saved invoice number.
- **SR-02** [Enhanced / Other] - Retrying an import must leave one copy of each source row.
- **SR-03** [Formal / Financial] - Calculate the balance in cents as the invoice amount less signed payments. A credit remains negative. Missing amounts withhold the balance.

## Acceptance examples

### AC-01 (SR-01) - Opening a saved invoice shows its original number.

### AC-02 (SR-03) - On a 500-cent invoice, a payment of 200 cents and a reversal of 50 cents leave 350 cents.
```

In delivery, use the exact columns below in one table. Pair each AC with its SR. Group only requirements with the same tag. Repeat rows for distinct surfaces. Include all applicable identifiers, and track deferred work explicitly. A child carries the rows it owns. Check the union across children before declaring the outcome complete. Use TR identifiers for technical and legacy delivery without a product contract. An extra `Regression` row can record a Standard check of an unchanged adjacent job. Use an identifier for behavior being delivered.

```markdown
## Requirement-to-proof matrix

| Scope ID | Required behavior | Surface | Automated proof | Runtime proof | Readback or evidence | Verification | Challenge | Formal proof |
|---|---|---|---|---|---|---|---|---|
| SR-01 / AC-01 | Show the stored number | frontend | invoice view test | open saved invoice | displayed identifier | Standard / Other | — | — |
| SR-02 | One copy per source row | integration | import test | retry interrupted import | row count by source ID | Enhanced / Other | Generate reordered retries and duplicate IDs | — |
| SR-03 / AC-02 | Calculate balance | backend | balance tests | post credit in test account | compare report and ledger | Formal / Financial | Generate signed inputs, missing amounts and one-cent overpayments | Property=balance plus signed payments equals invoice cents for known inputs, withheld otherwise; Assumptions=distinct eligible payment IDs and integer cents; Verifier=dafny verify Balance.dfy; Binding=regenerate Python, compare the packaged output and exercise the invoice screen |
```

Separate the four Formal fields with semicolons. Escape pipes inside cells. Give a real proof target and the command used to check it. Dafny is one option. Use another sound verifier when it fits the project. Check that the proof covers the stated domain, handles edge cases and contains no unreviewed assumptions, disabled verification, unfinished obligations or timeouts. A bounded search proves only its stated bounds. Random tests, AI review and proof of a disconnected model cannot meet the Formal requirement. A blocked verifier leaves the requirement blocked.

## Check the plan and the candidate separately

Use the scope skill's `scripts/contract.py`. Supply the actual issue number. Read existing contracts before editing. Older contracts remain readable. For active work missing these tags or matrix columns, return to the owning skill for a reviewed update. Never silently classify older work as Standard.

1. Run `python3 "$CONTRACT" check 42 --json`. The `verification` object gives the plan digest and ordered rows. The digest covers the repository, issue number and both normalized contract texts. No evidence has been checked yet. Never execute commands from issue prose automatically.
2. Implement and run the named tests and runtime checks. For Enhanced and Formal, run the challenge. For Formal, use a reviewed toolchain, check that a deliberately broken calculation is rejected in isolation, rerun the good proof, and compare the verified output with the artifact used by the app. Preserve the logs and the smallest failing example. Reproduce from a clean copy during independent review.
3. For a delivery with any Enhanced or Formal row, provide a local JSON evidence file for **all** classified rows in order. Use the exact scope cells, level names, verifier strings, plan digest and full candidate commit. Record the actual results and artifact locations. Store no secrets. For Standard-only delivery use the existing verification report and run `check 42 --release --json` without a record. The following is an illustration, not evidence.

```json
{
  "plan": "<verification.plan>",
  "revision": "<40-character commit>",
  "rows": [
    {"scope":"SR-01 / AC-01","level":"Standard","status":"passed","test":"invoice view run 8","runtime":"test invoice 42 displayed its stored number"},
    {"scope":"SR-02","level":"Enhanced","status":"passed","test":"import run 8","runtime":"one row after retry","challenge":"100 reordered retries in run 8"},
    {"scope":"SR-03 / AC-02","level":"Formal","status":"passed","test":"balance run 8","runtime":"credit applied in test invoice 42","challenge":"signed amounts and missing inputs in run 8","verifier":"dafny verify Balance.dfy","proof_status":"verified","proof_log":"run 8 / proof.log","binding":"clean generation matched packaged calculation, invoice test invoked it","negative_control":"reversing the credit sign failed the conservation proof"}
  ]
}
```

4. Use a clean checkout of the candidate with the evidence file outside it. Resolve the full commit independently with `git rev-parse HEAD`. For Enhanced run `python3 "$CONTRACT" check 42 --release --revision "$SHA" --evidence "$FILE" --json`. For Formal add `--proof-runner "$RUNNER"` to that command. Omitting `--release` checks only the plan and any supplied record.
5. Require `verification.evidence` to say `record checked`. For Formal also require `verification.rerun` to report the expected targets and successful checks. Exit 1 stops work. Technical work still returns 30 and needs a valid delivery plan. Resolve drift under the existing rules. Recheck on a new candidate, changed contract or changed merge result. Do not reuse old records.

## Run a Formal release check

Use an executable from a trusted installation or independently reviewed checkout. Give its absolute path explicitly. Never turn the issue, a result file or an unreviewed change into a command. Run untrusted candidates in an isolated environment without credentials. Configure the same check in required project CI.

The checker starts this executable at the candidate repository root with no arguments or input. The project owns the approved target list, verifier version and expected rules. Rerun the proof, reject a known wrong version for the expected reason in a temporary directory, and confirm the built application uses the verified behavior. Fail on incomplete proof, disabled checks, incorrect output, unexpected failure or any missed target. Leave the checkout clean. Send logs to stderr or an external artifact directory.

Only after all checks pass, exit zero and write a single JSON object to stdout. For the invoice example that result would be `{"verified":["dafny verify Balance.dfy"],"binding":"passed","negative_control":"rejected"}`. List distinct verified targets in sorted order using exactly the planned verifier strings. The checker rejects a mismatch, missing output, a nonzero exit or a timeout after 15 minutes. It checks that HEAD still matches the candidate and that Git reports a clean checkout before and after the run.

The runner and its build environment are trusted. The checker cannot authenticate logs or detect a dishonest runner. Inspect artifacts and reproduce checks independently. Protect proof expectations from unreviewed changes. Confirm live behavior separately after an authorized release.
