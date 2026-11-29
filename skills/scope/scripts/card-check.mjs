// card-check.mjs - check MCP App cards against the Assistant cards standard.
//
// A project's own tests call this with an MCP client connected to its server. For
// each show tool named, it calls the tool, reads the card the tool points to, and
// checks what a host would show and what the assistant would receive:
//
//   buttons       the inline card shows at most 2 buttons (Open counts)
//   navigation    no tabs, breadcrumbs or back button in the inline card
//   render        a card built by script was actually drawn (see `render`)
//   text-answer   a show tool's text answer (`content`) is not empty
//   answer-field  card data carries the same text in `structuredContent.answer`
//   click-only    each tool named click-only is visible to the card only
//   size          the whole result stays under 100,000 characters
//   secret        no signing link, invitation token, service key or JWT in what
//                 the assistant can see (`content`, `structuredContent`); hidden
//                 data (`_meta`) may hold a click token but never a service key
//   no-card       a tool named as a show tool exists and points to a card
//
// Standard: ../references/assistant-cards-standard.md (version 1.0).
// No dependencies. The HTML checks read markup with patterns, not a browser: pass
// `render(resourceHtml, result)` returning the inline card's HTML as the host would
// show it (for example your card's own render function, or the DOM's innerHTML after
// running it in jsdom or a browser). Without `render`, the resource HTML is checked
// as it is, which only works for cards that are not drawn by script; an undrawn
// script-built card is reported (`render`) rather than passed.
//
// Usage (vitest, node:test, jest):
//   import { assertCards } from ".../skills/scope/scripts/card-check.mjs";
//   await assertCards({ client, show: [{ tool: "show_status", arguments: { id: "ord_42" } }],
//                       clickOnly: ["sign_order"], render: (html, result) => ... });

export const MAX_BUTTONS = 2;
export const MAX_RESULT_CHARS = 100_000;

const DEFAULT_SECRETS = [
  { name: "service key (sb_secret_)", pattern: /sb_secret_[A-Za-z0-9_-]+/ },
  { name: "JWT (eyJ…)", pattern: /eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*/ },
  { name: "link carrying a token or signature", pattern: /[?&](?:token|invitation|invite|signature|sig)=[^\s&"'<>]+/i },
];
const SERVICE_KEY = DEFAULT_SECRETS[0];

function problem(tool, rule, detail) {
  return { tool, rule, detail };
}

function cardUri(tool) {
  const meta = tool?._meta ?? {};
  return meta.ui?.resourceUri ?? meta["ui/resourceUri"] ?? null;
}

function textOf(result) {
  return (result?.content ?? [])
    .filter((part) => part?.type === "text" && typeof part.text === "string")
    .map((part) => part.text)
    .join("\n");
}

function namedPatterns(extra) {
  return [...DEFAULT_SECRETS, ...(extra ?? []).map((pattern, index) => ({ name: `project pattern ${index + 1}`, pattern }))];
}

/** Tools list: every tool named click-only must be visible to the card only. */
export function checkTools(tools, { clickOnly = [] } = {}) {
  const problems = [];
  for (const name of clickOnly) {
    const tool = (tools ?? []).find((t) => t.name === name);
    const visibility = tool?._meta?.ui?.visibility;
    if (!tool) {
      problems.push(problem(name, "click-only", "is named click-only but the server does not list it"));
    } else if (!Array.isArray(visibility) || visibility.length !== 1 || visibility[0] !== "app") {
      problems.push(problem(name, "click-only", `is visible to the assistant: _meta.ui.visibility is ${JSON.stringify(visibility ?? null)}, not ["app"]`));
    }
  }
  return problems;
}

/** One show tool's result: complete text answer, matching answer field, size, secrets. */
export function checkResult(tool, result, { secretPatterns } = {}) {
  const problems = [];
  const text = textOf(result);
  if (!text.trim()) problems.push(problem(tool, "text-answer", "the text answer (content) is empty"));
  const answer = result?.structuredContent?.answer;
  if (result?.structuredContent !== undefined) {
    if (typeof answer !== "string") {
      problems.push(problem(tool, "answer-field", "card data has no top-level answer field holding the text answer"));
    } else if (answer.trim() !== text.trim()) {
      problems.push(problem(tool, "answer-field", `card data's answer (${answer.trim().length} characters) is not the same text as the text answer (${text.trim().length} characters)`));
    }
  }
  const size = JSON.stringify(result ?? {}).length;
  if (size > MAX_RESULT_CHARS) problems.push(problem(tool, "size", `the result is ${size} characters; keep it under ${MAX_RESULT_CHARS}`));
  const visible = JSON.stringify({ content: result?.content ?? [], structuredContent: result?.structuredContent ?? null });
  for (const { name, pattern } of namedPatterns(secretPatterns)) {
    pattern.lastIndex = 0;
    if (pattern.test(visible)) problems.push(problem(tool, "secret", `what the assistant can see contains a ${name}`));
  }
  if (SERVICE_KEY.pattern.test(JSON.stringify(result?._meta ?? {}))) {
    problems.push(problem(tool, "secret", `hidden data (_meta) contains a ${SERVICE_KEY.name}`));
  }
  return problems;
}

function visibleTags(html, tagPattern) {
  return (html.match(tagPattern) ?? []).filter(
    (tag) =>
      !/\shidden(?:[\s=>/]|$)/i.test(tag) &&
      !/aria-hidden\s*=\s*["']true/i.test(tag) &&
      !/style\s*=\s*["'][^"']*display\s*:\s*none/i.test(tag) &&
      !/class\s*=\s*["'](?:[^"']*\s)?hidden(?:\s[^"']*)?["']/i.test(tag),
  );
}

/** The inline card's HTML as the host shows it: buttons and navigation. Pass
 *  `{ drawn: true }` when the HTML is the card after its script ran. */
export function checkInlineHtml(tool, html, { drawn = false } = {}) {
  const problems = [];
  const source = String(html ?? "");
  const buttons =
    visibleTags(source, /<button\b[^>]*>/gi).length +
    visibleTags(source, /<(?!button\b)[a-z][\w-]*\b[^>]*\brole\s*=\s*["']button["'][^>]*>/gi).length +
    visibleTags(source, /<input\b[^>]*\btype\s*=\s*["']?(?:button|submit)\b[^>]*>/gi).length;
  if (buttons > MAX_BUTTONS) problems.push(problem(tool, "buttons", `the inline card shows ${buttons} buttons; at most ${MAX_BUTTONS}, Open included`));
  const navigation = [];
  if (/\brole\s*=\s*["']tab(?:list)?["']/i.test(source)) navigation.push("tabs");
  if (/aria-label\s*=\s*["'][^"']*breadcrumb/i.test(source) || /class\s*=\s*["'][^"']*breadcrumb/i.test(source)) navigation.push("breadcrumbs");
  if (/<(?:button|a)\b[^>]*>(?:\s|<[^>]*>|[‹←]|&lt;|&larr;)*Back(?:\s|<\/?span[^>]*>)*<\/(?:button|a)>/i.test(source) || /<(?:button|a)\b[^>]*aria-label\s*=\s*["']Back["']/i.test(source)) navigation.push("a back button");
  if (navigation.length) problems.push(problem(tool, "navigation", `the inline card has ${navigation.join(", ")}; no navigation inline`));
  if (!drawn && buttons === 0 && /<script\b/i.test(source)) {
    problems.push(problem(tool, "render", "the card is drawn by script and was checked undrawn; pass render() returning the inline card's HTML"));
  }
  return problems;
}

/** Load each named show tool's card the way a host would and run every check. */
export async function checkCards({ client, show = [], clickOnly = [], render, secretPatterns } = {}) {
  const listed = await client.listTools();
  const tools = listed?.tools ?? [];
  const problems = checkTools(tools, { clickOnly });
  for (const entry of show) {
    const name = entry.tool;
    const tool = tools.find((t) => t.name === name);
    const uri = cardUri(tool);
    if (!uri) {
      problems.push(problem(name, "no-card", tool ? "is named a show tool but points to no card (_meta.ui.resourceUri)" : "is named a show tool but the server does not list it"));
      continue;
    }
    const result = await client.callTool({ name, arguments: entry.arguments ?? {} });
    problems.push(...checkResult(name, result, { secretPatterns }));
    const resource = await client.readResource({ uri });
    const resourceHtml = (resource?.contents ?? [])
      .map((c) => (typeof c.text === "string" ? c.text : typeof c.blob === "string" ? Buffer.from(c.blob, "base64").toString("utf8") : ""))
      .join("");
    if (!resourceHtml.trim()) {
      problems.push(problem(name, "no-card", `its card (${uri}) returned no HTML`));
      continue;
    }
    const inline = render ? await render(resourceHtml, result, entry) : resourceHtml;
    problems.push(...checkInlineHtml(name, inline, { drawn: Boolean(render) }));
  }
  return { ok: problems.length === 0, problems };
}

/** checkCards, throwing one error that lists every problem. */
export async function assertCards(options) {
  const report = await checkCards(options);
  if (!report.ok) {
    const lines = report.problems.map((p) => `  ${p.tool} [${p.rule}] ${p.detail}`);
    throw new Error(`card check failed (${report.problems.length}):\n${lines.join("\n")}`);
  }
  return report;
}
