// Copyright Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// SPDX-License-Identifier: Apache-2.0
//
// Runs the dashboard page's own script against a small stand-in for the DOM.
// It checks what the page builds from a state, and that a commit which
// arrives between two polls is highlighted. Run: node --test test_page.js
// With LANE_DASHBOARD_URL set, it also renders the live state of that server.
"use strict";
const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const html = fs.readFileSync(path.join(__dirname, "..", "..", "lane_dashboard", "index.html"), "utf8");
const script = html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>"));

class Node {
  constructor(tag) {
    this.tag = tag; this.children = []; this.attrs = {}; this.className = ""; this.textContent = ""; this.title = "";
    const props = {};
    this.style = {props, setProperty: (key, value) => { props[key] = value; }};
    const classes = new Set();
    this.classList = {add: (name) => classes.add(name), remove: (name) => classes.delete(name), has: (name) => classes.has(name)};
  }
  append(...nodes) { this.children.push(...nodes); }
  replaceChildren(...nodes) { this.children = [...nodes]; }
  setAttribute(key, value) { this.attrs[key] = String(value); }
  all(match, found = []) {
    for (const child of this.children) {
      if (!(child instanceof Node)) continue;
      if (match(child)) found.push(child);
      child.all(match, found);
    }
    return found;
  }
  text() { return this.textContent + this.children.map((child) => child instanceof Node ? child.text() : child.text).join(""); }
}

function page(states) {
  const byId = new Map();
  const document = {
    title: "",
    getElementById: (id) => { if (!byId.has(id)) byId.set(id, new Node("#" + id)); return byId.get(id); },
    createElement: (tag) => new Node(tag),
    createElementNS: (_ns, tag) => new Node(tag),
    createTextNode: (text) => ({text}),
    createDocumentFragment: () => new Node("fragment"),
  };
  let call = 0;
  const context = vm.createContext({
    document, Date, Math, Map, Set, Object, String, Error, console,
    setInterval: () => 0,
    fetch: async () => {
      const state = states[Math.min(call++, states.length - 1)];
      if (state instanceof Error) throw state;
      return {ok: true, json: async () => state};
    },
  });
  vm.runInContext(script, context);
  return {document, tick: () => vm.runInContext("tick()", context)};
}

const commit = (hash, time, subject) => ({hash, time, subject});
const lane = (name, base, commits, extra = {}) => ({
  name, slug: name.toLowerCase(), branch: "family/" + name.toLowerCase(), work_order: "WO.md", base, exists: true,
  commits, uncommitted: 2, session_running: true, activity: "running", position: 2,
  progress: {status: "IN PROGRESS", done: "M1.", in_work: "M2 lowering.", next: "M3.", raw: ""},
  loop: {round: 2, round_started: "2026-10-12 15:15:31", round_open: true, rounds_failed: 1, timeouts: 1, finished: false, stop_reason: null},
  milestones: [{id: "M1", title: "one", state: "done"}, {id: "M2", title: "two", state: "work"}, {id: "M3", title: "three", state: "todo"}],
  ...extra,
});
const state = (lanes) => ({
  title: "Test lanes", now: 2000, load: [1.5, 1.2, 1.0], cores: 10, sessions: 2,
  integration: {branch: "main", head: "i2", commits: [commit("i2", 1500, "integration two"), commit("i1", 1000, "integration one")]},
  lanes,
});

test("builds a card per lane and a row and a dot per commit", async () => {
  const lanes = [
    lane("Alpha", "i1", [commit("a2", 1800, "alpha two"), commit("a1", 1200, "alpha one")]),
    // The server gives a lane without a worktree an empty base.
    lane("Beta", "", [], {activity: "not started", exists: false, position: 0, loop: {round: null, timeouts: 0}}),
  ];
  const {document, tick} = page([state(lanes)]);
  await tick();
  assert.equal(document.title, "Test lanes");
  const cards = document.getElementById("cards").children;
  assert.equal(cards.length, 2);
  assert.equal(cards[0].all((node) => node.className.startsWith("step ")).length, 4);   // Setup + 3 milestones
  assert.match(cards[0].text(), /M2 of 3: two/);
  assert.match(cards[0].text(), /round 2/);
  assert.match(cards[0].text(), /provider timeout/);
  assert.match(cards[1].text(), /Not started/);

  const graph = document.getElementById("graph");
  const rows = graph.all((node) => node.className.startsWith("row"));
  assert.deepEqual(rows.map((row) => row.all((node) => node.className === "subject")[0].textContent),
                   ["alpha two", "integration two", "alpha one", "integration one"]);   // newest first
  const svg = graph.children[0];
  assert.equal(svg.all((node) => node.tag === "circle").length, 4);
  assert.equal(rows.filter((row) => row.className.includes("fresh")).length, 0);        // nothing is new on the first poll
  // integration line, Alpha's line with its fork to i1, and Alpha's dashed "running" stub
  assert.equal(svg.all((node) => node.tag === "path").length, 3);
  assert.match(svg.all((node) => node.tag === "path")[1].attrs.d, / C/);
  assert.match(document.getElementById("totals").textContent, /1 of 2 lanes running/);
});

test("moves the stripes of the open milestone only while a session runs", async () => {
  const lanes = [lane("Alpha", "i1", []), lane("Beta", "i1", [], {activity: "ready", session_running: false})];
  const {document, tick} = page([state(lanes)]);
  await tick();
  const steps = (card) => card.all((node) => node.className.startsWith("step ")).map((node) => node.className);
  const cards = document.getElementById("cards").children;
  assert.deepEqual(steps(cards[0]), ["step done", "step done", "step work", "step todo"]);
  assert.deepEqual(steps(cards[1]), ["step done", "step done", "step open", "step todo"]);
  assert.match(cards[0].text(), /M2 of 3: two/);
  assert.match(cards[1].text(), /M2 of 3, open: two/);
});

test("draws the fork of a lane that has no commit yet", async () => {
  const {document, tick} = page([state([lane("Gamma", "i2", [], {activity: "between rounds", position: 0})])]);
  await tick();
  const paths = document.getElementById("graph").children[0].all((node) => node.tag === "path");
  assert.equal(paths.length, 2);                      // the integration line and Gamma's fork from i2
  assert.match(paths[1].attrs.d, / C/);
  assert.match(document.getElementById("cards").children[0].text(), /Setup: reading and baseline/);
});

test("shows the controller's phase and review note", async () => {
  const reviewed = lane("Alpha", "i1", [commit("a1", 1200, "alpha one")], {activity: "fix-up", review: "Two defects; fix-up runs."});
  const {document, tick} = page([state([reviewed])]);
  await tick();
  const card = document.getElementById("cards").children[0];
  assert.match(card.text(), /Review.*Two defects; fix-up runs\./);
  assert.equal(card.all((node) => node.className === "pill fix-up").length, 1);
});

test("highlights a commit that arrives between two polls", async () => {
  const before = [lane("Alpha", "i1", [commit("a1", 1200, "alpha one")])];
  const after = [lane("Alpha", "i1", [commit("a2", 1900, "alpha two"), commit("a1", 1200, "alpha one")])];
  const {document, tick} = page([state(before), state(after)]);
  await tick();
  await tick();
  const graph = document.getElementById("graph");
  const fresh = graph.all((node) => node.className.startsWith("row") && node.className.includes("fresh"));
  assert.deepEqual(fresh.map((row) => row.all((node) => node.className === "subject")[0].textContent), ["alpha two"]);
  assert.equal(graph.children[0].all((node) => node.attrs.class === "ring").length, 1);
});

test("says so when the server is gone, and keeps the last picture", async () => {
  const {document, tick} = page([state([lane("Alpha", "i1", [commit("a1", 1200, "alpha one")])]), new Error("down")]);
  await tick();
  await tick();
  assert.match(document.getElementById("live-text").textContent, /server not reachable · last update/);
  assert.ok(document.getElementById("live").classList.has("off"));
  assert.equal(document.getElementById("cards").children.length, 1);
});

test("renders the live state of a running server", {skip: !process.env.LANE_DASHBOARD_URL}, async () => {
  const live = await (await fetch(process.env.LANE_DASHBOARD_URL + "api/state")).json();
  const {document, tick} = page([live]);
  await tick();
  assert.equal(document.getElementById("cards").children.length, live.lanes.length);
  const commits = live.integration.commits.length + live.lanes.reduce((sum, item) => sum + item.commits.length, 0);
  assert.equal(document.getElementById("graph").all((node) => node.className.startsWith("row")).length, commits);
  assert.doesNotMatch(document.getElementById("live-text").textContent, /not reachable/);
});
