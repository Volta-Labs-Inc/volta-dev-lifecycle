#!/usr/bin/env bash
# Checks a filled Solution Brief. Exit 0: all passed. Exit 1: something to fix.
# Usage: check_brief.sh <path-to-html>
set -u

file="${1:-}"
if [ -z "$file" ] || [ ! -f "$file" ]; then
  echo "Usage: check_brief.sh <path-to-html>" >&2
  exit 2
fi

abs="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"
template="$(cd "$(dirname "$0")/.." && pwd)/assets/solution-brief-template.html"

python3 -I - "$abs" "$template" <<'PY'
import html, re, sys

source = open(sys.argv[1], encoding="utf-8").read()
no_comments = re.sub(r"<!--.*?-->", " ", source, flags=re.S)
page = re.sub(r"<(style|script)\b.*?</\1>", " ", no_comments, flags=re.S | re.I)
failed = False

def report(ok, passed, problem):
    global failed
    print(passed if ok else problem)
    failed = failed or not ok

def style(markup):
    found = re.search(r"<style\b.*?</style>", markup, flags=re.S | re.I)
    return " ".join(found.group(0).split()) if found else ""

def text_of(fragment):
    return " ".join(html.unescape(re.sub(r"<[^>]+>", " ", fragment)).split())

def section(heading):
    found = re.search(r"<h2>\s*" + re.escape(heading) + r"\b.*?</h2>(.*?)(?=<h2>|<p class=\"part\">|</article>)", page, flags=re.S)
    return found.group(1) if found else ""

def body_rows(fragment):
    body = re.search(r"<tbody>(.*?)</tbody>", fragment, flags=re.S)
    return re.findall(r"<tr\b[^>]*>(.*?)</tr>", body.group(1), flags=re.S) if body else []

def cells(row):
    return [text_of(c) for c in re.findall(r"<t[hd]\b[^>]*>(.*?)</t[hd]>", row, flags=re.S)]

template = open(sys.argv[2], encoding="utf-8").read()
report(style(source) == style(template), "Template styling: unchanged",
       "Template styling: changed. Start again from the template and change only the placeholders")

headings = [text_of(re.sub(r'<span class="who">.*?</span>', " ", h, flags=re.S)) for h in re.findall(r"<h2>(.*?)</h2>", page, flags=re.S)]
expected = ["Waiting on", "What success means", "Constraints", "From Volta", "The approach",
            "Cheaper ways ruled out", "Evidence", "Ledger", "Pass checks", "Change log"]
report(headings == expected, "Template sections: all present and in order",
       "Template sections: expected " + ", ".join(expected) + ". Found " + ", ".join(headings or ["none"]))

labels = ["Solution brief", "Problem brief", "Builder", "Volta owner", "Status", "Verb", "Metric", "From", "To", "By",
          "How it is measured", "Data and privacy", "Systems and access", "Guardrail", "Running it afterwards",
          "Shared with the builder", "What gets built", "Why it moves the number", "Made of", "How long it lasts", "Used by",
          "Side by side", "Wider rollout", "Against the hypothesis", "Approved to date", "Estimate to complete",
          "Spent finding out", "Payback"]
pieces = [" ".join(p.split()) for p in re.findall(r">([^<>]+)<", page)]
absent = [label for label in labels if label not in pieces]
report(not absent, "Template labels: all present", "Template labels missing: " + ", ".join(absent))

left = sorted(set(re.findall(r"\{\{[A-Z0-9_]*\}\}", no_comments)))
report(not left, "Placeholders: all filled", "Unfilled placeholders: " + " ".join(left))
report("<!--" not in source, "Template comments: removed", "Template comments are still in the file")

def fact(label):
    found = re.search(r'<span class="k">' + label + r'</span>\s*<span class="v[^"]*">(.*?)</span>\s*<span class="sub">(.*?)</span>', page, flags=re.S)
    return (text_of(found.group(1)), text_of(found.group(2))) if found else ("", "")

statuses = ["Set up", "Exploring", "Approved to build", "Building", "Live"]
status, status_note = fact("Status")
report(status in statuses, f"Status: {status}", f"Status: '{status}' must be one of " + ", ".join(statuses))
number = re.search(r"(\d+)\.(\d+)", status_note)
major = int(number.group(1)) if number else None
report(number is not None, f"Version: {number.group(0) if number else ''}", f"Version: no version number under Status ('{status_note}')")

approach = section("The approach")
paragraph = re.search(r"<p>(.*?)</p>", approach, flags=re.S)
words = len(text_of(paragraph.group(1)).split()) if paragraph else 0
report(words <= 150, f"Approach paragraph: {words} words", f"Approach paragraph: {words} words (150 or fewer)")

risk_rows = [cells(r) for r in body_rows(section("Evidence"))]
risk_names = [r[0] for r in risk_rows if r]
report(risk_names == ["Value", "Feasibility", "Usability", "Viability"], "Evidence: all four risks present and in order",
       "Evidence: expected Value, Feasibility, Usability, Viability. Found " + ", ".join(risk_names or ["none"]))

ledger_rows = [r for r in body_rows(section("Ledger"))]
entries = [cells(r) for r in ledger_rows if 'colspan' not in r]
unapproved = [e[0] or "?" for e in entries if len(e) < 6 or not (
    re.search(r"\b(proposed|estimate|declined|recorded)\b", e[4], flags=re.I) or (re.search(r"\d", e[4]) and re.search(r"\bv\d+\.\d+", e[4])))]
if not entries and status == "Set up":
    print("Ledger: empty, which is right at Set up")
else:
  report(entries and not unapproved, f"Ledger: {len(entries)} rows, each approved with a version, proposed or an estimate",
       "Ledger rows whose Approved cell needs who, when and the version (such as 'Matt, 3 Nov, v0.1'), or 'Proposed' or 'Estimate': " + ", ".join(unapproved or ["no rows"]))
nameless = [e[0] or "?" for e in entries if len(e) >= 2 and not e[1].strip()]
report(not nameless, "Ledger: every row says what it's for", "Ledger rows with no risk or piece named: " + ", ".join(nameless))
if status in ("Set up", "Exploring"):
    report(not re.search(r'<a\b[^>]*(issues/|>[^<]*scope)', section("Ledger"), flags=re.I),
           f"{status}: no build plan linked before the gate",
           f"{status}: a ledger row links a /scope issue before the build gate is approved")
problem_note = fact("Problem brief")[1]
pb_number = re.search(r"(\d+)\.\d+", problem_note)
pb_confirmed = pb_number is not None and int(pb_number.group(1)) >= 1 and "draft" not in problem_note.lower()
builder_name = fact("Builder")[0]
if status == "Exploring" or (builder_name and "TBD" not in builder_name):
    report(pb_confirmed, "Builder brought in on a problem brief at 1.0 or later",
           f"A builder is named or work is under way, but the problem brief shown ('{problem_note}') is not at 1.0. No builder is brought in before it is")
gate_row = any('class="gate"' in r or "approved to build" in text_of(r).lower() for r in re.findall(r"<tr\b[^>]*>.*?</tr>", section("Ledger"), flags=re.S) if 'colspan' in r)

text = text_of(page)
gaps = len(re.findall(r'class="[^"]*\btbc\b', page)) + len(re.findall(r"\bTBD\b", text_of(re.sub(r'<span class="tbc">.*?</span>', " ", page, flags=re.S))))

if status in ("Approved to build", "Building", "Live"):
    report(major is not None and major >= 1, f"{status}: version is 1.0 or later", f"{status}: the version must be 1.0 or later")
    if status == "Building":
        print(f"{status}: {gaps} gap(s), each should also be under Waiting on")
    else:
        report(gaps == 0, f"{status}: no gaps", f"{status}: {gaps} gap(s) left. This gate needs none")
    report(gate_row, f"{status}: the Approved to build line is in the ledger", f"{status}: add the Approved to build line to the ledger")
    problem = fact("Problem brief")[1]
    pb = re.search(r"(\d+)\.\d+", problem)
    report(pb is not None and int(pb.group(1)) >= 1 and "draft" not in problem.lower(),
           f"{status}: built against a problem brief at 1.0 or later",
           f"{status}: the problem brief shown ('{problem}') is not at 1.0")
    allowed = ("low",) if status == "Live" else ("low", "medium")
    weak = [r[0] for r in risk_rows if len(r) > 3 and r[2].lower() not in allowed and "accepted" not in (r[2] + " " + r[3]).lower()]
    report(not weak, f"{status}: every risk at {'Low' if status == 'Live' else 'Medium or better'}, or accepted with a reason",
           f"{status}: these risks need {'Low' if status == 'Live' else 'Medium or better'}, or the Volta owner's acceptance with a reason: " + ", ".join(weak))
    checks = [cells(r) for r in body_rows(section("Pass checks"))]
    names = [c[0] for c in checks if c]
    needed = [n for n in ["Solved", "In use", "Owned", "Affordable"] if n not in names]
    must = [n for n in names if n.lower().startswith("must not happen")]
    report(not needed and must, f"{status}: pass checks Solved, In use, Owned, Affordable and {len(must)} Must not happen",
           f"{status}: pass checks missing: " + ", ".join(needed + ([] if must else ["at least one Must not happen"])))
    empty = [c[0] for c in checks if len(c) != 5 or not all(c[1:])]
    report(not empty, f"{status}: every pass check has a condition, evidence, who confirms and a result",
           f"{status}: pass checks with an empty or missing cell (each needs Pass if, evidence, who confirms and Result): " + ", ".join(empty))
    if status == "Live":
        unpassed = [c[0] for c in checks if c and (c[0] in ("Owned", "Affordable") or c[0].lower().startswith("must not happen"))
                    and not (len(c) == 5 and c[4].lower().startswith("passed") and re.search(r"\d", c[4]))]
        report(not unpassed, "Live: Owned, Affordable and every Must not happen passed, with who and when",
               "Live: these checks need a Result of 'Passed, <who>, <date>' before the old way is switched off: " + ", ".join(unpassed))
    report(paragraph is not None and words > 0, f"{status}: the approach is written", f"{status}: the approach is empty")
else:
    report(major is None or major == 0, f"{status}: version below 1.0 ({gaps} gap(s))",
           f"{status}: the version must stay below 1.0 until the build gate is approved")
    rated = [r for r in risk_rows if len(r) > 2 and r[2].lower() in ("low", "medium", "high")]
    print(f"{status}: {len(rated)} of 4 risks rated")

sys.exit(1 if failed else 0)
PY
