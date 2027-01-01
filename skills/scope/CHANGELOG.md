# Changelog: scope

## 2.0.1 (31 Dec 2026)

The offline contract tests now check long skill instructions without occasionally reporting a missing phrase that is present.

## 2.0.0 (31 Dec 2026)

Classify each requirement as Standard, Enhanced or Formal. Deterministic financial calculations require Formal. The contract checker catches missing tags, conflicting classifications and incomplete proof plans, checks release evidence against the delivery and candidate commit, and reruns a trusted project check for Formal releases.

## 1.3.0 (14 Dec 2026)

- Reads the Solution Brief 3.0 from Volta Sync (`read_brief`), not from a separate page. It proceeds only from a version at 1.0 or above with the status Approved to build, Building or Live, which only Volta can save; a builder's 0.N page that claims approval stops it, with the reason. It scopes one 30-day sprint at a time from the brief's sections 2 and 4, instead of a ledger row. It also stops, naming what is missing, when the brief is in the old layout, when section 2 or 4 is incomplete, or when every sprint already has a `/scope` issue.

## 1.2.0 (30 Nov 2026)

- Reads the Solution Brief 2.0: it scopes one approved build row from the brief's ledger once the brief is Approved to build (version 1.0 or later), and refuses finding-out rows, which never go through /scope or /document. A wrong approach is raised in the brief's discussion for Volta.

## 1.1.0 (28 Nov 2026)

- Adds the Assistant cards section for cards shown inside AI assistants (MCP Apps): a view spec per card, finding drawn cards by their `Card · <name>` artboards, approved deferrals and departures, and a running card as the mockup. Ships a copy of the Assistant cards standard v1.0 (`references/assistant-cards-standard.md`). `contract.py` refuses an incomplete card section in either contract, on dry runs too, and names each problem; contracts without the section are unchanged. New `scripts/card-check.mjs`: a check a project's tests call to load each card the way a host would and fail on more than two buttons, inline navigation, a missing or mismatched text answer, a visible click-only tool, an oversized result or a secret.

## 1.0.0 (19 Nov 2026)

- First release in the Volta AI Development Lifecycle repository.
