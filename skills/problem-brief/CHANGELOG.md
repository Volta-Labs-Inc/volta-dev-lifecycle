# Changelog: problem-brief

## 2.2.0 (12 Dec 2026)

- **Save to Sync** now sends the list of what changed since the version Sync last saved, one line per change log row, so the project's builders can see what is new in each version. Sync keeps every version saved; publishing the same version again replaces only that version, with its full list. Bringing in an already-published brief sends the rows for its printed version. Hand-back wording is unchanged.

## 2.1.0 (9 Dec 2026)

- New Volta-only step, **Save to Sync**: every time the page is published, it is also saved to the project in Volta Sync, where the project's builders read it. The Sync project is recorded in Volta's own records (the context map's live pages row), never on the page; when none is recorded, the skill offers every AI Lab project and asks which. The hand-back says "Saved to Sync" or "Not saved to Sync", with the reason and the version Sync still shows.
- Staff can also ask to save a brief that is already published, without changing it, or to remove a brief from Sync.

## 2.0.1 (30 Nov 2026)

- Removed a link to a format example that only Volta could open. The template shows the format.

## 2.0.0 (30 Nov 2026)

Agreed with Matt in a section-by-section review. The target block the Solution Brief copies now carries more, so this is a major version.

- The problem statement answers six questions in order (who, the problem, its impact, how often, the cause, the desired outcome) in 150 words or fewer, with key numbers and no sources. An unconfirmed cause goes in, hedged. The misreading review now checks a fresh reader can answer all six.
- The rows under it become "How we know": only where each fact came from and whether it is confirmed.
- Headline: 12 words or fewer, in the customer's words, carrying the cost number only once verified.
- People: the Technical Lead is whoever at the customer answers for security and upkeep, never "none" and never Volta's builder ("advised by Volta's builder" where that applies). One person may hold two slots. "Confirmed <date>" shows under the first two names.
- Hypothesis: one sentence of 40 words or fewer linking cause to target, with no numbers and no tool. A builder's departure is flagged at Solution Brief review and this page updated.
- Target: 1.0 is allowed on a starting value labelled as an estimate, with a reading due by go-live unless the Volta owner says otherwise. An estimated start needs a fixed target value. New "How it is measured" line, and the metric must come from the statement. "By" stays at the quarter end, with a separate "Result read" date.
- Done means has a fixed shape: In use (required), Owned, Affordable as a ceiling, then up to two guardrails.
- The first-quarter table is filled only from an approved Solution Brief.
- One printed page is now the aim: the page check warns instead of failing. The section limits are checked instead.
- Change log: a customer confirmation gets a row; only sources the customer took part in are named; a change to the statement, starting value, target or Done means clears the confirmations until both people confirm again.
- Research notes now record what the customer already tried and why it didn't work.
- A name the customer's own people gave can go on the page marked "not yet spoken with"; the page can't go to the customer or reach 1.0 until Volta has spoken with them.
- One Problem Lead, never two: the person whose work the target measures most directly.
- A target the customer proposes is marked "Proposed by <name>, <date>" and counts only once both people confirm it.
- With several outcomes, the target is the one with the clearest financial impact; others become guardrails or their own brief.
- Rates are allowed as fixed values, and every target must be verifiable from a named source by someone other than the builder.
- A change of person in either customer slot clears the confirmations. A phone call or meeting is never written confirmation.
- Fixes from simulation: a TBD person no longer counts as two gaps; a clear instruction from the Volta owner counts as the answer; a confirmed page that loses its confirmations reads "Draft 1.1" until reconfirmed.

## 1.0.0 (19 Nov 2026)

- First release in the Volta AI Development Lifecycle repository.
