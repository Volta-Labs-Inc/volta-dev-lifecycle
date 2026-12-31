# Changelog: maintain

## 0.2.0 (31 Dec 2026)

Retain verification requirements when addressing a regression. Require fresh proof for deterministic financial fixes.

## 0.1.0 (16 Dec 2026)

- First version. Takes a production incident, a reported bug or a scheduled scan's finding and writes it up as a Maintenance Report on a new GitHub issue: what happened, what should have happened, which approved requirement it broke, and the test that would have caught it. The issue then goes to `/scope`, so the fix runs through the lifecycle. After the fix ships, `/maintain close` shows that the test failed on the code from before the fix, passes now and runs in the project's regular checks, and records that on the issue.
- One script, `scripts/check_report.py`, refuses a report with no test, no labelled evidence, no named decision or no dismissal reason, and a close record for a test nobody saw fail. It has its own tests. It checks that the parts are there; whether the example is a good test is for a person to read.
- Nothing runs by itself: a person starts it, or the project's own scheduler does after a scan. It does not watch production, run scans, write the fix or change production. Not yet used on a customer project.
