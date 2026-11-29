// Tests for card-check.mjs. Run: node --test skills/scope/scripts/card-check.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { checkTools, checkResult, checkInlineHtml, checkCards, assertCards } from "./card-check.mjs";

const UI = "ui://demo/status.html";
const showTool = { name: "show_status", description: "Shows an order's status to the person. Use only when they ask to see it.", _meta: { ui: { resourceUri: UI } } };
const dataTool = { name: "list_orders", description: "Lists orders." };
const clickTool = { name: "sign_order", description: "Signs.", _meta: { ui: { visibility: ["app"] } } };
const TEXT = "Order 42 is waiting for Jane. Id: ord_42.";
const goodResult = { content: [{ type: "text", text: TEXT }], structuredContent: { answer: TEXT, status: "waiting" } };
const goodHtml = `<div class="card"><h2>Order 42</h2><p>Waiting for Jane</p>
  <footer><button type="button">Send a new link</button><button type="button">Open</button></footer></div>`;

const rules = (problems) => problems.map((p) => p.rule).sort();

function fakeClient({ tools = [showTool, dataTool, clickTool], result = goodResult, html = goodHtml } = {}) {
  return {
    listTools: async () => ({ tools }),
    callTool: async () => result,
    readResource: async ({ uri }) => ({ contents: [{ uri, mimeType: "text/html;profile=mcp-app", text: html }] }),
  };
}

test("a clean card passes every check", async () => {
  assert.deepEqual(checkTools([showTool, dataTool, clickTool], { clickOnly: ["sign_order"] }), []);
  assert.deepEqual(checkResult("show_status", goodResult), []);
  assert.deepEqual(checkInlineHtml("show_status", goodHtml), []);
  const report = await checkCards({ client: fakeClient(), show: [{ tool: "show_status" }], clickOnly: ["sign_order"] });
  assert.equal(report.ok, true, JSON.stringify(report.problems));
});

test("more than two inline buttons fails, counting Open and role=button", () => {
  const html = goodHtml.replace("</footer>", '<span role="button">Hide</span></footer>');
  const problems = checkInlineHtml("show_status", html);
  assert.deepEqual(rules(problems), ["buttons"]);
  assert.match(problems[0].detail, /3 buttons/);
  assert.deepEqual(checkInlineHtml("show_status", goodHtml.replace("</footer>", '<input type="submit" value="Go"></footer>')).map((p) => p.rule), ["buttons"]);
  assert.deepEqual(checkInlineHtml("show_status", goodHtml.replace("</footer>", "<button hidden>Later</button></footer>")), []);
});

test("tabs, breadcrumbs and back buttons fail as inline navigation", () => {
  for (const nav of ['<div role="tablist"><span role="tab">Sent</span></div>', '<nav aria-label="Breadcrumb">Home</nav>', '<ol class="breadcrumbs"></ol>', '<a href="#">‹ Back</a>']) {
    assert.deepEqual(rules(checkInlineHtml("show_status", `<div>${nav}</div>`)), ["navigation"], nav);
  }
});

test("a script-built card with no buttons is flagged as not drawn", () => {
  const html = '<div id="root"></div><script type="module">render()</script>';
  assert.deepEqual(rules(checkInlineHtml("show_status", html)), ["render"]);
});

test("an empty text answer or a different answer field fails", () => {
  assert.ok(rules(checkResult("show_status", { content: [], structuredContent: { answer: "" } })).includes("text-answer"));
  const short = { content: goodResult.content, structuredContent: { answer: "Order 42 is waiting." } };
  assert.deepEqual(rules(checkResult("show_status", short)), ["answer-field"]);
  const spaced = { content: goodResult.content, structuredContent: { answer: `  ${TEXT}\n` } };
  assert.deepEqual(checkResult("show_status", spaced), []);
  assert.deepEqual(rules(checkResult("show_status", { content: goodResult.content, structuredContent: { status: "x" } })), ["answer-field"]);
});

test("a click-only tool the assistant can see fails", () => {
  const visible = { ...clickTool, _meta: { ui: { visibility: ["model", "app"] } } };
  assert.deepEqual(rules(checkTools([visible], { clickOnly: ["sign_order"] })), ["click-only"]);
  assert.deepEqual(rules(checkTools([dataTool], { clickOnly: ["sign_order"] })), ["click-only"]);
});

test("a result over 100,000 characters fails", () => {
  const big = "x".repeat(100_001);
  assert.ok(rules(checkResult("show_status", { content: [{ type: "text", text: big }], structuredContent: { answer: big } })).includes("size"));
});

test("secrets in what the assistant can see fail, without echoing them", () => {
  const secrets = [
    "https://app.example.com/sign?token=abc123",
    "https://app.example.com/join?invitation=xyz",
    "key sb_secret_AbCdEf123",
    "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2ln",
  ];
  for (const secret of secrets) {
    const text = `Order 42. ${secret}`;
    const problems = checkResult("show_status", { content: [{ type: "text", text }], structuredContent: { answer: text } });
    assert.deepEqual(rules(problems).filter((r) => r === "secret").length > 0, true, secret);
    assert.ok(!JSON.stringify(problems).includes(secret), "secret echoed");
  }
  const hiddenToken = { ...goodResult, _meta: { clickToken: "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2ln" } };
  assert.deepEqual(checkResult("show_status", hiddenToken), []);
  const hiddenKey = { ...goodResult, _meta: { key: "sb_secret_AbC" } };
  assert.deepEqual(rules(checkResult("show_status", hiddenKey)), ["secret"]);
  const custom = { content: [{ type: "text", text: "see /sign/redeem/abc" }], structuredContent: { answer: "see /sign/redeem/abc" } };
  assert.deepEqual(rules(checkResult("show_status", custom, { secretPatterns: [/\/sign\/redeem\//] })), ["secret"]);
});

test("AC-01: a crowded card with a shortened answer fails with both breaks, then passes once fixed", async () => {
  const crowded = goodHtml.replace("</footer>", "<button>Hide</button></footer>");
  const shortened = { content: goodResult.content, structuredContent: { answer: "Order 42." } };
  const bad = await checkCards({ client: fakeClient({ html: crowded, result: shortened }), show: [{ tool: "show_status" }] });
  assert.equal(bad.ok, false);
  assert.deepEqual(rules(bad.problems), ["answer-field", "buttons"]);
  assert.ok(bad.problems.every((p) => p.tool === "show_status"));
  await assert.rejects(() => assertCards({ client: fakeClient({ html: crowded, result: shortened }), show: [{ tool: "show_status" }] }), /show_status.*buttons|buttons.*show_status/s);
  const good = await checkCards({ client: fakeClient(), show: [{ tool: "show_status" }] });
  assert.equal(good.ok, true);
});

test("the project's render draws the inline card from the resource and result", async () => {
  const render = (resourceHtml, result) => `<p>${result.structuredContent.status}</p><button>Open</button>`;
  const report = await checkCards({ client: fakeClient({ html: "<script>x()</script>" }), show: [{ tool: "show_status" }], render });
  assert.equal(report.ok, true, JSON.stringify(report.problems));
});

test("a show entry naming a tool with no card, or a missing tool, fails", async () => {
  const report = await checkCards({ client: fakeClient(), show: [{ tool: "list_orders" }, { tool: "nope" }] });
  assert.deepEqual(rules(report.problems), ["no-card", "no-card"]);
});

test("review fixes: a drawn card with a script tag and no buttons is fine; undrawn script cards are flagged only without render", async () => {
  const drawnNoButtons = "<p>Nothing is waiting on you.</p><script>boot()</script>";
  assert.deepEqual(checkInlineHtml("show_status", drawnNoButtons, { drawn: true }), []);
  const render = () => drawnNoButtons;
  const report = await checkCards({ client: fakeClient(), show: [{ tool: "show_status" }], render });
  assert.equal(report.ok, true, JSON.stringify(report.problems));
});

test("review fixes: an empty or blob-only resource is decoded or reported, never silently passed", async () => {
  const blobHtml = goodHtml.replace("</footer>", "<button>Hide</button></footer>");
  const blobClient = { ...fakeClient(), readResource: async ({ uri }) => ({ contents: [{ uri, blob: Buffer.from(blobHtml).toString("base64") }] }) };
  assert.deepEqual(rules((await checkCards({ client: blobClient, show: [{ tool: "show_status" }] })).problems), ["buttons"]);
  const emptyClient = { ...fakeClient(), readResource: async () => ({ contents: [] }) };
  assert.deepEqual(rules((await checkCards({ client: emptyClient, show: [{ tool: "show_status" }] })).problems), ["no-card"]);
});

test("review fixes: Back is navigation only as the whole label", () => {
  assert.deepEqual(checkInlineHtml("show_status", "<button>Back up now</button>"), []);
  assert.deepEqual(rules(checkInlineHtml("show_status", "<button><span>←</span> Back</button>")), ["navigation"]);
});

test("review fixes: buttons hidden by style or class are not counted", () => {
  const html = goodHtml.replace("</footer>", '<button style="display: none">A</button><button class="x hidden">B</button></footer>');
  assert.deepEqual(checkInlineHtml("show_status", html), []);
});

test("review fixes: a global project pattern gives the same answer every time", () => {
  const text = "see /sign/redeem/abc";
  const result = { content: [{ type: "text", text }], structuredContent: { answer: text } };
  const pattern = /\/sign\/redeem\//g;
  for (let i = 0; i < 3; i++) assert.deepEqual(rules(checkResult("show_status", result, { secretPatterns: [pattern] })), ["secret"]);
});
