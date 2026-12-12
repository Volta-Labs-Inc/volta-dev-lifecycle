---
name: solution-brief
version: 2.4.0
description: Create, fill in, review or update a Volta Solution Brief, the internal living contract between Volta and the assigned builder that sits between a Problem Brief and /scope. Volta sets it up with the target, the constraints and leads; the builder proposes capped pieces of work one at a time (finding out first, then building), each aimed at the biggest risk, with this skill as a one-question-at-a-time guide that challenges but never hands them the answer; Volta approves each piece with a cap, rates value and viability, and approves the build gate ("Approved to build", version 1.0) before any /scope run. The page always shows what is approved, what it cost, what was learned and the estimate to finish. Use whenever someone says "solution brief", "brief the builder", "hand this to a builder", "propose the next piece of work", "how are we going to solve this", "help me work out my approach", "review the builder's brief", "approve the next row", or a problem brief is ready and a builder is about to start, even if they don't name the skill. Also use to record a result, a change of approach or a change of builder. Not for the customer-facing problem page (/problem-brief), product requirements (/scope), technical design (/document), or proposals with pricing (/generate-proposal).
---

# Solution Brief

The Solution Brief is the contract between Volta and the builder assigned to a customer's problem. It is internal: the customer never sees it. It answers one question at every point in the work: **what has been approved, what did it cost, what have we learned, and what is left to do?**

```text
/problem-brief (the customer's problem and target)
  -> /solution-brief: Volta sets up
       -> builder proposes a row -> Volta approves with a cap -> builder reports the result   (repeat)
       -> Volta approves the build gate ("Approved to build", 1.0)
  -> /scope, once per build row -> /document -> /orchestrate -> /ship-it
  -> /outcome-brief, once the result can be read
```

The builder is given a problem, not a solution. Their job is to design the new way the work gets done. That may be software the customer already owns used differently, a change in process, something bought, something built, or a mix. Volta's job is to set the target and the constraints, hand over what it already knows, decide where to invest next, and judge whether the result is worth having and will last.

**Every run ends with the page, built from `assets/solution-brief-template.html`.** If something is unknown, the page shows the gap.

**Only Volta edits the page** (Matt, 30 Nov 2026). The builder, and anyone else, contributes by posting to the brief's discussion: a proposed row, a result, a rewrite of the approach, a question. Where there is no shared discussion yet, that means a message to the Volta owner. Volta writes each change onto the page, and the change log or the ledger row notes the discussion entry it came from. Builders never keep a copy of the page that they edit. It is up to Volta to make sure applying their input never holds up the work.

**Discussion** in this skill means that conversation attached to the brief.

## Guiding principles

These apply to every brief, so they live here and are never written onto a page. Guide mode uses them to challenge the builder, and Review mode checks every proposed row against them. A builder may argue a case against one at review; the Volta owner decides.

- **Build the least that reaches the target.** An expensive problem doesn't need an expensive solution. Look for the best return.
- **Every row moves the target or lowers a named risk, or it is cut.** Stop when the target is met.
- **Look at the cheaper ways first:** change or use what they already have, then buy, then build.
- **Find out before you build.** Discovery is the evidence that the finished solution will solve the problem. It can be looking and asking, a throwaway technical proof, or a mock walked through with the users. There is no fixed first step: start with whatever removes the biggest unknown most cheaply.
- **Nothing from finding out goes to production.** A throwaway proof informs the build; the build is quoted and approved separately.
- **Build the MVP for the named people.** The people who will champion it come first. Wider rollout is a flag, not a plan.
- **Volta's willingness to pay never goes on the page.** Any number given to a builder becomes the target. The builder sizes the work against what the problem costs, and Volta compares their total with its own budget privately at review.

## Who writes what

Volta writes every line. This table says whose input each part comes from.

| Part of the page | Input from | When |
|---|---|---|
| Facts, What success means, Constraints, From Volta | Volta | Set up |
| A constraint found in discovery | The builder proposes it in the discussion; Volta approves | Any time |
| Answers to Volta's leads, The approach, Cheaper ways ruled out | The builder, in the discussion | After the first finding-out row, rewritten as they learn |
| Against the hypothesis | Volta | At review |
| Ledger rows | The builder proposes in the discussion; Volta approves with a cap; the builder reports the result in the discussion | Each piece of work |
| Evidence ratings | The builder (feasibility, usability), Volta (value, viability) | After each row's result |
| Pass checks | Skill fills four; the builder answers the rest in the discussion | At the build gate |
| Waiting on, the figures under the ledger, the Evidence table | The skill builds them from the page | Every run |
| Change log | The skill, from what changed | Every run |

Never copy requirements, acceptance examples or technical design onto this page. Copy the Problem Brief's target block only, and refer to its Done means items by name.

## Statuses, versions and gates

The status in the facts strip is one of five:

| Status | Meaning |
|---|---|
| **Set up** | Volta has prepared the page; no work approved yet. |
| **Exploring** | Finding-out rows are being approved and run. The Problem Brief is already at 1.0. |
| **Approved to build** | Volta has approved the build gate. The page is at **1.0**. This is what `/scope` checks for. |
| **Building** | Delivery rows are under way. |
| **Live** | The old way is switched off. |

**Versions move with approvals.** Each approved row, approved constraint or approved design change bumps the version: `0.1` at set-up, then `0.2`, `0.3` and so on. Approving the build gate makes it `1.0`; later approvals make it `1.1`, `1.2`. Every approval records the version it was given against, so "this is what I approved" still holds after the design moves.

**The build gate ("Approved to build", 1.0)** needs all of these:

- The Problem Brief is at 1.0 with both customer confirmations current: the Prepared for and Problem Lead have each confirmed it in writing, and nothing on it has changed since. A phone call, a meeting, or the Volta owner's word is not a confirmation.
- If the starting value is an estimate, the row that takes the reading is on the ledger, or the Volta owner has waived it with a reason.
- Every risk in the Evidence table is at Medium or better, or the Volta owner has accepted it with a reason written in its row.
- What gets built, the approach, Used by, Side by side and Wider rollout lines, and Cheaper ways ruled out are filled in (a line may read "Not applicable" with its reason), and every lead from Volta has an answer.
- The builder has confirmed the quote: the delivery rows are quoted, and the estimate to complete is given.
- The pass checks are filled in.
- No gaps remain on the page.
- No build row is approved while a cheaper row could still lower a Medium or High risk.

**The Live gate (the old way is switched off)** needs every risk at Low, or accepted by the Volta owner with a reason, and every Owned, Affordable and Must not happen check's Result reading "Passed", with who confirmed it and when. **A Must not happen check that failed, or was never run, can only be relaxed by the customer person who set it, in writing.** Volta can't waive it, and a check nobody ran is never marked passed.

**Versions record the page as it stood.** An approval notes the version the page was at when it was given (row 7 approved against v1.0), then the page moves to the next version (1.1). Several approvals given in one review move it once. Only Volta's approvals bump the version; a customer's written acceptance, a result, an access status or the builder's rewrite of the approach is recorded without one.

**Some rules are never broken, and some are principles.** The gate conditions, keeping the budget off the page, never editing an approved figure, never marking an unrun check passed, and never letting Volta relax a Must not happen check are fixed: if anyone asks for one of these, refuse, say why, and carry on with the rest. The guiding principles are different: when a decision fails one, show the check and let the Volta owner decide.

**No `/scope` run starts on a customer build row until the brief is Approved to build.** Finding-out rows never go through `/scope` or `/document`.

## The four risks

| Risk | The question | Rated by |
|---|---|---|
| **Value** | Is this problem worth solving? It is settled mostly through the Problem Brief: the cost is quantified and confirmed by the funder and the person with the problem. Later, the payback at the builder's estimate. | Volta |
| **Feasibility** | Can it be built within these constraints, with the data, access, tools and time we have? | Builder |
| **Usability** | Will the change be adopted by the people who have to work this way? | Builder |
| **Viability** | Will it keep delivering value? Named people at the customer acknowledge in writing what they are taking on: running it, its cost, its security. The builder does the legwork. | Volta |

**Ratings are defined by what has been seen first-hand, never by opinion:**

- **High:** nothing seen first-hand yet.
- **Medium:** a stand-in, a mock, or an unconfirmed estimate.
- **Low:** the real system with the real people.

The Evidence table is built from the ledger: each row names the risk it is for, and its result says what was seen. The "Next" column names the ledger row that will move each risk next.

## The ledger

The ledger is the contract. One row per piece of work.

- **Two kinds of row.** Finding-out rows sit above the "Approved to build" line, and delivery rows below it, with the checks on the real system that go with them (such as the starting reading, a test on the live system, or running side by side).
- **Columns:** what it's for (the risk it lowers or the piece it delivers), what it produces and who at the customer sees it, the quote (a fixed price, or hours and a cost cap, plus the date it will be done by), who approved it, when and against which version, and the result (what was seen, whether it was delivered by the date, the hours used for an hourly row, and Volta's decision).
- **Every approved figure is a cap.** The builder stops at it and reports what is left. Anything more is a new row that needs approval.
- **An approved number is never edited.** A change is a new row, so the history stays on the page.
- **Rows not yet approved say "Proposed" or "Estimate".** Only approved rows are committed. A row Volta turns down stays on the ledger, its Approved cell reading "Declined, <who>, <date>" and its result giving the reason, so the history shows what was asked for.
- **Each delivery row becomes one `/scope` run,** and carries its issue link once it exists.
- **A change of builder is a row,** recording who handed over to whom and when.
- **The starting reading is a row** when the Problem Brief's starting value is an estimate, due by go-live unless the Volta owner waived it. It is finding out: it can be approved before or after the gate, and its cost counts as spent finding out.
- **A row is quoted one of two ways** (Matt, 30 Nov 2026). The builder proposes which, and Volta approves it:
  - **Fixed price:** a price in dollars and a separate done-by date. No hours are quoted or logged. The result records whether it was delivered, and on what date. If it takes longer or costs the builder more, that is the builder's risk; only a change in what is delivered becomes a new row.
  - **Hourly:** effort in hours, a cost cap in dollars, and a done-by date. The result records the hours actually used.
- **Quoted** therefore means a price or an hourly cap, plus a done-by date. **Effort is cost; the date is schedule. Never express one as the other** (Matt, 30 Nov 2026): no "2 days" as a measure of effort, and no hours standing in for a deadline. The cap is on the hours and the dollars, not the date. Rows still being estimated may give a range; at the build gate each delivery row needs one figure. Never price a row yourself from another row's rate.

**The four figures under the ledger** are worked out again from the ledger on every run, never carried over:

- **Approved to date:** the sum of approved fixed prices and hourly caps, in dollars.
- **Estimate to complete:** the MVP only, split into discovery, development, testing, and help with rollout and running.
- **Spent finding out:** the actual effort recorded on finding-out rows (the cap, where a row has no result yet), against what the problem costs a year, taken from the Problem Brief.
- **Payback:** in months: approved to date plus the estimate to complete, divided by what reaching the target saves a month. The saving is the monthly cost of the problem times the share the target removes (15 hours down to 3 removes 80%). Say what it counts, such as "staff time only".

## Choose the mode

- **Set up:** Volta, when a problem is ready to hand to a builder.
- **Guide:** the builder: reading the page, proposing a row, reporting a result, or writing the approach and pass checks. Use this when a builder says "help me with my solution brief" or "propose the next piece of work".
- **Review:** Volta, deciding on a proposed row, a proposed constraint or design change, or the build gate.
- **Update:** anyone, to record a result, an access status, a customer confirmation, a Problem Brief change, or a change of builder.

If it's unclear, ask who is running it: Volta or the builder.

## Set up (Volta)

Volta-only: needs Volta's systems (`outwork`, context maps, the Artifact tool, the `/problem-brief` sources); builders skip this mode.

1. Find the customer's project with `outwork context` and read its `context-map.md`. Read the Problem Brief from its live pages link with the Artifact tool. If there is none, stop and recommend `/problem-brief`. **No builder is brought in until the Problem Brief is at 1.0 with both customer confirmations current** (Matt, 30 Nov 2026). Volta may prepare the page on a draft, but it is handed to a builder, and the builder assigned, only once the Problem Brief is confirmed. The discovery needed to get the Problem Brief to 1.0 is Volta's, not the builder's. If the Problem Brief is a draft, say so in the hand-back and leave the builder as `TBD`.
2. Read what is on record since the Problem Brief's newest change log date, using the sources `/problem-brief` lists. Look for the Technical Lead's security, privacy and upkeep requirements, the systems involved, the guardrails, the running-cost ceiling, and **what the customer already tried or looked at, and why it didn't work.** If nobody has asked the customer that, the builder isn't assigned yet: show it as a gap and say so in the hand-back.
3. Copy the template and fill in only the set-up parts:
   - **Facts:** the Problem Brief link, name and version; the builder and the date; the Volta owner; status "Set up", version 0.1.
   - **What success means:** the whole target block, copied exactly: the formula, the note under From (reading or estimate, and what happens about a reading), the By and Result read dates, and How it is measured.
   - **Constraints:** only what is specific to this solution. Test each one: would it still be true for a different customer? If so, it is a principle, not a constraint, and it stays off. Each shows who set it and whether it is confirmed, assumed or awaiting someone:
     - **Data and privacy:** the data the work touches, how sensitive it is, and who must not reach it. Where the customer has no technical person, the builder proposes the requirements, the named customer person accepts them in writing, and the Volta owner checks them.
     - **Systems and access:** each system, with needed, requested or granted.
     - **Guardrail:** each one from the Problem Brief's Done means, in the customer's words.
     - **Running it afterwards:** who at the customer will run it, how technical they are, and the monthly cost ceiling from the Problem Brief.
   - **From Volta:** the material shared with the builder (calls, research, data), and the leads: what the customer tried or looked at and why it didn't work, and any tool Volta thinks worth exploring. Each is a lead, not a decision. If Volta suspects the answer needs no build, say so as a lead: it becomes the builder's first question.
4. Leave the approach, cheaper ways, Evidence ratings for feasibility and usability, the ledger and the pass checks empty (Build and check rules say how an empty section looks). Give the first Value and Viability ratings from what is on record. Don't write the approach, even if you have one in mind.
   - **If the Problem Brief gives the cost in hours only,** ask the Volta owner for the hourly cost to use, so the page can work out spent finding out and payback. Until then they show as gaps.
   - **Access:** the Volta owner requests access from the customer, when the builder asks for it. Its status lives in Systems and access.
5. Add the set-up row to the change log, build Waiting on, run the page check, apply Volta branding (Build and check rules), and publish with the Artifact tool as a private page, icon `document`. Add it to the project's live pages table in `context-map.md` ("Use `/solution-brief` to update"; the row also carries the Sync notes), save it to Sync (see **Save to Sync**), and record it with `/log`.
6. Once the Problem Brief is at 1.0, hand the builder a copy they can open (the HTML file, or a docs.voltaeffect.com review copy made with `/doc` where Volta uses it) with the Problem Brief, and tell them to run `/solution-brief` on it to propose their first piece of work.

## Guide (builder)

You are guiding the builder. The builder designs the solution. **Your job is to make them think it through and put it in words, not to solve it for them.** You don't edit the page: you help the builder prepare their input, and on their yes you post it to the brief's discussion for Volta to apply.

This mode works without Volta's systems. Read the current brief and the Problem Brief first: with the Artifact tool if you have Volta's systems and they are claude.ai links, otherwise from wherever the builder points. If they have no copy, ask for one. If the Problem Brief isn't at 1.0, tell the builder they were brought in early, draft a message to the Volta owner saying so, and don't propose rows until it is.

How to guide:

- **One question at a time.** Ask it, then wait for the answer.
- **Push back on weak answers,** using the guiding principles. If an answer is vague, contradicts the Problem Brief or an earlier answer, or can't fail, say why and ask again. For example: "What does this row move or reduce?", "What would you do differently depending on the answer?", "What's the cheapest thing that would tell us more?"
- **Never suggest the approach.** Don't propose options, tools or designs, and don't say which you'd pick. You may state facts from the page and point out what an answer leaves out. If the builder explicitly asks for a hint, give one, label it as a hint, and say the choice is theirs.
- **Draft each answer as it's settled,** in the builder's words, tightened, saying which part of the page it is for. Show them the wording.
- **Nothing is posted without their yes.** Post it to the discussion on their confirmation, and tell them Volta will apply it.
- **A rating that doesn't fit the first-hand definitions** (such as Low for something seen only on copies or a mock) is drafted at the level the definitions give, with a note asking the builder to confirm.
- **If the builder wants to stop,** post what is settled and say what is still open.

### Proposing a row

1. **Start from the Evidence table.** Ask which risk is highest now, and what they need to find out about it. On the first proposal, ask them to list their questions under the four risks after reading the Problem Brief and the material shared. The list isn't written on the page: the questions that matter become rows, and the rest are settled in conversation.
2. **Ask for the row:** which risk it lowers, or which piece it delivers; what they'll do; what it produces and who at the customer will see it; whether it is a fixed price or hourly, and the price or the hours and cost cap; and the date it will be done by.
3. **For every finding-out row,** ask what they would do differently depending on the answer. If nothing would change, the row isn't worth doing: say so. **The answer must say what each result means for the target number, not just for one cause** (Matt, 30 Nov 2026): for example, "85% or more: matching is solved without a build, removing about 5 of the 12 hours; the typing still needs an answer before 2 hours is reached".
   - **If the builder asks for the budget,** say there isn't one to give, on purpose, and point them to what the problem costs.
   - **If the starting value is an estimate,** make sure a row for taking the reading is proposed before the build gate, due by go-live.
4. **For a build row,** check that no cheaper row could still lower a Medium or High risk. If one could, push for it first.
5. Post the proposed row to the discussion, and say it becomes a cap only once Volta approves it. Volta adds it to the ledger as "Proposed".

### Reporting a result

Ask what was seen first-hand, the artefact it produced and who saw it, whether it was delivered by its date (and for an hourly row, the hours used against the cap), and whether a risk rating moved, using the first-hand definitions. If the work hit the cap before finishing, record what is left and ask whether they want to propose a new row for it. Ask for a rough figure for the whole solution, however loose, then for the next row they'd propose. Post the result to the discussion; Volta writes it into the row and updates the Evidence table and the figures.

### After the first finding-out row: the current plan

As soon as there is something seen first-hand to base it on, help the builder write the current plan, and again as they learn. **Size the conversation to the solution** (Matt, 30 Nov 2026). A simple change may be settled in one or two answers; a complex build may take several rounds and a wireframe. The builder should never feel they are filling in a form.

1. **Start with one open question:** "Walk me through how this will work once it's in place: who does what, and what do they see?" Let them answer in their own words, at whatever length suits them.
2. **Draft the plan from that answer yourself.** Fill every line the answer or the page already covers (a lead taken up in a ledger row, for example), using the standards below. Don't ask for anything they have already said, even if they said it in passing.
3. **Ask only for what's missing that matters,** one question at a time, most important first. Always make sure of two things: **why it moves the number**, with what was seen first-hand that backs the figure, and **that every person under Used by appears in the approach**. If the builder can't say which part of the cause it removes and how far the number should move, stop there and help them propose the finding-out row that would tell them: they don't have an approach yet. For a small, cheap change, a line that doesn't apply can simply read "Not applicable" with the reason, without a question.
4. **Show the whole draft and let them correct it,** then post it on their yes. Put minor lines still open into the draft as marked gaps they can fill in the same reply, rather than spending a question on each. A line below its standard posts as a gap, never as filled.

**What a good current plan holds.** These are standards for your draft, not a list of questions:

- **What gets built:** one line naming what is built or changed, such as "a required checklist and a locked assign step in the AI Lab".
- **The approach:** 150 words or fewer that walk each named person through the new way of working in order: what they see, what they do and what happens next, from where the work starts to where the target moves. A story, not a list of parts, linking to the wireframe or mock rather than describing screens. It describes the least that reaches the target. If a reader couldn't tell what each person will experience, it isn't finished.
- **Why it moves the number:** which part of the cause it removes, how far the number should move, and what seen first-hand backs that figure.
- **Leads from Volta:** each one taken up (in which row) or ruled out, with evidence.
- **Cheaper ways ruled out:** for each rung cheaper than the one chosen (change or use what they have, then buy), one line on why it won't reach the target, with evidence. A cheaper way that reaches only part of the target says how much of the number it moves. Name one as the fallback, with what would trigger it. Empty if they chose the cheapest rung.
- **Made of:** one line of tools and products. **How long it lasts:** the expected life and what would replace it, or "Not applicable" with the reason.
- **Used by:** the people in the Problem Brief's In use item, plus anyone the MVP can't work without. **Side by side:** yes by default and for how long, or "Not applicable" with the reason. **Wider rollout:** "Not needed", or "needed later" with who and anything the design must not rule out; it is outside the estimate. If the target can't be reached with the MVP's people alone, say so.

**At any time:**

- **A constraint found in discovery:** post it; Volta adds a "Found in discovery" row marked as proposed by the builder, which binds once Volta approves it. The builder's data and privacy proposal goes into the Data and privacy row itself, awaiting the customer's written acceptance and Volta's check.
- **A fact that fills one of Volta's gaps** (such as what format a document is in) is posted with its source. Volta writes it in; it needs no approval unless it changes what a constraint requires.

### At the build gate: pass checks

The skill fills four rows from what is already agreed:

- **Solved:** the target, read as How it is measured says, on the Result read date.
- **In use:** the Problem Brief's In use item.
- **Owned:** the written acknowledgement from the people who will run it.
- **Affordable:** the running cost under the ceiling.

Ask the builder only:

- For Solved and In use: where will the reading come from, and what does the build have to record for it to exist?
- For each guardrail and each protection the data constraint needs (one **Must not happen** row each): how would we show it can't happen? It needs a check that could fail, such as sending something unapproved and seeing it refused.
- Who confirms each one, where it isn't the Problem Lead.

Deadlines follow the gates: Owned, Affordable and every Must not happen pass before the old way stops. Solved and In use are read on the Result read date, and the Outcome Brief reports them.

**Each check's Result** reads "Not yet run" until someone runs it, then "Passed, <who confirmed>, <date>" or "Failed, <what happened>" (Matt, 30 Nov 2026). Only the person named to confirm a check can record it as passed. Nobody writes "Passed" for a check that wasn't run.

Before sending anything at the gate, run a misreading review of what the builder wrote in the pass checks: a reviewer with no access to this conversation (a fresh sub-agent where your tool has them; otherwise reread only the page) argues how the builder and the person confirming could reasonably disagree about whether each passed. Show the builder each supported finding and ask for the measurable version; don't write it for them.

When something is ready for Volta, post it to the discussion. Where there is no shared discussion yet, give the builder the message to send to the Volta owner.

## Review (Volta)

Volta-only: needs Volta's systems (the Artifact tool, context maps, `/log`, `/problem-risks`); builders skip this mode.

1. Read the page, the Problem Brief and the discussion since the last version. **Apply the builder's input:** write each settled item onto the page (a proposed row as "Proposed", a result into its row, a rewrite of the approach), noting the discussion entry it came from. Results, facts and access statuses need no decision; proposed rows, constraints and design changes go through the steps below.
2. **Compare privately.** Set the builder's rough total and estimate to complete against Volta's own budget for this problem, from Volta's record. Tell only the Volta owner. Never write the budget on the page or in anything the builder sees.
3. **For a proposed row,** check it against the guiding principles: does it lower a named risk or move the target, is there a cheaper row first, and for a further finding-out row, does the answer change anything? Show the cap beside what the problem costs a year and the running total spent finding out. If the Volta owner already announced a decision that fails a principle (such as "approve the dashboard"), show them the check and ask before carrying it out. They may still approve it (Matt, 30 Nov 2026): show which principle it breaks, its cost and its effect on the figures, then record it as "<who>, <date>, <version>, against principle: <their reason>", so the ledger shows a deliberate exception. Then the Volta owner decides one of:
   - **Approve** with a cap, which may be lower than the quote. Record who, when and the page version, and bump the version.
   - **More finding out first,** naming what matters most.
   - **Change the design.**
   - **Stop:** it isn't worth solving this way.
   - **Decline** it, recording "Declined" and the reason on the row.
   If the builder's total is too high, send it back asking for a smaller way, naming what matters most and never naming the budget. The request goes under Waiting on, with the builder, and in the discussion.
4. **After each result,** ask the Volta owner whether the Value or Viability rating has moved, given what's on the page. It is a judgement, not new writing.
5. **For a proposed constraint or design change,** approve or decline it. After Approved to build, a design or constraint change flags only the delivery rows it affects; they show under Waiting on until re-approved.
6. **Against the hypothesis:** check whether the approach departs from the Problem Brief's hypothesis. If it does, write that in the line, and update the Problem Brief through `/problem-brief`, so the customer isn't surprised later.
7. **At the build gate,** check every gate condition. Run the misreading review again with a fresh reviewer rather than trusting the builder's pass. Then add the "Approved to build" line to the ledger, set the status, make it 1.0, and offer to fill the Problem Brief's first-quarter table from the plan.
8. Apply Volta branding, publish to the same link, save it to Sync (see **Save to Sync**), and record the decision with `/log`. Give the builder a copy they can open. Hand back the decision, the Sync result as **Save to Sync** words it, what stands between the brief and its next gate, and one next step. After the build gate, that step is `/scope` on the first build row, linking the brief.

## Update

1. Read the current page and the Problem Brief: with the Artifact tool if you have Volta's systems and they are claude.ai links, otherwise from the files or links the user points to. Then read the discussion since the last version and apply the input, as Review step 1 says. **If someone sends an edited copy of the page instead, it is input, not the page:** compare it with Volta's published page. Anything Volta approved that their copy changes (a cap, a constraint, the approved design) stays as approved, and the difference becomes a proposal: a new row for extra effort, a proposed constraint, or a proposed design change under Waiting on. Tell the Volta owner what was changed and how you recorded it.
2. Apply sourced changes. These need no approval: results, links, access statuses, a customer's written acceptance, a reading. Changes to approved figures, constraints or the design go through Review.
3. **If the Problem Brief's target block moved,** copy the new block, update the Solved pass check to match, add "show how the approach reaches the new target" under Waiting on with the builder, and list in the hand-back any approved rows quoted against the old target. A gate already approved stands unless the Volta owner reopens it. If the Problem Brief is no longer confirmed, the brief can't pass a gate until it is.
4. **A change of builder** is a ledger row: what it's for "Hand-over from <old> to <new>", its Approved cell "Recorded, <Volta owner>, <date>", no quote and no version bump. Give the new builder a copy they can open, with the Problem Brief.
5. **A design change after the build gate** stays a proposal under Waiting on until Review approves it; the approach keeps the approved design until then. A change that would loosen a Must not happen (such as moving data somewhere it was promised it wouldn't go) needs the customer person who set it to agree in writing first, as at the Live gate.
6. **The status moves to Building** when the first build row starts, and to Live when the Live gate is approved. Neither bumps the version on its own.
7. Rebuild Waiting on, the Evidence table and the figures. Add a change log row only for changes the ledger doesn't show (the design, the constraints, the target, the people), with whose input it came from and the discussion entry. Run the check, apply branding, and publish to the same link, then save it to Sync (see **Save to Sync**); or save the file locally if you don't have Volta's systems. Hand back what changed, the Sync result when there is one, what is now waiting on whom, and one next step.

## Save to Sync

Volta-only: runs only when you have Volta's systems, so it never runs in Guide mode, and a builder running this skill without them sees no save step and no message about it. Volta Sync is where the project's builders read the brief: they can't open the private claude.ai page, so each published version is saved to the project in Sync. It uses the Volta Sync connector's `list_projects`, `save_brief` and `remove_brief` tools.

**After every publish** (Set up, Review and Update), even when the version number didn't change:

1. **Find the Sync project.** Read it from the brief's row in the live pages table of `context-map.md`, where it is noted as `Sync project <id>`. If there is none, call `list_projects` with `include_all: true`, which lists every AI Lab project, including ones not yet in Sync. Ask the Volta owner which one this brief belongs to, in one question, suggesting the one whose name and company match, and wait for the answer. Write `Sync project <id>` into the row, or, when the project has no context map yet, give the id in the hand-back so it can be recorded with the project. The id goes only in Volta's own records, never on the page.
2. **Save the exact file you published,** after branding. Take its SHA-256 with `shasum -a 256 <file>`, then call `save_brief` with the project id, kind `solution`, the version exactly as printed on the page (such as `0.7` or `1.0`), the file's full contents unchanged as `html`, the SHA-256, and `changes`. Sync refuses a page that doesn't match its SHA-256, so never retype, trim or reformat it. Sync keeps every version saved, and saving a version again replaces only that version.
   - **`changes`** is the list of what changed since the version Sync last saved (the row's Sync note), one line per change, so the builder can see what is new: each change log row for the version you are saving, and for any version published since the one Sync last saved, in the row's own words without its version and date; then each Ledger row added or changed in those versions, as its number and what changed (such as "Row 3 approved: fixed price, done by 20 Mar" or "Row 2 result recorded: 38 orders read, 2 misread"). Send at most 30 lines of up to 300 characters each; shorten a longer line and combine lines if there are more. When you publish the same version again (a recorded result, a correction), send the whole list for that version, the new change included. When nothing belongs in the list, leave `changes` out, and Sync shows that no list was sent.
3. **On success,** write `Sync: saved <version> on <date>` into the row, replacing any earlier Sync note, and say in the hand-back: "Saved to Sync: <project>, Solution Brief <version>".
4. **On failure,** don't undo the publish, and don't change the row's Sync note. Say in the hand-back: "Not saved to Sync: <reason>. Sync still shows <the version in the row's Sync note, or "nothing" if the note says removed or there is none>." When no Sync connector is connected, the reason is "Sync connector not connected". When Sync refuses, give its reason in plain words (such as "the page didn't match its fingerprint", "the list of changes was too long" or "the connector sign-in has expired"). Offer to try again once the cause is fixed.

**Bringing in a brief already published.** When a Volta staff member asks to save the current brief to Sync without changing it (for example one published before Sync held briefs), read the published page with the Artifact tool's read action, write it unchanged to a file in the scratchpad, and run the steps above with the version printed on it, sending as `changes` the change log and Ledger lines for that printed version. Nothing on the page changes, so there is no new version or change log row.

**Removing a brief from Sync.** Only when a Volta staff member asks: call `remove_brief` with the project id and kind `solution`, then write `Sync: removed on <date>` into the row. The project's builders then see "Not in Sync yet". The claude.ai page is not touched.

## Build and check rules

- Keep the template's styling, sections and order exactly. Change only the placeholders, and delete the template comments. A section with nothing in it yet keeps its heading and its labelled rows, each holding a short note saying when it gets filled (such as "After the first finding-out row"). An empty table keeps its header and holds one row saying so. Add a row for each further guardrail or constraint.
- For gaps use `<span class="tbc">[short label]</span>`, or `TBD` for a person. Use the highlight only for something unknown: "Proposed", "Estimate", "Awaiting Dana" and "Assumed" are statuses, written as plain words. Put attributions in `<span class="said">(Mark, 21 Oct)</span>`.
- Use the date of the run for anything done in the run. An approval or acceptance given earlier keeps the date it was given.
- **An accepted risk needs a reason grounded in evidence or a stated trade-off,** written in its row. "It's fine" is not a reason.
- **Waiting on** lists, with what, who has it and since when: rows proposed and awaiting approval, Volta's requests to the builder, access requested and not granted, customer acceptances outstanding, constraints still assumed, and delivery rows flagged by a change.
- **Volta branding (Volta-only).** The template is deliberately plain. If you have Volta's systems, run `python3 "$OUTWORKOS_ROOT/skills/doc/scripts/apply_brand.py" <file>` after the page check passes and before you publish or hand over the file. Without Volta's systems, skip this: the plain page is the finished page.
- `bash scripts/check_brief.sh <file>` checks the structure, unfilled placeholders, the status and version, the approach's length, the four risks and their ratings, the ledger's approval column, the pass check rows, and the gate conditions it can see. It can't judge whether the reasoning holds up, so read the page too.

## What this skill never does

- Ends a run without the page.
- Lets anyone but Volta edit the page, or treats an edited copy as the page.
- Suggests the approach to a builder, or writes the builder's parts during Set up or Review.
- Writes Volta's budget or willingness to pay on the page, or tells the builder.
- Lets the builder rate Value or Viability, or lets Volta skip rating them.
- Edits an approved figure, or records an approval nobody gave.
- Hands the page to a builder, or approves a row, while the Problem Brief isn't at 1.0 with its confirmations current.
- Lets Volta waive a failed Must not happen check.
- Runs `/scope` or `/document` on a finding-out row, or lets anything from finding out go to production.
- Copies requirements, acceptance examples, technical design or the Problem Brief's text onto the page, beyond the target block.
- Fills a gap with a guess.
- Sends the page to the customer. It is internal.
- Puts the Sync project id on the page, or reports a Sync save that didn't happen.
