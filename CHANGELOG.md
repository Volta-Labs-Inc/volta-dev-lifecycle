# Changelog

## v5.3.0 (1 Jan 2027)

Use [`/guardrails assess`](skills/guardrails/assessment.md) to review an existing project for mandatory and optional proofs. The assessment reads the latest published verification guide at run time and flags when only local guidance is available.

## v5.2.0 (31 Dec 2026)

`/guardrails` 0.6.0 installs missing verification tools locally and in CI. Projects can use their own reviewed package installer before checks run. [Dependency setup](skills/guardrails/project-verification.md#install-missing-dependencies) covers adoption and repair.

## v5.1.0 (31 Dec 2026)

`/guardrails` 0.5.0 can set up and run [project verification](skills/guardrails/project-verification.md) for Standard, Enhanced and Formal work. Existing installations can opt in with a checked delivery plan and reviewed project checks. GitHub merge requirements remain an administrator decision.

## v5.0.0 (31 Dec 2026)

- Breaking change for active work. Each requirement now carries Standard, Enhanced or Formal verification from scope through delivery, independent review, release and maintenance. Every deterministic financial calculation requires Formal proof.
- Existing issues remain readable. Update active contracts through the owning skills before building. Install the skills together so every stage uses the same rules.
- The release check validates recorded results for the exact plan and candidate. For Formal work it also runs a trusted project check on the clean candidate and requires passing proof, application integration and rejection of a broken calculation. See [verification levels](skills/scope/references/verification.md).

## v4.2.0 (25 Dec 2026)

- `/guardrails` 0.3.0: a person now approves any git command that would throw away unsaved work, and any command that wipes a linked or remote Supabase database. It asks only when there is something to lose, so ordinary resets go straight through. Two ways past the existing blocks are also closed: a `#` in a web address earlier on the line, and a push from the default branch with its output redirected. Projects that already have the guardrails get this when a person installs again.

## v4.1.0 (23 Dec 2026)

- `/ship-it` 1.4.0: just before merging, it checks whether other work has reached the default branch since the tests ran. If so, it tests the two together first, and stops if the combination fails. This catches two changes that each pass and merge without a conflict but break the default branch together. An approval already given still stands.

## v4.0.0 (20 Dec 2026)

- `/solution-brief` 4.0.0: builders log discovery hours in Volta Sync, on the project page or from their AI tool, and no post states hours used. Volta sets and changes the total in Sync. The brief prints only the total, and the page check refuses hours used.
- `/outcome-brief` 0.4.0: takes the discovery hours used from Sync, and no longer stops when a Live Solution Brief prints only the total. If Sync has no hours, it says so.
- Needs the Volta Sync release that logs discovery hours. Release this after it, on the same day.

## v3.2.0 (16 Dec 2026)

- New skill, `/maintain` 0.1.0: the lifecycle becomes a loop. A production incident, a reported bug or a scheduled scan's finding is written up as a Maintenance Report on a new GitHub issue, with the approved requirement it broke and the test that would have caught it, and that issue goes back to `/scope`. After the fix ships, `/maintain close` shows that the test failed on the code from before the fix, passes now and runs in the project's regular checks. A small check refuses a report with no test and a close record for a test nobody saw fail. A person starts it; nothing runs by itself. First version: not yet used on a customer project.

## v3.1.0 (16 Dec 2026)

- `/guardrails` 0.2.0: three fixes from its first real use, on this repository. A project's own production commands are now added to the built-in ones; before, listing one quietly dropped the rest. When install cannot write a file, usually because an agent's sandbox protects the agent's settings, it sets up the other layers, says in plain words which file and which layer is off, and ends with a failure, where it used to crash. Install also names any file git ignores and prints the command that adds it, so the in-session block is not left out of the commit.

## v3.0.1 (15 Dec 2026)

- `/solution-brief` 3.0.1: when someone else saved a newer version first, the skill shows what changed and waits for a fresh yes before saving on top of it. An earlier "save it" no longer carries through.

## v3.0.0 (14 Dec 2026)

- `/solution-brief` 3.0.0: builder discovery, release 1. The Solution Brief is a status line and four sections (Problem and target; What we'll build and how people use it; Risks, worst first; Budget and time box), kept in Volta Sync as the brief of record. The work happens on the project in Sync: the builder's guide tests their idea against the discovery material, names each conflict with its source before drafting, ranks the risks by damage, drafts Gap, Experiment, Result and Weekly update posts, and saves discovery versions (0.N) under the builder's name, each only on the builder's yes. Versions are plain numbers that only go up. The discovery hours are on the page; Volta's build budget never is. Only Volta saves 1.0 (Approved to build), Building and Live, after the Volta owner's yes. Builders need the Sync connector and an AI tool that can save a file and run a command; without them, Volta saves for them. Old-layout briefs are rewritten by Volta on their next update. The page check is rewritten, with tests.
- `/scope` 1.3.0: reads the Solution Brief from Sync and proceeds only from a Volta-saved 1.0 or above, one 30-day sprint at a time.
- `/outcome-brief` 0.3.0: reads the Solution Brief from Sync and drafts only from a Volta-saved Live version above 1.0, taking the target, the spend, the success measure and the Live risks from its sections.
- Needs the Volta Sync release that lets builders save Solution Brief versions and adds `read_brief`. Release both on the same day.

## v2.6.0 (12 Dec 2026)

- New skill, `/guardrails` 0.1.0: automatic blocks set up once in a project's repository. They stop credentials reaching git, stop a fix from rewriting its own failing test, and stop commands that skip checks, override the repository's rules or change production without a person's approval. They act in the agent's session (Claude Code), at every commit (any tool) and on every pull request (GitHub). First version: not yet used on a customer project.
- `/ship-it` 1.3.0: a change that affects who can reach data, that the repository has asked someone to review, or that touches a path the project marks ask-first waits for a second person's approval before it merges. The agent's own review never counts, and the user can waive it only on a repository they administer. On a repository the user does not administer, every change waits unless its owner has agreed that routine changes merge on green checks. Every ship also checks the branch for credentials where the repository has the guardrails.
- `/start-work` 1.2.0: locks each failing test once it has failed for the right reason, where the repository has the guardrails, so the fix has to change the code.

## v2.5.0 (12 Dec 2026)

- `/problem-brief` 2.2.0 and `/solution-brief` 2.4.0: when run with Volta's systems, each save to Volta Sync also sends the list of what changed since the version Sync last saved, drawn from the page's change log (and, for the Solution Brief, its Ledger). Sync keeps every version, so the project's builders can see each version's changes and open an earlier one. Builders running either skill without Volta's systems see no change.

## v2.4.0 (9 Dec 2026)

- `/problem-brief` 2.1.0 and `/solution-brief` 2.3.0: when run with Volta's systems, every published brief is also saved to the project in Volta Sync, where the project's builders read it. The skill records which Sync project the brief belongs to in Volta's own records, asks when it doesn't know, and says in its hand-back whether the save worked or which version Sync still shows. Staff can also save an already-published brief, or remove one. Builders running `/solution-brief` without Volta's systems see no change.

## v2.3.0 (30 Nov 2026)

- `/solution-brief` 2.2.0: the approach states what gets built in one line, then walks each person through the new way of working, with the wireframe linked. "How long it lasts" and "Side by side" can be marked not applicable with a reason. Guide mode now gets there with one open question and drafts the rest from the answer, asking only for what's missing, so a simple solution isn't put through every question.

## v2.2.0 (30 Nov 2026)

- `/solution-brief` 2.1.0: no builder is brought in until the Problem Brief is confirmed at 1.0. Volta does the discovery needed to get there; the page is handed over, and the builder assigned, only after. The page check enforces it.

## v2.1.0 (30 Nov 2026)

- `/outcome-brief` 0.2.0: aligned with the v2.0 briefs in a section-by-section review with Matt. Drafting starts once the solution is Live; the customer signs off the finished page in writing (an email reply counts); numbers are labelled by how they were produced, and a dollar figure shows its working; a new "Target not met" verdict when the start was only ever estimated; the page shows the total cost of the work and payback; a new Collect mode helps the builder gather numbers from the customer and post them to the brief's discussion; a new number or verdict clears the sign-off. Pressure-tested in three simulated runs before release.

## v2.0.1 (30 Nov 2026)

- `/problem-brief` 2.0.1: removed a link to a format example that only Volta could open. The template shows the format.

## v2.0.0 (30 Nov 2026)

- `/problem-brief` 2.0.0: the problem statement answers six questions in 150 words or fewer; "How we know" rows hold only sources; 1.0 is allowed on a labelled estimate with a reading due by go-live; a fixed Done means shape (In use, Owned, Affordable, up to two guardrails); confirmations show on the page and clear when the problem, target, Done means or a person changes; one printed page is an aim, not a rule. Only Volta edits the page; others contribute through the brief's discussion.
- `/solution-brief` 2.0.0: rebuilt as a living contract between Volta and the builder. Work is approved row by row in a ledger, each approved figure is a cap, quoted as a fixed price or hourly with a done-by date. Five statuses, with "Approved to build" (1.0) as the gate /scope checks. Risks are rated by what has been seen first-hand. Pass checks carry a Result, and going Live needs them passed with who and when. Volta's budget never goes on the page. Only Volta edits the page; the builder's guide posts their input to the brief's discussion.
- `/scope` 1.2.0 scopes one approved build row from the Solution Brief's ledger and refuses finding-out rows.
- `/outcome-brief` 0.1.1 reads the Solution Brief's new pass checks.
- Both brief skills were pressure-tested in ten simulated runs before release.

## v1.3.0 (29 Nov 2026)

- New skill: `/outcome-brief` 0.1.0, the ninth. Once a solution has been in use, it writes the page a customer confirms: whether the problem was solved against the target in the Problem Brief, what that did for the business, how much the solution is used and what happens next. It needs both the Problem Brief and the Solution Brief, labels every number as a reading, an estimate or a verbal report, and lets only a reading decide the verdict. Volta-run.
- It is a first version. It has not yet been through a full engagement and has no automatic page check, so expect it to change.
- The guide is now titled AI Solution Development Lifecycle. Its address and the repository name are unchanged.

## v1.2.0 (28 Nov 2026)

- The skills enforce the Assistant cards standard (MCP Apps) v1.0 for cards shown inside Claude, ChatGPT and other assistants. `/scope` 1.1.0 writes a view spec for every card a design draws, and `/document` 1.1.0 plans a proof in each of five assistants. `/start-work` 1.1.0 and `/orchestrate` 1.1.0 require a passing card check and screenshots of each mode. `/ship-it` 1.2.0 requires live checks in Claude and ChatGPT and a record of what Claude Code's assistant received.
- `contract.py` refuses an incomplete card section in either contract and names what is missing. Contracts without cards behave as before.
- New card check (`skills/scope/scripts/card-check.mjs`), which a project's tests call against its own server. It needs Node 18 or later.

## v1.1.0 (26 Nov 2026)

- `/ship-it` 1.1.0 reviews each pull request before merging, fixes the defects it finds and gets the checks green, and asks you about choices the scope leaves open.
- Also released here: changes made since v1.0.0 to `/problem-brief`, `/solution-brief` and `/scope` (branding step for Volta's own copies, a misreading review for requirements and targets), plus agent instructions for this repository.

## v1.0.0 (19 Nov 2026)

First release. This repository is the single place Volta's AI development lifecycle skills are edited and the place builders download them from.

All eight skills at 1.0.0: problem-brief, solution-brief, scope, document, orchestrate, start-work, ship-it, and grill-me (optional).

- One edition for everyone: steps that need Volta's own systems say so and are skipped cleanly without them.
- Builders receive the approved 1.0 Solution Brief, and `/scope` reads it; for Volta customer work it stops and asks for the brief rather than scoping without it.
- `/ship-it` says up front that it merges the pull request itself, asks before merging into a branch with no required reviews unless you administer the repository, uses whichever merge method the repository allows, and finds the default branch instead of assuming `main`.
- A builder quick start, a worked example of a finished issue, install folders for Claude Code, Codex and Cursor, how to stay up to date, and an MIT licence.
