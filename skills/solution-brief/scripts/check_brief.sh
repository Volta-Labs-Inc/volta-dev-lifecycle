#!/usr/bin/env bash
# Checks a filled Solution Brief: a status line and four sections. Exit 0: all passed. Exit 1: something to fix.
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

SECTIONS = ["Problem and target", "What we'll build and how people use it", "Risks", "Budget and time box"]
OLD_PARTS = ["Waiting on", "Ledger", "Evidence", "Pass checks", "Change log", "From Volta",
             "Approved to date", "Estimate to complete", "Spent finding out", "Payback"]
STATUSES = ["Set up", "Exploring", "Approved to build", "Building", "Live"]
RISK_STATUSES = ["Open", "Partly covered", "Covered", "Tested", "Accepted"]
KINDS = ["Value", "Feasibility", "Usability", "Viability"]
SETTLED = ("Covered", "Tested", "Accepted")


def report(ok, passed, problem):
    global failed
    print(passed if ok else problem)
    failed = failed or not ok


def style(markup):
    found = re.search(r"<style\b.*?</style>", markup, flags=re.S | re.I)
    return " ".join(found.group(0).split()) if found else ""


def text_of(fragment):
    plain = html.unescape(re.sub(r"<[^>]+>", " ", fragment))
    return " ".join(plain.replace("’", "'").replace("‘", "'").split())


def is_empty(text):
    return text.strip() in ("", "—", "–", "-")


def has_gap(fragment):
    return 'class="tbc"' in fragment or re.search(r"\bTBD\b", text_of(fragment)) is not None


def rows_of(fragment):
    """Labelled rows (<div><b>Label</b>value</div>) as (label, value text, value markup)."""
    return [(text_of(label), text_of(value), value)
            for label, value in re.findall(r"<div>\s*<b>(.*?)</b>(.*?)</div>", fragment, flags=re.S)]


def body_rows(fragment):
    body = re.search(r"<tbody>(.*?)</tbody>", fragment, flags=re.S)
    return re.findall(r"<tr\b[^>]*>(.*?)</tr>", body.group(1), flags=re.S) if body else []


def cells(row):
    return re.findall(r"<t[hd]\b[^>]*>(.*?)</t[hd]>", row, flags=re.S)


def plain_version(label):
    found = re.fullmatch(r"(\d{1,3})\.(\d{1,3})", label)
    return (int(found.group(1)), int(found.group(2))) if found else None


template = open(sys.argv[2], encoding="utf-8").read()
report(style(source) == style(template), "Template styling: unchanged",
       "Template styling: changed. Start again from the template and change only the placeholders")

headings = [text_of(h) for h in re.findall(r"<h2\b[^>]*>(.*?)</h2>", page, flags=re.S)]
# An earlier layout may share a heading (such as Risks) with this one; a page with at most one
# of the four sections and two or more others is an earlier layout, not a damaged new one.
if sum(h in SECTIONS for h in headings) <= 1 and sum(h not in SECTIONS for h in headings) >= 2:
    print("Old layout: ask Volta to update this brief to the status line and four sections. "
          "The guide never rewrites an old-layout brief.")
    sys.exit(1)
report(headings == SECTIONS, "Sections: all four present and in order",
       "Sections: expected " + ", ".join(SECTIONS) + ". Found " + ", ".join(headings or ["none"]))

pieces = [text_of(p) for p in re.findall(r">([^<>]+)<", page)]
gone = [part for part in OLD_PARTS if part in pieces]
report(not gone, "Old parts: none left", "Old parts no longer on the page: " + ", ".join(gone))

left = sorted(set(re.findall(r"\{\{[^{}]*\}\}", no_comments)))
report(not left, "Placeholders: all filled", "Unfilled placeholders: " + " ".join(left))
report("<!--" not in source, "Template comments: removed", "Template comments are still in the file")

# The status line
facts_block = re.search(r'<div class="facts">(.*?)</div>\s*<div class="copy">', page, flags=re.S)
facts = {}
for label, rest in re.findall(r'<div>\s*<span class="k">(.*?)</span>(.*?)</div>', facts_block.group(1) if facts_block else "", flags=re.S):
    value, _, sub = rest.partition('<span class="sub">')
    facts[text_of(label)] = (text_of(value), text_of(sub), value)
missing_facts = [f for f in ["Status", "Builder", "Discovery hours", "Risks"] if f not in facts]
report(not missing_facts, "Status line: status, builder, discovery hours and risks",
       "Status line: missing " + ", ".join(missing_facts))

status, status_note, _ = facts.get("Status", ("", "", ""))
report(status in STATUSES, f"Status: {status}", f"Status: '{status}' must be one of " + ", ".join(STATUSES))
version_label = status_note.split("·")[0].strip()
version = plain_version(version_label)
report(version is not None, f"Version: {version_label}",
       f"Version: '{version_label}' must be a plain number such as 0.2 or 1.1, higher than every version already saved")

# The four sections
parts = re.split(r"<h2\b[^>]*>(.*?)</h2>", page, flags=re.S)
section = {}
for heading, content in zip(parts[1::2], parts[2::2]):
    section.setdefault(text_of(heading), content)

problem = rows_of(section.get("Problem and target", ""))
pb_text = next((v for label, v, _ in problem if label == "Problem brief"), "")
pb_number = re.search(r"(\d+)\.\d+", pb_text)
pb_confirmed = pb_number is not None and int(pb_number.group(1)) >= 1 and "draft" not in pb_text.lower()
guardrails = [v for label, v, _ in problem if label == "Must never happen"]
report(guardrails, f"Problem and target: {len(guardrails)} Must never happen", "Problem and target: copy each Must never happen guardrail from the Problem Brief")

build = section.get("What we'll build and how people use it", "")
build_rows = {label: (v, raw) for label, v, raw in rows_of(build)}
build_missing = [label for label in ["What gets built", "Used by", "Made of", "Cheaper ways ruled out"] if label not in build_rows]
report(not build_missing, "What we'll build and how people use it: all rows present",
       "What we'll build and how people use it: missing " + ", ".join(build_missing))
paragraph = re.search(r"<p>(.*?)</p>", build, flags=re.S)
words = len(text_of(paragraph.group(1)).split()) if paragraph else 0
report(words <= 150, f"How people use it: {words} words", f"How people use it: {words} words (150 or fewer)")
build_complete = not build_missing and paragraph is not None and words > 0 and not has_gap(build) and \
    all(not is_empty(v) for v, _ in build_rows.values())

# Risks
risk_rows = [cells(r) for r in body_rows(section.get("Risks", ""))]
risk_rows = [[text_of(c) for c in r] + [r[4] if len(r) > 4 else ""] for r in risk_rows]
malformed = [str(i + 1) for i, r in enumerate(risk_rows) if len(r) != 7]
report(risk_rows and not malformed, f"Risks: {len(risk_rows)} risks, each with #, what must be true, kind, status, settled by and before Live",
       "Risks: each row needs #, What must be true, Kind, Status, Settled by and Before Live. Check rows: " + ", ".join(malformed or ["none listed"]))
risk_rows = [r for r in risk_rows if len(r) == 7]
ranks = [r[0] for r in risk_rows]
report(ranks == [str(n) for n in range(1, len(ranks) + 1)], f"Risks: {len(ranks)} in rank order",
       f"Risks: must be numbered 1 to {len(ranks)} in order, worst first. Found " + ", ".join(ranks))
for number, what, kind, state, settled, live, settled_raw in risk_rows:
    if kind not in KINDS:
        report(False, "", f"Risks: row {number} has unknown kind '{kind}' (Value, Feasibility, Usability or Viability)")
    if state not in RISK_STATUSES:
        report(False, "", f"Risks: row {number} has unknown status '{state}' (Open, Partly covered, Covered, Tested or Accepted)")
    if state == "Covered" and (is_empty(settled) or has_gap(settled_raw)):
        report(False, "", f"Risks: row {number} is Covered without a source. Name the material or confirmed fact that settles it")
    if state == "Tested" and (is_empty(settled) or has_gap(settled_raw)):
        report(False, "", f"Risks: row {number} is Tested without the posted result. Name the Sync post with the experiment's result")
    if state == "Accepted" and (len(settled.split()) < 5 or has_gap(settled_raw)):
        report(False, "", f"Risks: row {number} is Accepted without a reason. Write Volta's reason in its row")

mandatory = [r for r in risk_rows if r[1].startswith(("Guardrail:", "Owner:", "Running cost:"))]
guardrail_risks = [r for r in risk_rows if r[1].startswith("Guardrail:")]
report(len(guardrail_risks) >= max(1, len(guardrails)), f"Risks: {len(guardrail_risks)} 'Guardrail:' risks",
       f"Risks: need one 'Guardrail:' risk for each Must never happen ({len(guardrails)} on the page, {len(guardrail_risks)} risks)")
def plain(t):
    return " ".join(t.lower().split()).rstrip(".")
uncarried = [g for g in guardrails if not any(plain(g) in plain(r[1]) for r in guardrail_risks)]
report(not uncarried, "Risks: each Must never happen has its 'Guardrail:' risk",
       "Risks: no 'Guardrail:' risk carries this Must never happen, in its words: " + "; ".join(uncarried))
report(any(r[1].startswith("Owner:") for r in risk_rows), "Risks: an 'Owner:' risk",
       "Risks: missing the 'Owner:' risk (who at the customer will run it)")
report(any(r[1].startswith("Running cost:") for r in risk_rows), "Risks: a 'Running cost:' risk",
       "Risks: missing the 'Running cost:' risk (it stays under the Problem Brief's ceiling)")
unshown = [r[0] for r in mandatory if is_empty(r[5])]
report(not unshown, "Risks: each Guardrail, Owner and Running cost risk says how it is shown before Live",
       "Risks: rows " + ", ".join(unshown) + " needs Before Live: how it will be shown on the real system before Live")

open_count = sum(r[3] == "Open" for r in risk_rows)
partly_count = sum(r[3] == "Partly covered" for r in risk_rows)
risks_line = facts.get("Risks", ("", "", ""))[0]
said_open = re.search(r"(\d+)\s+open", risks_line)
said_partly = re.search(r"(\d+)\s+partly covered", risks_line)
if said_open and said_partly:
    report((int(said_open.group(1)), int(said_partly.group(1))) == (open_count, partly_count),
           f"Status line: {open_count} open, {partly_count} partly covered",
           f"Status line: says {said_open.group(1)} open and {said_partly.group(1)} partly covered, "
           f"but the Risks section has {open_count} open and {partly_count} partly covered")
else:
    report(False, "", f"Status line: Risks should read '<n> open · <n> partly covered' (found '{risks_line}')")

# Budget and time box
budget = section.get("Budget and time box", "")
budget_rows = {label: (v, raw) for label, v, raw in rows_of(budget)}
budget_missing = [label for label in ["Discovery hours", "Sprints", "Build quote", "Success measure", "Volta's approval"] if label not in budget_rows]
report(not budget_missing, "Budget and time box: discovery hours, sprints, build quote, success measure and approval",
       "Budget and time box: missing " + ", ".join(budget_missing))
# Only the total is printed: hours used are logged in Sync.
hours, hours_note, _ = facts.get("Discovery hours", ("", "", ""))
hours_row = budget_rows.get("Discovery hours", ("", ""))[0]
hours_ok = re.fullmatch(r"\d+(?:\.\d+)? hours", hours) is not None
report(hours_ok, f"Discovery hours: {hours}", f"Status line: Discovery hours should read '<total> hours' (found '{hours}')")
if hours_ok and "Discovery hours" in budget_rows:
    report(hours_row.startswith(hours), "Discovery hours: the same in both places",
           f"Discovery hours: the status line says {hours}, but Budget and time box says '{hours_row}'")
used = re.findall(r"\d+(?:\.\d+)? of \d+(?:\.\d+)? hours|\d+(?:\.\d+)?(?: hours)? used|as reported in posts|reports hours in each weekly update",
                  f"{hours} {hours_note} {hours_row}", flags=re.I)
report(not used, "Discovery hours: no hours used on the page",
       "Discovery hours: only the total goes on the page, and hours used are logged in Sync. Found: '" + "' and '".join(used) + "'")
plain_text = text_of(page).replace("Budget and time box", " ")
stray = [plain_text[max(0, m.start() - 40):m.end() + 20] for m in re.finditer(r"budget", plain_text, flags=re.I)
         if "discovery" not in plain_text[max(0, m.start() - 25):m.start()].lower()]
report(not stray, "Budget: only the discovery budget is on the page",
       "Only the discovery budget goes on the page: Volta's build budget never does. Found: '" + "' and '".join(stray) + "'")
sprint_rows = [r for r in body_rows(budget) if "colspan" not in r]
scope_linked = re.search(r"<a\b[^>]*(issues/|>[^<]*scope)", budget, flags=re.I) is not None

builder = facts.get("Builder", ("", "", ""))[0]
gaps = len(re.findall(r'class="[^"]*\btbc\b', page)) + len(re.findall(r"\bTBD\b", text_of(re.sub(r'<span class="tbc">.*?</span>', " ", page, flags=re.S))))

if status in ("Set up", "Exploring"):
    report(version is None or version[0] == 0, f"{status}: version below 1.0 ({gaps} gap(s))",
           f"{status}: the version must stay below 1.0 until Volta saves 1.0 (Approved to build)")
    report(not scope_linked, f"{status}: no sprint linked to /scope yet",
           f"{status}: a sprint links a /scope issue, but there is no /scope issue before the build gate")
    if status == "Exploring" or (builder and "TBD" not in builder):
        report(pb_confirmed, "Builder brought in on a Problem Brief at 1.0 or later",
               f"A builder is at work, but the Problem Brief shown ('{pb_text}') is not at 1.0. No builder is brought in before it is")
elif status in STATUSES:
    if status == "Approved to build":
        report(version is None or version >= (1, 0), f"{status}: version 1.0 or later",
               f"{status}: the version must be 1.0 or later. Only Volta saves 1.0")
    else:
        report(version is None or version > (1, 0), f"{status}: version above 1.0",
               f"{status}: the version must be above 1.0. Volta saves 1.0 as Approved to build, then {status} as a later version")
    report(pb_confirmed, f"{status}: built against a Problem Brief at 1.0 or later",
           f"{status}: the Problem Brief shown ('{pb_text}') is not at 1.0 with both confirmations")
    unsettled = [r[0] for r in risk_rows if r[3] not in SETTLED]
    report(not unsettled, f"{status}: every risk settled",
           f"{status}: needs every risk Covered, Tested or Accepted. Not yet: rows " + ", ".join(unsettled))
    report(build_complete, "What we'll build and how people use it: complete",
           f"{status}: What we'll build and how people use it is not complete. Fill every row and the paragraph, with no gaps")
    for label in ["Build quote", "Success measure"]:
        value, raw = budget_rows.get(label, ("", ""))
        report(not is_empty(value) and not has_gap(raw), f"{status}: {label} filled in", f"{status}: {label} is not filled in")
    approval = budget_rows.get("Volta's approval", ("", ""))[0]
    report("Approved to build" in approval and re.search(r"\d", approval) is not None, f"{status}: Volta's approval recorded",
           f"{status}: Volta's approval is not recorded. It reads 'Approved to build, <who>, <date>, 1.0'")
    report(sprint_rows, f"{status}: {len(sprint_rows)} sprint(s) listed", f"{status}: list the sprints, each with what it delivers and its quote")
    if status == "Building":
        print(f"{status}: {gaps} gap(s)")
    else:
        report(gaps == 0, f"{status}: no gaps", f"{status}: {gaps} gap(s) left. This gate needs none")
    if status == "Live":
        unconfirmed = [r[0] for r in mandatory if not re.match(r"Shown, [^,\d][^,]*, [^,]*\d", r[5])]
        report(not unconfirmed, "Live: every Guardrail, Owner and Running cost risk shown on the real system, with who and when",
               "Live: rows " + ", ".join(unconfirmed) + " need Before Live to read 'Shown, <who>, <date>': shown on the real system and confirmed by a named person")

sys.exit(1 if failed else 0)
PY
