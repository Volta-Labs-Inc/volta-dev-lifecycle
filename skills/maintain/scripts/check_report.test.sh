#!/usr/bin/env bash
#
# Tests for check_report.py. Runs the check on the fictional Example Bakery
# fixtures in fixtures/, and on copies of them with one thing broken, and asserts
# the exit status and the message the check gives.
#
# Run:  bash check_report.test.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$SCRIPT_DIR/check_report.py"
FIXTURES="$SCRIPT_DIR/fixtures"

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/check-report-test.XXXXXX")"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS=0
FAIL=0

ok() {
	PASS=$((PASS + 1))
	printf '  ok    %s\n' "$1"
}

no() {
	FAIL=$((FAIL + 1))
	printf '  FAIL  %s\n' "$1"
	[ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'
	return 0
}

# passes <what> <open|close> <file>: the check accepts it.
passes() {
	local out status
	out="$(python3 "$CHECK" "$2" "$3" 2>&1)"
	status=$?
	if [ "$status" -eq 0 ]; then ok "$1"; else no "$1 (exit $status)" "$out"; fi
}

# fails <what> <open|close> <file> <message>: the check refuses it and says why.
fails() {
	local out status
	out="$(python3 "$CHECK" "$2" "$3" 2>&1)"
	status=$?
	if [ "$status" -ne 1 ]; then
		no "$1: expected exit 1, got $status" "$out"
	elif ! grep -qiF -- "$4" <<<"$out"; then
		no "$1: no line saying '$4'" "$out"
	else
		ok "$1"
	fi
}

# usage <what> <args...>: the check ends with exit 2 and changes nothing.
usage() {
	local what="$1" out status
	shift
	out="$(python3 "$CHECK" "$@" 2>&1)"
	status=$?
	if [ "$status" -eq 2 ]; then ok "$what"; else no "$what: expected exit 2, got $status" "$out"; fi
}

# variant <name> <fixture> <old> <new> [<old> <new> ...]: a copy of a fixture
# with each <old> replaced by <new>. Fails the test run if an <old> is missing,
# so a fixture change can't quietly turn a failing case into a passing one.
variant() {
	local name="$1" fixture="$2"
	shift 2
	python3 -I - "$FIXTURES/$fixture" "$TMP_ROOT/$name" "$@" <<'PY' || exit 2
import sys
source, target, *pairs = sys.argv[1:]
text = open(source, encoding="utf-8").read()
for old, new in zip(pairs[0::2], pairs[1::2]):
    if old not in text:
        sys.exit(f"variant: '{old}' is not in {source}")
    text = text.replace(old, new, 1)
open(target, "w", encoding="utf-8").write(text)
PY
	printf '%s' "$TMP_ROOT/$name"
}

echo "Valid reports"
passes "a bug to fix now" open "$FIXTURES/report-bug.md"
passes "an incident with no approved requirement and a scheduled check" open "$FIXTURES/report-incident.md"
passes "a scan finding that is dismissed with its reason" open "$FIXTURES/report-scan-dismissed.md"
f="$(variant scheduled.md report-bug.md 'fix now, by Sam' 'schedule, by Sam')"
passes "a bug that is scheduled" open "$f"
f="$(variant plain-fields.md report-bug.md '- **Trigger:** bug' '**Trigger:** bug')"
passes "header fields written without list dashes" open "$f"

f="$(variant undecided.md report-bug.md 'fix now, by Sam Okafor (owner, Example Bakery)' 'fix now, recommended: not yet decided')"
passes "a recommendation nobody has decided on yet" open "$f"
f="$(variant not-known.md report-bug.md '**Still happening:** yes' '**Still happening:** not known: the live site could not be reached')"
passes "Still happening that is honestly not known" open "$f"
f="$(variant code-block.md report-bug.md '- Reported by the customer' '```bash
# press Mark ready twice, then count the emails
if [[ "$sent" -gt 1 ]]; then echo "sent twice"; fi
```

The check is `[[ "$sent" -gt 1 ]]`.

- Reported by the customer')"
passes "a code example with a comment line and double square brackets" open "$f"

echo "The template"
TEMPLATE="$SCRIPT_DIR/../assets/maintenance-report-template.md"
fails "the unfilled template is refused" open "$TEMPLATE" "Unfilled placeholder: [[one word: incident, bug or scan]]"
for heading in "What happened" "What should have happened" "Approved requirement" "Why nothing caught it" \
	"The test that would have caught it" "Why it is dismissed" "Open questions"; do
	if grep -qxF "## $heading" "$TEMPLATE"; then ok "the template has the section: $heading"; else no "the template has the section: $heading"; fi
done

echo "The header"
f="$(variant no-heading.md report-bug.md '# Maintenance report' '# Bug')"
fails "no Maintenance report heading" open "$f" "No '# Maintenance report' heading"
f="$(variant trigger.md report-bug.md '**Trigger:** bug' '**Trigger:** outage')"
fails "a trigger that is not one of the three" open "$f" "Trigger: must be incident, bug or scan"
f="$(variant no-trigger.md report-bug.md '- **Trigger:** bug
' '')"
fails "no trigger line" open "$f" "Trigger: must be incident, bug or scan"
f="$(variant found.md report-bug.md '6 Mar 2027, by a customer who phoned the shop, on the live order site' '')"
fails "an empty Found line" open "$f" "Found: say the date"
f="$(variant still.md report-bug.md '**Still happening:** yes' '**Still happening:** maybe')"
fails "Still happening that is neither yes nor no" open "$f" "Still happening: must start with yes, no or not known"
f="$(variant decision.md report-bug.md 'fix now, by Sam' 'later, by Sam')"
fails "a decision that is not one of the three" open "$f" "Decision: must be fix now, schedule or dismiss"

f="$(variant no-who.md report-bug.md 'fix now, by Sam Okafor (owner, Example Bakery)' 'fix now')"
fails "a decision that names nobody" open "$f" "Decision: say who decided"

echo "The sections"
f="$(variant no-evidence.md report-bug.md '- Reported by the customer by phone, 6 Mar 2027, and passed on by Sam Okafor.
- Seen in this session: pressing "Mark ready" twice on a test order in the local copy sends two emails.' 'Two emails went out.')"
fails "what happened with no labelled evidence" open "$f" "What happened: label each piece of evidence"
f="$(variant missing.md report-bug.md '## What should have happened' '## Expected')"
fails "a missing section" open "$f" "Missing section: What should have happened"
f="$(variant empty.md report-bug.md 'One email for the order, however many times staff press the button.' '')"
fails "an empty section" open "$f" "Empty section: What should have happened"
f="$(variant placeholder.md report-bug.md 'One email for the order' '[[the behaviour that was expected]]')"
fails "an unfilled placeholder" open "$f" "Unfilled placeholder: [[the behaviour that was expected]]"
f="$(variant no-questions.md report-bug.md '## Open questions

None.' '## Open questions
')"
fails "Open questions left empty" open "$f" "Empty section: Open questions"

echo "The approved requirement"
f="$(variant no-id.md report-bug.md '#12 SR-02: "When staff mark an order ready and the customer ticked the box, the product must send one email naming the order number."' 'The contract on #12.')"
fails "an issue with no identifier" open "$f" "Approved requirement: name the issue and the identifier"
f="$(variant no-issue.md report-bug.md '#12 SR-02:' 'SR-02:')"
fails "an identifier with no issue" open "$f" "Approved requirement: name the issue and the identifier"
f="$(variant bare-none.md report-incident.md 'None: the contract on #12 says an email is sent, and says nothing about what happens when sending fails or who is told.' 'None.')"
fails "None with no reason" open "$f" "Approved requirement: name the issue and the identifier"

echo "The test that would have caught it"
f="$(variant no-test.md report-bug.md '## The test that would have caught it' '## Next time')"
fails "a fix with no test section" open "$f" "Missing section: The test that would have caught it"
f="$(variant no-then.md report-bug.md '- **Then** exactly one ready email is sent for that order
' '')"
fails "a test with no Then" open "$f" "fill in Given, When, Then and Runs (missing: Then)"
f="$(variant then-none.md report-bug.md '**Then** exactly one ready email is sent for that order' '**Then** TBD')"
fails "a Then that says TBD" open "$f" "fill in Given, When, Then and Runs (missing: Then)"
f="$(variant no-runs.md report-bug.md '- **Runs:** integration test, in the test run every pull request already runs (`npm test`)
' '')"
fails "a test with no Runs line" open "$f" "fill in Given, When, Then and Runs (missing: Runs)"
f="$(variant by-hand.md report-bug.md 'integration test, in the test run every pull request already runs (`npm test`)' 'manual check before each release')"
fails "a check someone does by hand" open "$f" "Runs: a check someone does by hand is not a permanent test"
f="$(variant by-hand-later.md report-bug.md 'integration test, in the test run every pull request already runs (`npm test`)' 'nowhere; someone checks by hand each morning')"
fails "a hand check named later in the line" open "$f" "Runs: a check someone does by hand is not a permanent test"
f="$(variant scheduled-no-test.md report-bug.md 'fix now, by Sam' 'schedule, by Sam' '## The test that would have caught it' '## Next time')"
fails "a scheduled fix with no test section" open "$f" "Missing section: The test that would have caught it"

echo "A dismissal"
f="$(variant no-reason.md report-scan-dismissed.md '## Why it is dismissed' '## Notes')"
fails "a dismissal with no reason section" open "$f" "Missing section: Why it is dismissed"
f="$(variant empty-reason.md report-scan-dismissed.md 'The library runs only while the site is being built, on the build machine, and never on the live site. The weakness needs an attacker to supply an image, and the build resizes only the shop'"'"'s own photos. Look again if the site ever accepts photos from customers.' 'n/a')"
fails "a dismissal whose reason is n/a" open "$f" "Why it is dismissed: a dismissal needs its reason"

f="$(variant both.md report-bug.md '## Open questions' '## Why it is dismissed

It is rare.

## Open questions')"
fails "a fix that also carries a dismissal" open "$f" "Keep either 'The test that would have caught it' or 'Why it is dismissed', not both"

echo "A report inside an issue body"
{
	printf '<!-- contract:product v=1 fp=5f8d38b7 at=3ef57f66 date=2027-03-07 -->\n# Product contract\n\n<!-- contract:product:body -->\n## Outcome\n\nOne email.\n<!-- /contract:product -->\n\n'
	cat "$FIXTURES/report-bug.md"
} >"$TMP_ROOT/issue-body.md"
passes "a report below a product contract" open "$TMP_ROOT/issue-body.md"
{
	cat "$FIXTURES/report-bug.md"
	printf '\n# Notes\n\n## What should have happened\n\n[[not part of the report]]\n'
} >"$TMP_ROOT/trailing.md"
passes "text after the report under another top heading is ignored" open "$TMP_ROOT/trailing.md"
out="$(python3 "$CHECK" open - <"$FIXTURES/report-bug.md" 2>&1)"
if [ $? -eq 0 ]; then ok "a report read from standard input"; else no "a report read from standard input" "$out"; fi

echo "Valid close records"
passes "a closed record" close "$FIXTURES/close.txt"
passes "a not-closed record that says what is missing" close "$FIXTURES/not-closed.txt"
f="$(variant builder-report.txt close.txt 're-run in this session: two emails sent, one expected' "per the builder's report")"
passes "a failure taken from the builder's report" close "$f"

{
	printf '```text\n'
	sed 's/^/   /' "$FIXTURES/close.txt"
	printf '```\n'
} >"$TMP_ROOT/fenced.txt"
passes "a record indented inside a code fence, as the skill shows it" close "$TMP_ROOT/fenced.txt"
out="$(python3 "$CHECK" close "$FIXTURES/close.txt" 2>&1)"
if grep -qF "complete: CLOSED" <<<"$out"; then ok "a closed record is reported as CLOSED"; else no "a closed record is reported as CLOSED" "$out"; fi
out="$(python3 "$CHECK" close "$FIXTURES/not-closed.txt" 2>&1)"
if grep -qF "complete: NOT CLOSED" <<<"$out"; then ok "a not-closed record is reported as NOT CLOSED"; else no "a not-closed record is reported as NOT CLOSED" "$out"; fi

echo "Close records that are refused"
f="$(variant template-text.txt close.txt 'PASSES on 4c1e9a7' 'PASSES on <commit>')"
fails "the template's own angle-bracket text left in" close "$f" "Unfilled placeholder: <commit>"
f="$(variant no-before-commit.txt close.txt 'FAILED on 9b02d4e, the commit before the fix, re-run' 'FAILED, re-run')"
fails "a failure with no commit named" close "$f" "Before: must start with FAILED on"
f="$(variant failed-to-run.txt close.txt 'FAILED on 9b02d4e, the commit before the fix, re-run in this session: two emails sent, one expected' 'FAILED to run on the old code (ImportError), so not shown')"
fails "a test that could not run on the old code" close "$f" "Before: must start with FAILED on"
f="$(variant no-source.txt close.txt ', re-run in this session: two emails sent, one expected' '')"
fails "a failure with no word on how it is known" close "$f" "Before: say how the failure is known"
f="$(variant same-commit.txt close.txt 'FAILED on 9b02d4e' 'FAILED on 4c1e9a7')"
fails "before and now on the same commit" close "$f" "Before and Now name the same commit"
f="$(variant twice.txt close.txt 'Now:      PASSES' 'Before:   PASSED on 9b02d4e
Now:      PASSES')"
fails "a line that appears twice" close "$f" "Before: appears more than once"
f="$(variant live-later.txt close.txt 'marked a test order ready twice on the live site on 9 Mar 2027 and one email arrived' 'to be checked next week')"
fails "a live check still to come" close "$f" "Live: say how it was shown"
f="$(variant test-by-hand.txt close.txt 'tests/orders/ready-email.test.js, "marking ready twice sends one email"; runs in npm test on every pull request' 'manual check by Sam before each release')"
fails "a test someone does by hand" close "$f" "Test: a check someone does by hand, or a test that is skipped"
f="$(variant date-as-commit.txt close.txt 'PR #58, merge commit 4c1e9a7' 'PR #58, merged 20270308')"
fails "a date in place of the merge commit" close "$f" "Fix: name the pull request and the merge commit"
f="$(variant missing-nothing.txt not-closed.txt 'the new test passes on the commit before the fix, so it does not catch the double press. It goes back to the builder.' 'nothing')"
fails "a not-closed record whose Missing says nothing" close "$f" "Missing: say what stands between this report and closed"
f="$(variant nc-no-trigger.txt not-closed.txt 'Trigger:  bug, found 6 Mar 2027
' '')"
fails "a not-closed record with no trigger" close "$f" "Trigger: must start with incident, bug or scan"
f="$(variant header.txt close.txt 'MAINTENANCE CLOSED #57' 'MAINTENANCE DONE #57')"
fails "a first line that is not the template's" close "$f" "First line: must be 'MAINTENANCE CLOSED #<issue>' or 'MAINTENANCE NOT CLOSED #<issue>'"
f="$(variant c-trigger.txt close.txt 'Trigger:  bug' 'Trigger:  outage')"
fails "a trigger that is not one of the three" close "$f" "Trigger: must start with incident, bug or scan"
f="$(variant no-pr.txt close.txt 'PR #58, merge commit 4c1e9a7' 'merged yesterday')"
fails "a fix with no pull request or commit" close "$f" "Fix: name the pull request and the merge commit"
f="$(variant no-commit.txt close.txt 'PR #58, merge commit 4c1e9a7' 'PR #58')"
fails "a fix with no merge commit" close "$f" "Fix: name the pull request and the merge commit"
f="$(variant test-none.txt close.txt 'tests/orders/ready-email.test.js, "marking ready twice sends one email"; runs in npm test on every pull request' 'none')"
fails "no test named" close "$f" "Test: name the test and the regular test run it is part of"
f="$(variant not-shown.txt close.txt 'FAILED on 9b02d4e, the commit before the fix, re-run in this session: two emails sent, one expected' 'NOT SHOWN')"
fails "a test nobody saw fail" close "$f" "Before: must start with FAILED"
f="$(variant passed-before.txt close.txt 'FAILED on 9b02d4e' 'PASSED on 9b02d4e')"
fails "a test that passed before the fix" close "$f" "Before: must start with FAILED"
f="$(variant now.txt close.txt 'PASSES on 4c1e9a7' 'FAILS on 4c1e9a7')"
fails "a test that does not pass now" close "$f" "Now: must start with PASSES"
f="$(variant live.txt close.txt 'marked a test order ready twice on the live site on 9 Mar 2027 and one email arrived' 'NOT CHECKED')"
fails "the live system not checked" close "$f" "Live: say how it was shown"
f="$(variant no-open.txt close.txt 'Open:     none
' '')"
fails "no Open line" close "$f" "Open: say what is still open, or none"
f="$(variant c-placeholder.txt close.txt 'Open:     none' 'Open:     [[what is still open, or none]]')"
fails "an unfilled placeholder" close "$f" "Unfilled placeholder: [[what is still open, or none]]"
f="$(variant no-missing.txt not-closed.txt 'Missing:  the new test passes on the commit before the fix, so it does not catch the double press. It goes back to the builder.' '')"
fails "a not-closed record with nothing missing" close "$f" "Missing: say what stands between this report and closed"

echo "Usage"
usage "no arguments"
usage "an unknown mode" review "$FIXTURES/report-bug.md"
usage "a file that is not there" open "$TMP_ROOT/nope.md"

printf '\n%d passed, %d failed\n\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
