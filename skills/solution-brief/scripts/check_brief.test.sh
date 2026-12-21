#!/usr/bin/env bash
#
# Tests for check_brief.sh. Runs the check on the fictional Example Co fixtures
# in fixtures/, and on copies of them with one thing broken, and asserts the
# exit status and the message the check gives.
#
# Run:  bash check_brief.test.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$SCRIPT_DIR/check_brief.sh"
FIXTURES="$SCRIPT_DIR/fixtures"

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/check-brief-test.XXXXXX")"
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

# passes <what> <file>: the check accepts the page.
passes() {
	local out status
	out="$(bash "$CHECK" "$2" 2>&1)"
	status=$?
	if [ "$status" -eq 0 ]; then ok "$1"; else no "$1 (exit $status)" "$out"; fi
}

# fails <what> <file> <message>: the check refuses the page and says why.
fails() {
	local out status
	out="$(bash "$CHECK" "$2" 2>&1)"
	status=$?
	if [ "$status" -ne 1 ]; then
		no "$1: expected exit 1, got $status" "$out"
	elif ! grep -qiF -- "$3" <<<"$out"; then
		no "$1: no line saying '$3'" "$out"
	else
		ok "$1"
	fi
}

# variant <name> <fixture> <old> <new> [<old> <new> ...]: a copy of a fixture
# with each <old> replaced by <new>. Fails the test run if an <old> is missing,
# so a fixture change can't quietly turn a failing case into a passing one.
variant() {
	local name="$1" fixture="$2"
	shift 2
	python3 -I - "$FIXTURES/$fixture" "$TMP_ROOT/$name.html" "$@" <<'PY' || exit 2
import sys
source, target, *pairs = sys.argv[1:]
text = open(source, encoding="utf-8").read()
for old, new in zip(pairs[0::2], pairs[1::2]):
    if old not in text:
        sys.exit(f"variant: '{old}' is not in {source}")
    text = text.replace(old, new, 1)
open(target, "w", encoding="utf-8").write(text)
PY
	printf '%s' "$TMP_ROOT/$name.html"
}

echo "Valid briefs"
passes "Set up 0.1 passes" "$FIXTURES/setup-0.1.html"
passes "Exploring 0.3 passes" "$FIXTURES/exploring-0.3.html"
passes "Approved to build 1.0 passes" "$FIXTURES/approved-1.0.html"
passes "Live 1.2 passes" "$FIXTURES/live-1.2.html"

echo "Layout (SR-01)"
fails "the old ten-section layout is refused" "$FIXTURES/old-layout.html" "old layout: ask Volta to update"
f="$(variant older-layout old-layout.html '<h2>Evidence</h2>' '<h2>Risks</h2>')"
fails "an older layout that shares one heading with the new one is refused" "$f" "old layout: ask Volta to update"
f="$(variant missing-section exploring-0.3.html '<h2>Risks</h2>' '<p>Risks</p>')"
fails "a missing section" "$f" "Sections: expected Problem and target, What we'll build and how people use it, Risks, Budget and time box"
f="$(variant out-of-order exploring-0.3.html '<h2>Problem and target</h2>' '<h2>SWAP</h2>' '<h2>Budget and time box</h2>' '<h2>Problem and target</h2>' '<h2>SWAP</h2>' '<h2>Budget and time box</h2>')"
fails "sections out of order" "$f" "Sections: expected"
f="$(variant ledger exploring-0.3.html '      </div>
    </article>' '        <h2>Ledger</h2>
        <p>Row 1: read sample orders.</p>
      </div>
    </article>')"
fails "a leftover Ledger section" "$f" "no longer on the page: Ledger"
f="$(variant figures exploring-0.3.html '<div><b>Build quote</b>' '<div><b>Payback</b><span>9 months</span></div>
          <div><b>Build quote</b>')"
fails "the old figures under the ledger" "$f" "no longer on the page: Payback"
f="$(variant status-field exploring-0.3.html '<span class="k">Discovery hours</span>' '<span class="k">Hours</span>')"
fails "a status line without discovery hours" "$f" "Status line: missing Discovery hours"
f="$(variant risk-count exploring-0.3.html '2 open · 1 partly covered' '1 open · 1 partly covered')"
fails "a status line whose risk count is wrong" "$f" "Status line: says 1 open and 1 partly covered, but the Risks section has 2 open and 1 partly covered"
f="$(variant placeholder exploring-0.3.html 'Alex Kim' '{{BUILDER_NAME}}')"
fails "an unfilled placeholder" "$f" "Unfilled placeholders: {{BUILDER_NAME}}"

echo "Versions (SR-06)"
f="$(variant v-prefix exploring-0.3.html '0.3 · 16 Mar 2027' 'v0.3 · 16 Mar 2027')"
fails "version 'v0.3'" "$f" "must be a plain number"
f="$(variant three-part exploring-0.3.html '0.3 · 16 Mar 2027' '0.3.1 · 16 Mar 2027')"
fails "version '0.3.1'" "$f" "must be a plain number"
f="$(variant draft-label exploring-0.3.html '0.3 · 16 Mar 2027' 'Draft 0.3 · 16 Mar 2027')"
fails "version 'Draft 0.3'" "$f" "must be a plain number"
f="$(variant builder-claims-approval exploring-0.3.html '<span class="v">Exploring</span>' '<span class="v">Approved to build</span>')"
fails "a 0.N page claiming Approved to build (SR-05)" "$f" "Approved to build: the version must be 1.0 or later"
f="$(variant builder-claims-live exploring-0.3.html '<span class="v">Exploring</span>' '<span class="v">Live</span>')"
fails "a 0.N page claiming Live" "$f" "Live: the version must be above 1.0"
f="$(variant live-at-1.0 live-1.2.html '1.2 · 5 Jul 2027' '1.0 · 5 Jul 2027')"
fails "Live at 1.0" "$f" "Live: the version must be above 1.0"
f="$(variant exploring-at-1 exploring-0.3.html '0.3 · 16 Mar 2027' '1.1 · 16 Mar 2027')"
fails "Exploring at 1.1" "$f" "must stay below 1.0"

echo "Risks (SR-02)"
f="$(variant unknown-status exploring-0.3.html '<td>Open</td><td>—</td><td>—</td>' '<td>High</td><td>—</td><td>—</td>')"
fails "an unknown status (an old rating)" "$f" "unknown status 'High'"
f="$(variant guardrail-reworded exploring-0.3.html '<td>Guardrail: no order is changed in the stock system without a person approving it.</td>' '<td>Guardrail: the import runs fast.</td>')"
fails "a Guardrail risk that doesn't carry the guardrail it covers" "$f" "no 'Guardrail:' risk carries"
f="$TMP_ROOT/risks-none.html"
python3 -I - "$FIXTURES/exploring-0.3.html" "$f" <<'INNER'
import re,sys
s=open(sys.argv[1]).read()
head,rest=s.split('<h2>Risks</h2>',1)
rest=re.sub(r'<tbody>.*?</tbody>','<tbody></tbody>',rest,count=1,flags=re.S)
open(sys.argv[2],'w').write(head+'<h2>Risks</h2>'+rest)
INNER
fails "a Risks table with no rows" "$f" "Check rows: none listed"
f="$(variant risk-short-row exploring-0.3.html '<td>Open</td><td>—</td><td>—</td></tr>' '<td>Open</td><td>—</td></tr>')"
fails "a risk row with a missing cell" "$f" "Check rows: 2"
f="$(variant unknown-kind exploring-0.3.html '<td>Viability</td><td>Open</td>' '<td>Cost</td><td>Open</td>')"
fails "an unknown kind" "$f" "unknown kind 'Cost'"
f="$(variant covered-no-source exploring-0.3.html 'The import script runs on the shop computer they already have (Problem Brief 1.0).' '—')"
fails "Covered without a source" "$f" "Covered without a source"
f="$(variant tested-no-post approved-1.0.html 'Experiment result: 38 of 38 sample orders read correctly (post 18 Mar).' '')"
fails "Tested without its posted result" "$f" "Tested without the posted result"
f="$(variant accepted-no-reason approved-1.0.html 'Accepted by Matt, 24 Mar: the only cost is the shop computer they already pay for, and the first bill is read before Live.' '—')"
fails "Accepted without a reason" "$f" "Accepted without a reason"
f="$(variant no-owner exploring-0.3.html 'Owner: someone at Example Co runs it after handover.' 'Someone at Example Co runs it after handover.')"
fails "missing the risk on who runs it" "$f" "missing the 'Owner:' risk"
f="$(variant no-cost exploring-0.3.html 'Running cost: it stays under' 'It stays under')"
fails "missing the running-cost risk" "$f" "missing the 'Running cost:' risk"
f="$(variant no-guardrail exploring-0.3.html 'Guardrail: no order is changed' 'No order is changed')"
fails "missing the risk for a Must never happen guardrail" "$f" "one 'Guardrail:' risk for each Must never happen"
f="$(variant two-guardrails exploring-0.3.html '<div><b>Must never happen</b>' '<div><b>Must never happen</b><span>No customer sees another customer'"'"'s order.</span></div>
          <div><b>Must never happen</b>')"
fails "two guardrails on the page and only one guardrail risk" "$f" "one 'Guardrail:' risk for each Must never happen"
f="$(variant live-step-missing exploring-0.3.html '<td>Send one unapproved batch on the real system and see it refused.</td>' '<td>—</td>')"
fails "a guardrail risk that doesn't say how it is shown before Live" "$f" "needs Before Live"
f="$(variant rank-order exploring-0.3.html '<th scope="row">2</th>' '<th scope="row">5</th>')"
fails "risks not numbered 1, 2, 3 in order" "$f" "numbered 1 to"

echo "Budget and time box (SR-07)"
for field in "Discovery hours" "Sprints" "Build quote" "Success measure" "Volta's approval"; do
	f="$(variant "no-${field//[^A-Za-z]/}" exploring-0.3.html "<div><b>$field</b>" "<div><b>Other</b>")"
	fails "Budget and time box without $field" "$f" "Budget and time box: missing $field"
done
f="$(variant hours-mismatch exploring-0.3.html '<div><b>Discovery hours</b><span>30 hours' '<div><b>Discovery hours</b><span>36 hours')"
fails "discovery hours that differ from the status line" "$f" "Discovery hours: the status line says 30 hours"
f="$(variant hours-used-status exploring-0.3.html '<span class="v">30 hours</span>' '<span class="v">12 of 30 hours</span>')"
fails "hours used in the status line" "$f" "Discovery hours should read '<total> hours'"
f="$(variant hours-used-both exploring-0.3.html '<span class="v">30 hours</span>' '<span class="v">12 of 30 hours</span>' '<div><b>Discovery hours</b><span>30 hours' '<div><b>Discovery hours</b><span>12 of 30 hours')"
fails "hours used in both places" "$f" "Discovery hours should read '<total> hours'"
f="$(variant hours-used-row exploring-0.3.html '<div><b>Discovery hours</b><span>30 hours, set by Volta in Sync.' '<div><b>Discovery hours</b><span>30 hours, 12 used, set by Volta in Sync.')"
fails "hours used beside the total in Budget and time box" "$f" "only the total goes on the page, and hours used are logged in Sync. Found: '12 used'"
f="$(variant hours-from-posts exploring-0.3.html 'Total set by Volta' 'As reported in posts')"
fails "a status line that takes hours from posts" "$f" "Found: 'As reported in posts'"
f="$(variant hours-in-updates exploring-0.3.html 'The builder logs hours used in Sync' 'The builder reports hours in each weekly update')"
fails "a brief that asks for hours in weekly updates" "$f" "Found: 'reports hours in each weekly update'"
f="$(variant build-budget exploring-0.3.html '30-day sprints, aiming' 'Volta has a build budget of $9,000. 30-day sprints, aiming')"
fails "Volta's build budget on the page (D-03)" "$f" "Only the discovery budget goes on the page"
f="$(variant scope-early exploring-0.3.html '<tr><td colspan="4">No sprints yet: set at the build gate.</td></tr>' '<tr><th scope="row">1</th><td>Import</td><td>$4,800</td><td><a href="https://github.com/example-co/orders/issues/4">example-co/orders#4</a></td></tr>')"
fails "a /scope issue linked before the build gate" "$f" "no /scope issue before the build gate"

echo "Build gate, 1.0 (SR-09)"
f="$(variant gate-open approved-1.0.html '<td>Tested</td><td>Experiment result: 38 of 38' '<td>Open</td><td>Experiment result: 38 of 38' '0 open · 0 partly covered' '1 open · 0 partly covered')"
fails "1.0 with an Open risk" "$f" "needs every risk Covered, Tested or Accepted"
f="$(variant gate-no-quote approved-1.0.html '<b>Build quote</b><span>$4,800 fixed for sprint 1' '<b>Build quote</b><span><span class="tbc">[quote]</span>')"
fails "1.0 without a quote" "$f" "Build quote is not filled in"
f="$(variant gate-no-measure approved-1.0.html '<b>Success measure</b><span>The shared hours sheet; the import records each approved batch with its time, so use can be counted.' '<b>Success measure</b><span><span class="tbc">[where the reading comes from]</span>')"
fails "1.0 without a success measure" "$f" "Success measure is not filled in"
f="$(variant gate-no-approval approved-1.0.html 'Approved to build, Matt, 25 Mar 2027, 1.0' 'Not yet')"
fails "1.0 without Volta's approval" "$f" "Volta's approval is not recorded"
f="$(variant gate-draft-pb approved-1.0.html 'version 1.0, confirmed by both' 'Draft 0.4, awaiting confirmation')"
fails "1.0 with the Problem Brief below 1.0" "$f" "the Problem Brief shown"
f="$(variant gate-section2 approved-1.0.html '<div><b>Made of</b><span>The shop'"'"'s order export, a small import script, the stock system'"'"'s own import screen.</span></div>' '<div><b>Made of</b><span><span class="tbc">[tools]</span></span></div>')"
fails "1.0 with section 2 incomplete" "$f" "What we'll build and how people use it is not complete"
f="$(variant explore-draft-pb exploring-0.3.html 'version 1.0, confirmed by both' 'Draft 0.4, awaiting confirmation')"
fails "a builder at work on a Problem Brief below 1.0" "$f" "not at 1.0"

echo "Live (SR-09)"
f="$(variant live-no-confirmer live-1.2.html '<td>Shown, Dana Reid, 3 Jul 2027</td></tr>
              <tr><th scope="row">2</th>' '<td>Shown, 3 Jul 2027</td></tr>
              <tr><th scope="row">2</th>')"
fails "Live with a guardrail shown but no named confirmer" "$f" "Shown, <who>, <date>"
f="$(variant live-not-shown live-1.2.html '<td>Shown, Dana Reid, 3 Jul 2027</td></tr>
              <tr><th scope="row">4</th>' '<td>Dana runs one week of imports alone before Live.</td></tr>
              <tr><th scope="row">4</th>')"
fails "Live with the owner risk not yet shown" "$f" "Shown, <who>, <date>"

printf '\n%d passed, %d failed\n\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
