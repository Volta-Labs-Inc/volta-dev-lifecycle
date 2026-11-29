# Assistant cards standard (MCP Apps)

**Version: 1.0** (approved 28 Nov 2026)

Every product that shows cards inside Claude or ChatGPT follows one pattern: a short card in the conversation, a full view for the whole job, the website where neither works, and a complete text answer for the assistant every time. This standard sets that pattern so the design, the plan and the build cannot drift apart.

This file is the copy the skills read. `/scope` and `/document` cite its version, and every contract with an "Assistant cards" section names the version it was planned against (`Standard: Assistant cards standard v1.0`). A new version of the standard is a new version of this file and a skill release.

## Rules at a glance

These rules use Claude's limits as the floor, because Claude is stricter than ChatGPT. A card that meets them works in both.

| Decision | The rule | Why |
|---|---|---|
| When a card appears | Only from a "show" tool the assistant calls when the person asks to see something | The assistant's own lookups stay plain text and never pop up a card |
| Card in the conversation | A summary: at most 4–5 facts, at most 2 buttons at the bottom, height fits the content, no scrolling inside | Claude cuts off taller cards; both hosts ask for this |
| Navigation in the card | None in the conversation: no tabs, no click-through, no back button, no breadcrumbs | Both hosts forbid it inline |
| The whole job | A full screen view, opened by the card's own button where the host offers it | Room for website parity: tabs, history, forms |
| Where there is no full view | The button opens the same page on the website instead | Nothing is ever missing, only one hop away |
| Typed input | In the chat box, never a text field in the inline card | Host rule; the assistant handles words |
| What the assistant receives | The complete text answer, always, in every result that carries a card | Some hosts pass only part of a result to the assistant |
| After a button press | The card tells the assistant what the person did | The conversation stays true to what happened |
| Click-only actions | Card-only tools the assistant cannot see or call, checked again on the server | Signing, deleting and similar acts stay the person's |
| Look | Host colours and type, a light and a dark theme, the product's brand colour only as an accent | Host rule; cards look native in each assistant |
| Toolkit | The official MCP Apps toolkit (`@modelcontextprotocol/ext-apps`), one version across a team's projects | One way of building, one set of fixes |
| Assistants without cards | Text answers plus links to the exact website page | Claude Code and other text-only assistants don't draw cards |
| Cards in a design | Any artboard, mockup or prototype that shows a card inside an assistant makes that card part of the product contract, with its own view spec | A card drawn but never written into the contract gets built unplanned |

## When a card appears

A card appears only when the person asks to see something. Each product keeps two kinds of tool:

- **Data tools** (for example `list_orders`) return text only. The assistant uses them for its own lookups and follow-ups.
- **Show tools** (for example `show_orders`, `show_order`) carry the card. Their description starts "Shows … to the person. Use only when they ask to see it." ChatGPT recommends this split.

One show tool per job, not per website page. A job is what the person came to do: see what's waiting, check one order, send one.

A show tool called again in the same conversation replaces the older card's live state (Claude's "supersede older instances" pattern), so two live copies never disagree.

## The two views

Every card has a short view in the conversation and, where the job needs more, a full view. The website is the fallback for both.

| | Card in the conversation | Full view | Website fallback |
|---|---|---|---|
| Purpose | Answer the question at a glance | Do the whole job, same as the website page | Same as the full view, one hop away |
| Content | 4–5 facts | Everything the website page shows | The website page itself |
| Buttons | 2 at most, at the bottom: one main action and Open | As many as the website page has | — |
| Navigation | None | Tabs, lists, back buttons, pagination allowed | — |
| Height | Fits content; never scrolls | Fills the panel; may scroll | — |
| Where it opens | Under the tool call in the chat | Claude: side panel or full screen on web and desktop; ChatGPT: full screen | The person's browser |
| How it opens | The show tool's result | The card's Open button, only where the host lists full screen as available | Open where full screen isn't available; links in text answers |

Lay the full view out by its container size, not by mode: Claude reports the side panel as "fullscreen", and it can be as narrow as 320px.

## What the assistant receives

The assistant must get the complete answer no matter which part of the result its host passes on. Hosts disagree about this.

- **Text answer (`content`):** complete, readable, with every fact and id the assistant needs for a follow-up. Never empty on a show tool.
- **Card data (`structuredContent`):** what the card draws, plus the same text answer in a top-level `answer` field. ChatGPT shows card data to its assistant, and Claude Code passes only card data when it is present.
- **Hidden data (`_meta`):** anything only the card may hold, such as a click token. Both hosts keep it from the assistant.
- **Size:** keep a result under 100,000 characters. Claude truncates text there and fails to load cards over about 150,000.
- **No secrets anywhere in a result:** no signing links, invitation tokens, service keys or private file addresses.

## How each assistant behaves

A card must be designed for all five places a person might meet it.

| Assistant | Draws cards | Full view | Gives the assistant | What the person gets |
|---|---|---|---|---|
| Claude web/desktop (chat) | Yes | Side panel or full screen (side panel only for some organizations) | Text answer; card data only if there is no text | Card, then Open for the full view |
| Claude mobile (iOS, Android) | Yes, full width, bordered | Full screen, with the chat box over the bottom | Same as above | Card; full view inside safe areas |
| ChatGPT | Yes, above the reply, under ChatGPT's own app name and logo | Full screen; also picture-in-picture | Text answer and card data | Card, no product logo inside |
| Claude Code, including the desktop Code tab | No ("calls the tool as text and doesn't render the UI") | No | Only card data when it is present, so the `answer` field is essential | Text, with links to the website |
| GrokBot and others | No | No | Text answer | Text, with links to the website |

Every new card is checked live in the first three, and its text in the last two, before it counts as done.

## Look and feel

Cards look like part of the assistant, with the product shown through accents, not a branded page.

- **Colours:** the host's colour tokens for background, text, borders and icons. The product's brand colour only for the main button, links and status accents. Background transparent in Claude.
- **Themes:** light and dark both, following the host; never a fixed light theme.
- **Type:** the host's font (Claude supplies its own; ChatGPT requires system fonts). Three sizes (heading, body, caption) and two weights.
- **Brand:** no product logo inside the card, because ChatGPT already shows the app name and logo above it. A short product label in the card header is fine.
- **Icons:** monochrome outlined; the connector's app icon is a 64–128px image under 10KB.
- **Loading:** a skeleton shaped like the final card, not a spinner.
- **Empty and error states:** one plain sentence saying what happened and what to do next, for example "Nothing is waiting on you." or "This couldn't load. Ask again in a moment."
- **Mobile:** full width, tap targets at least 44 by 44pt, no horizontal scrolling.
- **Accessibility:** WCAG AA contrast, real buttons and links, keyboard use, text alternatives for icons.

## Buttons, click-only actions and telling the assistant

Every button is either a normal action or a click-only action, and the view spec says which.

- **Normal actions** (send a new link, retry, hide): the card may call the product's tool directly. The person could also ask in words.
- **Click-only actions** (signing, declining, legal holds, deleting evidence, creating keys, and anything else the product contract names): only a card-only tool (`_meta.ui.visibility: ["app"]`) does them. The server also requires a short-lived token placed only in the card's hidden data, so an assistant that can see the tool still can't use it.
- **After any button:** the card updates the assistant's context in one line, such as "In the card, Sam sent Jane a new link." It does not post a chat message on the person's behalf; Claude asks before acting on card messages.
- **Confirmations** follow the product contract: a typed "yes" or a tick box where the contract asks for one, never both for the same act.

## The view spec every card needs

No card is built until it has a view spec, approved with the product contract. It is one table per card, filled in during `/scope` and cited by `/document`.

| Field | What to write |
|---|---|
| Card name and job | One line: what the person came to do |
| Show tool | Its name and the request that triggers it ("show me what's waiting") |
| Inline facts | The 4–5 facts, in order |
| Inline buttons | At most 2, each marked normal or click-only, with its label |
| Full view | What it holds, or "none" with the reason |
| Website fallback | The exact page Open goes to |
| Text answer | What the assistant receives, including ids for follow-ups |
| After each button | The one line the assistant is told |
| States | Loading, empty and error wording |
| Per assistant | Claude web/desktop, Claude mobile, ChatGPT, Claude Code, GrokBot: what each shows, using the table above |
| Departures | Any rule in this standard the card breaks, why, and who approved it |

The mockup is drawn at real sizes inside each host's frame: inline at chat width, the full view at 320px and at half a desktop chat. A picture of a whole website page inside a chat bubble is not a valid mockup.

## How a card is designed, previewed and proved

The same five steps apply in every project, and the skills enforce them.

**Cards found in a design become contract.** Whenever an artboard, mockup or prototype shows a card inside Claude, ChatGPT or another assistant, `/scope` must:

- list every such card by its artboard name in the contract's Assistant cards section, each with a view spec;
- record any card the design shows but the release leaves out as an explicit, approved deferral with a follow-up issue, never silence;
- refuse to mark the experience artifact approved while a drawn card has neither a view spec nor an approved deferral.

`/document` repeats the check against the same artifact: a card on the artboard with no proof row in the plan blocks the plan.

To make cards findable, every artboard that shows one is titled `Card · <name>` (for example `Card · Status`), and its full view `Card · <name> · full`. The skills list a design's artboards and treat every `Card ·` title as a card that needs a view spec.

1. **Scope:** `/scope` writes the view spec beside the product contract and checks each field against this standard. A departure is a named decision, not a silence.
2. **Prototype:** the approved mockup is a runnable card on sample data, opened in the official local test page (ext-apps `basic-host`) at real sizes, not only a static picture. The product owner approves the running card.
3. **Plan:** `/document` copies the view spec into the delivery contract and adds one proof row per assistant in the table above. "Deviations: none" is allowed only after comparing the plan with this standard.
4. **Build and check locally:** screenshots of each card in each mode from the local test page or the MCP Inspector's review mode, plus a test that the text answer is complete and the `answer` field matches it (the card check kit, `../scripts/card-check.mjs`).
5. **Prove live:** one live check in Claude web or desktop and in ChatGPT as a custom connector, and one read of what Claude Code's assistant actually receives. Recorded on the issue before the release counts as verified.

## Sources

All official pages, opened 28 Nov 2026.

- Claude MCP Apps: [getting started](https://claude.com/docs/connectors/building/mcp-apps/getting-started), [design guidelines](https://claude.com/docs/connectors/building/mcp-apps/design-guidelines), [display modes](https://claude.com/docs/connectors/building/mcp-apps/display-modes), [app tools](https://claude.com/docs/connectors/building/mcp-apps/app-tools), [sending messages](https://claude.com/docs/connectors/building/mcp-apps/send-messages), [superseding older instances](https://claude.com/docs/connectors/building/mcp-apps/instance-supersession), [troubleshooting](https://claude.com/docs/connectors/building/mcp-apps/troubleshooting)
- [Claude connector submission](https://claude.com/docs/connectors/building/submission.md)
- [MCP Apps specification (2026-01-26)](https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/2026-01-26/apps.mdx), [patterns guide](https://github.com/modelcontextprotocol/ext-apps/blob/main/docs/patterns.md), [testing MCP Apps (basic-host)](https://github.com/modelcontextprotocol/ext-apps/blob/main/docs/testing-mcp-apps.md)
- [MCP Inspector app review mode](https://github.com/modelcontextprotocol/inspector/blob/main/docs/mcp-app-review.md)
- [OpenAI UI guidelines](https://developers.openai.com/plugins/concepts/ui-guidelines)
- [Claude Figma kit for MCP Apps](https://www.figma.com/community/file/1597641111449594397/mcp-apps-for-claude), [OpenAI Figma library](https://www.figma.com/community/file/1625636989296445101)
