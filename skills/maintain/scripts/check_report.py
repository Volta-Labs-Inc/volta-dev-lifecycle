#!/usr/bin/env python3
"""Check a Maintenance Report before it is filed, or a close record before it is posted.

  check_report.py open <file>    a report, alone or inside a GitHub issue body
  check_report.py close <file>   a MAINTENANCE CLOSED / NOT CLOSED record

Use - as the file to read standard input. Standard library only.

It checks that the parts are there and say something. It cannot judge whether the
example is a good test: a person reads that.

Exit status: 0 complete, 1 refused (each reason on its own line), 2 could not run.
"""
from __future__ import annotations

import re
import sys
from typing import Dict, List, Optional, Tuple

TRIGGERS = ("incident", "bug", "scan")
DECISIONS = ("fix now", "schedule", "dismiss")
REPORT_HEADING = "Maintenance report"
ALWAYS_SECTIONS = [
    "What happened",
    "What should have happened",
    "Approved requirement",
    "Why nothing caught it",
]
TEST_SECTION = "The test that would have caught it"
DISMISS_SECTION = "Why it is dismissed"
QUESTIONS_SECTION = "Open questions"
TEST_FIELDS = ["Given", "When", "Then", "Runs"]
CLOSED_LINES = ["trigger", "fix", "test", "before", "now", "live", "open"]

NON_ANSWERS = {"", "-", "?", "none", "nothing", "n/a", "na", "tbd", "todo", "unknown", "not known"}
BY_HAND_RE = re.compile(r"\b(manual|manually|by hand)\b", re.I)
PLACEHOLDER_RE = re.compile(r"\[\[.*?\]\]", re.S)
TEMPLATE_TEXT_RE = re.compile(r"<[A-Za-z][^<>\n]*>")
# "**Name:** value" (the report's header) and "**Name** value" (Given, When, Then).
FIELD_RE = re.compile(r"^\s*(?:[-*]\s+)?\*\*([A-Za-z ]+?):?\*\*:?\s*(.*)$")
EVIDENCE_RE = re.compile(r"(?im)^\s*(?:[-*]\s+)?(seen in this session|reported by)\b")
RECORD_LINE_RE = re.compile(r"^([A-Za-z]+):\s*(.*)$")
RECORD_HEADER_RE = re.compile(r"^MAINTENANCE (CLOSED|NOT CLOSED) #\d+$")
COMMIT = r"[0-9a-f]{7,40}"
NOT_DONE_RE = re.compile(r"(not\b|un(verified|checked|tested)\b|to be\b|skipped\b|pending\b|later\b)", re.I)


def is_non_answer(value: str) -> bool:
    return value.strip().strip(".").strip().lower() in NON_ANSWERS


def is_fence(line: str) -> bool:
    return line.lstrip().startswith("```")


def without_code(text: str) -> str:
    """The text with code examples removed, so `[[ ... ]]` in a shell example
    is not mistaken for a placeholder."""
    kept, in_fence = [], False
    for line in text.split("\n"):
        if is_fence(line):
            in_fence = not in_fence
        elif not in_fence:
            kept.append(re.sub(r"`[^`\n]*`", "", line))
    return "\n".join(kept)


def placeholders(text: str) -> List[str]:
    return [f"Unfilled placeholder: {found}" for found in PLACEHOLDER_RE.findall(without_code(text))]


def starts_with_one_of(value: str, choices: Tuple[str, ...]) -> Optional[str]:
    lowered = value.strip().lower()
    for choice in choices:
        if re.match(r"%s\b" % re.escape(choice), lowered):
            return choice
    return None


def report_lines(text: str) -> Optional[List[str]]:
    """The lines of the report alone: from its heading to the next top-level
    heading or contract marker, so a report still checks once /scope and
    /document have written their sections onto the same issue."""
    lines = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    start = None
    for index, line in enumerate(lines):
        if re.match(r"^#\s+%s\s*$" % re.escape(REPORT_HEADING), line, re.I):
            start = index + 1
            break
    if start is None:
        return None
    kept: List[str] = []
    in_fence = False
    for line in lines[start:]:
        if is_fence(line):
            in_fence = not in_fence
        elif not in_fence and (re.match(r"^#\s+\S", line) or re.match(r"^<!--\s*/?contract:", line)):
            break
        kept.append(line)
    return kept


def split_report(lines: List[str]) -> Tuple[Dict[str, str], Dict[str, str]]:
    """Header fields (before the first section) and each section's text."""
    fields: Dict[str, str] = {}
    sections: Dict[str, List[str]] = {}
    current: Optional[str] = None
    in_fence = False
    for line in lines:
        if is_fence(line):
            in_fence = not in_fence
        heading = None if in_fence else re.match(r"^##\s+(.+?)\s*$", line)
        if heading:
            current = heading.group(1)
            sections[current] = []
        elif current is not None:
            sections[current].append(line)
        else:
            field = FIELD_RE.match(line)
            if field:
                fields[field.group(1).strip().lower()] = field.group(2).strip()
    return fields, {name: "\n".join(body).strip() for name, body in sections.items()}


def check_open(text: str) -> Tuple[List[str], List[str]]:
    """The reasons to refuse the report, and notes that do not refuse it."""
    lines = report_lines(text)
    if lines is None:
        return [f"No '# {REPORT_HEADING}' heading: start from the template in assets/."], []
    fields, sections = split_report(lines)
    problems = placeholders("\n".join(lines))
    notes: List[str] = []

    trigger = fields.get("trigger", "")
    if trigger.lower() not in TRIGGERS:
        problems.append(f"Trigger: must be incident, bug or scan (found '{trigger}').")
    if is_non_answer(fields.get("found", "")):
        problems.append("Found: say the date, who or what found it, and where.")
    if not starts_with_one_of(fields.get("still happening", ""), ("yes", "not known", "no")):
        problems.append("Still happening: must start with yes, no or not known.")

    decision_line = fields.get("decision", "")
    decision = starts_with_one_of(decision_line, DECISIONS)
    if not decision:
        problems.append(f"Decision: must be fix now, schedule or dismiss (found '{decision_line}').")
    elif re.search(r"\bnot yet decided\b", decision_line, re.I):
        notes.append("Nobody has decided yet: this is a recommendation. Do not file it until a person decides.")
    elif not re.search(r"\bby\s+\S", decision_line):
        problems.append(
            "Decision: say who decided (such as 'fix now, by <name or role>'), "
            "or write 'recommended: not yet decided'."
        )

    closing_section = DISMISS_SECTION if decision == "dismiss" else TEST_SECTION
    other_section = TEST_SECTION if decision == "dismiss" else DISMISS_SECTION
    if decision and other_section in sections:
        problems.append(f"Keep either '{TEST_SECTION}' or '{DISMISS_SECTION}', not both.")
    for name in ALWAYS_SECTIONS + [closing_section, QUESTIONS_SECTION]:
        if name not in sections:
            problems.append(f"Missing section: {name}.")
        elif not sections[name]:
            problems.append(f"Empty section: {name}.")

    happened = sections.get("What happened", "")
    if happened and not EVIDENCE_RE.search(happened):
        problems.append(
            "What happened: label each piece of evidence on its own line, starting "
            "'Seen in this session:' or 'Reported by <who>, <when>:'."
        )

    requirement = sections.get("Approved requirement", "")
    if requirement:
        says_none = re.match(r"none\b", requirement, re.I)
        none_with_reason = re.match(r"none\s*[:,;-]\s*\S", requirement, re.I)
        names_one = re.search(r"#\d+", requirement) and re.search(r"\b(SR|AC|TR)-\d+\b", requirement)
        if not (none_with_reason or (names_one and not says_none)):
            problems.append(
                "Approved requirement: name the issue and the identifier it breaks "
                "(such as #12 SR-02), or write 'None:' with the reason."
            )

    if closing_section == TEST_SECTION and sections.get(TEST_SECTION):
        test = {}
        for line in sections[TEST_SECTION].split("\n"):
            field = FIELD_RE.match(line)
            if field:
                test[field.group(1).strip().title()] = field.group(2).strip()
        missing = [name for name in TEST_FIELDS if is_non_answer(test.get(name, ""))]
        if missing:
            problems.append(
                f"{TEST_SECTION}: fill in Given, When, Then and Runs (missing: {', '.join(missing)})."
            )
        if BY_HAND_RE.search(test.get("Runs", "")):
            problems.append(
                "Runs: a check someone does by hand is not a permanent test. "
                "Name the test run or the scheduled check it joins."
            )

    if closing_section == DISMISS_SECTION and is_non_answer(sections.get(DISMISS_SECTION, "x")):
        problems.append(
            f"{DISMISS_SECTION}: a dismissal needs its reason, so the same finding "
            "is not raised as new next time."
        )
    return problems, notes


def check_close(text: str) -> Tuple[List[str], str]:
    """The reasons to refuse the record, and the verdict it carries."""
    # The skill shows the record indented inside a code fence; accept it copied that way.
    lines = [line.strip() for line in text.replace("\r\n", "\n").split("\n") if not is_fence(line)]
    first = next((line for line in lines if line), "")
    header = RECORD_HEADER_RE.match(first)
    if not header:
        return [
            "First line: must be 'MAINTENANCE CLOSED #<issue>' or "
            f"'MAINTENANCE NOT CLOSED #<issue>' (found '{first}')."
        ], ""
    verdict = header.group(1)
    problems = placeholders(text)
    problems += [f"Unfilled placeholder: {found}" for found in TEMPLATE_TEXT_RE.findall(text)]
    record: Dict[str, str] = {}
    for line in lines:
        found = RECORD_LINE_RE.match(line)
        if not found:
            continue
        name = found.group(1).lower()
        if name in record:
            problems.append(f"{found.group(1)}: appears more than once.")
        record[name] = found.group(2).strip()

    if not starts_with_one_of(record.get("trigger", ""), TRIGGERS):
        problems.append("Trigger: must start with incident, bug or scan.")
    if verdict == "NOT CLOSED":
        if is_non_answer(record.get("missing", "")):
            problems.append("Missing: say what stands between this report and closed.")
        return problems, verdict

    if not re.search(r"PR\s+#\d+\b.*\bcommit\s+%s\b" % COMMIT, record.get("fix", ""), re.I):
        problems.append("Fix: name the pull request and the merge commit (such as 'PR #58, merge commit 4c1e9a7').")
    test = record.get("test", "")
    if is_non_answer(test):
        problems.append("Test: name the test and the regular test run it is part of.")
    elif BY_HAND_RE.search(test) or re.search(r"\bskipped\b", test, re.I):
        problems.append("Test: a check someone does by hand, or a test that is skipped, is not a permanent test.")
    before = re.match(r"FAILED on (%s)\b" % COMMIT, record.get("before", ""), re.I)
    if not before:
        problems.append(
            "Before: must start with FAILED on <the commit before the fix>. A test nobody saw fail "
            "on the code from before the fix has not been shown to catch the problem. "
            "Post MAINTENANCE NOT CLOSED instead."
        )
    elif not re.search(r"re-run in this session|builder's report", record["before"], re.I):
        problems.append(
            "Before: say how the failure is known: 're-run in this session' or 'per the builder's report'."
        )
    now = re.match(r"PASSES on (%s)\b" % COMMIT, record.get("now", ""), re.I)
    if not now:
        problems.append("Now: must start with PASSES on <commit>.")
    if before and now and before.group(1).lower() == now.group(1).lower():
        problems.append("Before and Now name the same commit: the failure has to be on the code from before the fix.")
    live = record.get("live", "")
    if is_non_answer(live) or NOT_DONE_RE.match(live):
        problems.append(
            "Live: say how it was shown that the problem no longer happens on the live "
            "system. If it was not, post MAINTENANCE NOT CLOSED instead."
        )
    if not record.get("open", "").strip():
        problems.append("Open: say what is still open, or none.")
    return problems, verdict


def main(argv: List[str]) -> int:
    if len(argv) != 2 or argv[0] not in ("open", "close"):
        print(__doc__.strip(), file=sys.stderr)
        return 2
    mode, path = argv
    try:
        text = sys.stdin.read() if path == "-" else open(path, encoding="utf-8").read()
    except OSError as error:
        print(f"Could not read {path}: {error.strerror}", file=sys.stderr)
        return 2
    if mode == "open":
        problems, notes = check_open(text)
        done = "The report is complete."
    else:
        problems, verdict = check_close(text)
        notes = []
        done = f"The record is complete: {verdict}."
    if problems:
        for problem in problems:
            print(f"Refused: {problem}")
        return 1
    print(done)
    for note in notes:
        print(f"Note: {note}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
