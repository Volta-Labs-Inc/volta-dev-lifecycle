# Changelog: outcome-brief

## 0.4.0 (20 Dec 2026)

- Takes the discovery hours used from Volta Sync (`read_project`), where builders now log them, not from the Solution Brief. A Live brief that prints only the total no longer stops it for missing spend.
- When Sync has no hours for the project, or they can't be read, the page shows the gap and the hand-back says so. It never works the figure out from posts or a brief.

## 0.3.0 (14 Dec 2026)

- Reads the Solution Brief 3.0 from Volta Sync (`read_brief`), not from a separate page; the Problem Brief is read as before. It drafts only from a version above 1.0 with the status Live, which only Volta can save; a builder's 0.N page that claims Live stops it, with the reason.
- Takes the target from the brief's Problem and target, the spend (discovery hours used and approved build quotes) and the success measure from Budget and time box, the Live risks from Risks, and the `/scope` issues from the sprints. The ledger and pass checks it used to read are gone.

## 0.2.0 (30 Nov 2026)

Agreed with Matt in a section-by-section review, to match the v2.0 Problem and Solution Briefs.

- Drafting starts once the Solution Brief is Live. Final needs the Problem Brief at a confirmed version and the Solution Brief Live.
- The customer signs off the finished page in writing; an email reply counts. A recorded call is evidence, never sign-off. Sign-off shows under each person's name.
- The reading can be taken whenever Volta or the FDE judges it right. Before the Problem Brief's "Result read" date it is labelled as an early reading, with how many cycles it covers.
- Numbers are labelled by how they were produced, not how they arrived, with an order of preference from a reading the customer sends down to something said with no record. A dollar figure is shown as a calculation: the counted result times the agreed rate, each part labelled, ranges never rounded up.
- New verdict, "Target not met", when the starting value was only ever an estimate.
- The page shows the total cost of the work, the monthly running cost and payback. Never the customer's share or Volta's internal budget.
- New Collect mode: helps the FDE ask the customer for readings and post them to the brief's discussion. Only Volta edits the page.
- A new number, verdict or Done means item clears the sign-off until both people confirm again.
- Done means follows the Problem Brief's shape; internal buyer labels removed from the template.
- From three simulated runs (collecting, drafting, updating): the result is the average over the full cycles read, used for the headline, verdict, saving and payback; a reading short of the target before its "By" date isn't a verdict yet; Owned, Affordable and guardrails are re-checked over the reading period; the saving is the change times the rate confirmed before go-live, labelled an estimate when the start is one; payback arithmetic is defined; reading the tool's own data counts as a reading, and an unchecked memory of a call is verbal; Collect asks for a starting reading where the source keeps history, posts to the Solution Brief's discussion until an Outcome Brief exists, and ends with its own hand-back.
## 0.1.1 (30 Nov 2026)

- Reads the Solution Brief 2.0's pass checks (Solved, In use, Owned, Affordable, Must not happen, each with a Result) in place of its old verification rows, and finds scope issues from the ledger's build rows. Its own section-by-section review is still to come.

## 0.1.0 (29 Nov 2026)

- First draft, not yet released. Template and skill written after a trial on a finished engagement that had no briefs.
