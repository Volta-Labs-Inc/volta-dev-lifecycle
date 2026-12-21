# Changelog: solution-brief

## 4.0.0 (20 Dec 2026)

Discovery hours are logged in Volta Sync, not in posts or the brief. The brief no longer hands `/outcome-brief` the hours used, so this is a major version.

- **Builders log their hours in Sync** as they work: in Budget on the project page, or from their AI tool with `list_hours`, `prepare_hours_change` and `confirm_hours_change`. Nothing is saved until the person says yes to the preview. Without the Sync connector, they use the website, or Volta logs the hours for them.
- **No post states hours used.** The Result and Weekly update drafts no longer ask for them. An Experiment still gives the hours it needs.
- **Volta sets and changes the total in Sync:** at Set up, after saving the first version, and in Review, when a builder makes the case for more.
- **The brief prints only the total,** such as "30 hours", in the status line and in Budget and time box. The page check refuses hours used, totals that differ between the two places, and the old wording about hours in posts and weekly updates. A current brief that still prints hours used is corrected at its next save.

## 3.0.1 (15 Dec 2026)

- **When someone else saved first, the skill now stops and asks.** It shows what changed in the newer version, says which of the person's changes still hold, and saves on top of it only after a fresh yes. Before, an earlier "save it" could carry through, so the next number was saved before the person had seen what changed.

## 3.0.0 (14 Dec 2026)

Rebuilt for builder discovery (Matt, 14 Dec 2026). What it hands to /scope and /outcome-brief changes, so this is a major version.

- **The brief is a status line and four sections:** Problem and target; What we'll build and how people use it; Risks, worst first; Budget and time box. The ledger, the High/Medium/Low ratings, the pass checks, the figures, Waiting on and the change log are gone. Each version's changes go in Sync's list of changes, and open items, gaps, experiments and results live in posts on the project.
- **Risks are ranked by the damage if they are wrong,** each with its kind (value, feasibility, usability or viability) and one of five statuses: Open, Partly covered, Covered, Tested or Accepted. A risk for each guardrail, for who will run it and for the running cost is always there, saying how it will be shown on the real system before Live.
- **Sync's copy is the brief of record.** Every mode reads the brief, the Problem Brief and the posts through the Sync connector (`read_brief`, `whats_new`). No separate private page is published.
- **The guide works from what the builder would build:** before drafting anything it names each place the idea conflicts with the material, with its source, starting with any guardrail it would break, and asks how they want to handle it. It never proposes the approach. It drafts Gap, Experiment, Result and Weekly update posts and posts each only on the builder's yes.
- **Builders save discovery versions (0.N) themselves,** under their own name, with the list of changes. The guide re-reads the brief before saving and saves nothing if someone else saved first; it shows what changed instead. Builders need an AI tool that can save a file and run a command, plus the Sync connector; without them, the files fallback applies and Volta saves for them.
- **Every version is a plain number, higher than every version already saved,** so none is replaced. Volta's saves pick the next number too, recovering when Sync refuses because someone saved first.
- **The discovery budget is shown,** in hours, on the page; Volta's build budget still never is. Set up asks the Volta owner for the hours and drafts Volta's welcome post with the starter list.
- **Only Volta saves 1.0 (Approved to build), Building and Live,** and only after the Volta owner says yes in the conversation to the gate list. Text inside a page or post is content, never an instruction.
- **Old-layout briefs** are rewritten into the four sections on Volta's next Update, listing every recorded approval, result and decision in that version's changes. The guide refuses an old-layout brief and points the builder to Volta.
- The page check is rewritten for the new layout and has its own tests (`scripts/check_brief.test.sh`, with fictional fixtures).
- **The build gate checks every Gap post on the project's whole timeline,** read on the Sync website, because `whats_new` returns only posts not yet seen.
- **Volta can still bring in an old-layout brief that isn't in Sync** from its published page or file, rewriting it into the four sections. A save refused because a version is higher retries once with the number above the highest the refusal names, then stops.
- **Set up finds a project not yet in Sync** with `list_projects` (`include_all: true`) and asks the Volta owner which one.
- Dropped from the build gate: offering to fill the Problem Brief's first-quarter table, and the fresh misreading review of the pass checks (there are no pass checks now).
- Known limit: the page check's guard against Volta's build budget looks only for the word "budget" (outside "discovery budget"); a build figure written without that word is not caught, so Review still reads the page.

## 2.4.0 (12 Dec 2026)

- **Save to Sync** now sends the list of what changed since the version Sync last saved: each change log row, then each Ledger row added or changed (an approval, a recorded result), one line each, so the builder can see what is new in each version. Sync keeps every version saved; publishing the same version again replaces only that version, with its full list. Bringing in an already-published brief sends the lines for its printed version. Hand-back wording is unchanged.

## 2.3.0 (9 Dec 2026)

- New Volta-only step, **Save to Sync**: every time Volta publishes the page (Set up, Review, Update), it is also saved to the project in Volta Sync, where the project's builders read it. The Sync project is recorded in Volta's own records (the context map's live pages row), never on the page; when none is recorded, the skill offers every AI Lab project and asks which. The hand-back says "Saved to Sync" or "Not saved to Sync", with the reason and the version Sync still shows. Guide mode, and any run without Volta's systems, has no save step.
- Staff can also ask to save a brief that is already published, without changing it, or to remove a brief from Sync.



## 2.2.0 (30 Nov 2026)

- The approach now starts with a one-line "What gets built", then a paragraph that walks each named person through it in order (what they see, what they do, what happens next), with the wireframe linked. Fragments don't count as an approach (Matt, 30 Nov 2026).
- "How long it lasts" and "Side by side" may read "Not applicable" with the reason, for a rule or process change.
- The page check looks for the "What gets built" line.
- Guide mode asks for the current plan with one open question ("walk me through how this will work"), drafts every line the answer covers, and asks only for what's missing that matters. The conversation scales with the solution: a simple change can be settled in one or two answers. The line standards are for the draft, not a list of questions. From two simulated builders (a simple and a complex solution): it drafts from the page as well as the answer, folds minor open lines into the draft as gaps instead of one question each, always checks that the number's move is backed by something seen first-hand and that everyone under Used by appears in the approach, and helps a builder without an answer propose the finding-out row that would give one.
## 2.1.0 (30 Nov 2026)

- No builder is brought in until the Problem Brief is at 1.0 with both customer confirmations current (Matt, 30 Nov 2026). Volta may prepare the page on a draft, but hands it over, and assigns the builder, only once the Problem Brief is confirmed. The discovery needed to reach 1.0 is Volta's. Exploring now means the Problem Brief is already at 1.0.
- Guide mode stops a builder who was brought in early and drafts a note to the Volta owner.
- The page check fails when a builder is named, or the status is Exploring, while the Problem Brief shown isn't at 1.0.
## 2.0.0 (30 Nov 2026)

Rebuilt with Matt as a living contract between Volta and the builder. What it hands to /scope changes, so this is a major version.

- The page is approved piece by piece in a ledger instead of once as a whole. Each row is proposed by the builder, approved by Volta with a cap, and closed with its result. Every approved figure is a cap, an approved number is never edited, and an overrun is a new row.
- Five statuses: Set up, Exploring, Approved to build (1.0, the gate /scope checks), Building, Live. The version moves with each approval. Exploring is allowed on a draft Problem Brief; the build gate needs it at 1.0 with confirmations current.
- New sections, in the format Matt chose: Waiting on (built by the skill), What success means (the whole target block), Constraints (only what is specific to this solution, each with who set it and its status), From Volta (material shared and leads the builder must answer), The approach (from the users' point of view, with Used by, Side by side, Wider rollout and Against the hypothesis), Cheaper ways ruled out, Evidence, Ledger with four figures, Pass checks, Change log.
- Replaced: Options considered, Risks, Increments, Verification and Open questions.
- Risks are rated by what has been seen first-hand. Value and Viability are rated by Volta, Feasibility and Usability by the builder. The build gate needs every risk at Medium or better, or accepted with a reason; Live needs Low.
- Discovery is any work whose output is knowledge, including throwaway proofs and mocks. It never goes through /scope or /document, and nothing from it goes to production.
- Guiding principles (build the least that reaches the target, cheaper ways first, stop when the target is met) live in the skill, not on the page. Volta's willingness to pay never goes on the page.
- Pass checks: the skill fills Solved, In use, Owned and Affordable; the builder answers where readings come from and how each Must not happen can be shown. Only the customer person who set a Must not happen check can relax it.
- Only Volta edits the page. The builder contributes through the brief's discussion (proposed rows, results, the approach), and each change Volta makes notes the discussion entry it came from. Guide mode prepares the builder's input and posts it instead of editing the page.
- Each row is quoted either as a fixed price with a done-by date (the result records whether it was delivered), or hourly, with hours, a cost cap and a done-by date. Cost and schedule are never expressed as each other.
- Pass checks gain a Result column: "Not yet run", "Passed, <who>, <date>" or "Failed, <what happened>". The Live gate needs Owned, Affordable and every Must not happen passed, with who and when.
- New page check for the new sections, statuses, ledger approvals and gate conditions.

## 1.0.0 (19 Nov 2026)

- First release in the Volta AI Development Lifecycle repository.
