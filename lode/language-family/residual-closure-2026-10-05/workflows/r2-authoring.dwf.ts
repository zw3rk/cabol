// RESIDUAL-CLOSURE 2026-10-05 — R2 authoring workflow (stage R2 lowering).
// Provider law (goal §1): implementation workers = GLM-5.3-Flash via the
// run's subagent_model; reviews in a separate GLM-5.3 workflow after.
// Three capability lanes (goal §0.2), one agent per lane, disjoint
// worktrees/branches family/<slug>-res01 forked from the R1-exit HEAD.

interface LaneSpec {
  /** Display id — also the report stem. */
  id: string;
  slug: string;
  mission: string;
  wo: string;
}

interface LaneResult {
  lane: string;
  status: "done" | "partial" | "blocked";
  commits: number;
  /** "shipped" = the lowering landed; "recorded-with-design" = R10-lesson posture; "recorded-gap" otherwise. */
  outcome: string;
  reportPath: string;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";

const LANES: LaneSpec[] = [
  { id: "CL", slug: "cl", mission: "cardalog locked-module compile (CLOG-LOCKED-ROUTE)", wo: "WO-R2-CL.md" },
  { id: "CO", slug: "co", mission: "cabol IS [NOT] OMITTED lowering (CBL-33 boundary (a))", wo: "WO-R2-CO.md" },
  { id: "AD", slug: "ad", mission: "adabasic initialized DIM compile gate (ABAS-E2279)", wo: "WO-R2-AD.md" },
];

function worktreeOf(lane: LaneSpec): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${lane.slug}-res01`;
}

function promptFor(lane: LaneSpec): string {
  const wt = worktreeOf(lane);
  return [
    `You are the implementation worker for lane ${lane.id} (${lane.mission}) of the CABOL family residual-closure campaign, stage R2 (lowering gates).`,
    ``,
    `Work exclusively inside your isolated worktree: ${wt} (branch family/${lane.slug}-res01, created at the R1-exit HEAD and direnv-allowed).`,
    `The controller repository at ${CTRL} is READ-ONLY for you (read for reference; never write there).`,
    ``,
    `Read first, in order, inside your worktree:`,
    `1. ${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws (build discipline, fixture pins — note the route baseline: all five locked fixtures PASS their routes at this base, additive-only, commits, report contract). The R1 terminal-state success law applies to capability rows only if your work order names rows.`,
    `2. ${CAMP}/work-orders/${lane.wo} — your work order: mission, the retire-or-record-with-design law (R10 lesson: never patch around a lock), method constraints, ACL, definition of done.`,
    `3. The R1 lane reports your WO names for coordination (e.g. AD reads K3/A1 outcomes; CL reads L1/L2A) plus the register rows it cites (lode/language-family/corpus-translation-2026-09-17/sections/<lang>.md — controller-owned, propose never edit).`,
    ``,
    `Discipline: root-cause first (quote the refusing code path file:line in your report); value-level tests for any lowered form (concrete-case semantics through the compiler, never structural smoke); located diagnostics for new refusals; serialized builds (DUNE_CACHE=enabled direnv exec . dune build -j 1; dune test -j 1); the full-suite failure-set gate vs ${CAMP}/base-test-failures.txt (17 signatures, no NEW, one rerun discriminates flakes — use --force, cached green runs mask breaks); the fixture pin check before and after (bytes AND five route exits unchanged); the language route sweep (0 REGRESS); small well-described commits (no attribution trailers, never push); the report at ${CAMP}/lanes/${lane.id}-REPORT.md committed on your branch with the REGISTER PROPOSAL.`,
    ``,
    `Honesty law: if the gate cannot close inside your ACL, or the lock is structurally self-sealing (R10 class), record the design question plainly and return outcome "recorded-with-design" — that is finished work per the goal §0.2; a patched-around lock or a weakened gate never is. Expect an independent GLM-5.3 review of your diff.`,
    ``,
    `Return the LaneResult: lane "${lane.id}", status, commits (integer), outcome ("shipped" | "recorded-with-design" | "recorded-gap"), reportPath (absolute), summary, blockers.`,
  ].join("\n");
}

artifact.board("r2-lanes", {
  title: "R2 lowering lanes",
  key: "lane",
  status: "status",
  columns: ["working", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [
    { field: "summary", label: "Summary" },
    { field: "commits", label: "Commits" },
    { field: "outcome", label: "Outcome" },
  ],
});

phase("Verify the three R2 worktrees sit at the controller HEAD before dispatch");

const startHeads: Record<string, string> = {};
for (const lane of LANES) {
  const wt = worktreeOf(lane);
  const head = await world.run("git", ["-C", wt, "rev-parse", "HEAD"]);
  const branch = await world.run("git", ["-C", wt, "branch", "--show-current"]);
  const base = await world.run("git", ["-C", CTRL, "rev-parse", "HEAD"]);
  if (head.exitCode !== 0 || branch.stdout.trim() !== `family/${lane.slug}-res01`) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is missing, unreadable, or on the wrong branch (${branch.stdout.trim() || "detached"}).`,
      lanes: [], verified: [], notCovered: ["no lanes were dispatched"],
    };
  }
  if (base.exitCode !== 0) {
    return {
      conclusion: `Aborted before dispatch: could not read the controller HEAD (${base.stderr.trim().slice(0, 120)}).`,
      lanes: [], verified: [], notCovered: ["no lanes were dispatched"],
    };
  }
  if (head.stdout.trim() !== base.stdout.trim()) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is not at the controller HEAD (lane ${head.stdout.trim().slice(0, 12)} vs controller ${base.stdout.trim().slice(0, 12)}) — fork the R2 worktrees from the R1-exit commit before dispatching.`,
      lanes: [], verified: [], notCovered: ["no lanes were dispatched"],
    };
  }
  startHeads[lane.id] = head.stdout.trim();
}
const ctrlStatusBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

phase("Run the three lowering lanes in parallel");

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    report({ lane: lane.id, status: "working", summary: lane.mission, commits: 0, outcome: "" }, "r2-lanes");
    const result = await agent(`${lane.id} lowering lane worker`, {
      system:
        "You are an expert OCaml compiler engineer implementing one lowering lane in an isolated worktree. " +
        "You follow the work order and lane laws exactly, run the real builds and tests yourself (forced where caching masks results), " +
        "commit as you go, and report honestly — a recorded-with-design posture for a self-sealing lock is acceptable finished work; " +
        "a patched-around lock, faked gate, or weakened assertion never is. If your instructions conflict or a check is impossible to pass, " +
        "escalate and say so rather than working around it.",
    }).ask<LaneResult>(promptFor(lane));
    const count = await world.run("git", [
      "-C", worktreeOf(lane), "rev-list", "--count", `${startHeads[lane.id]}..HEAD`,
    ]);
    const tip = await world.run("git", ["-C", worktreeOf(lane), "log", "--oneline", "-3"]);
    const laneCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    report(
      { lane: lane.id, status: result.status, summary: result.summary, commits: laneCommits, outcome: result.outcome },
      "r2-lanes",
    );
    return { result, laneCommits, tipEvidence: tip.stdout.trim() };
  }),
);

phase("Verify controller-repo integrity and publish the R2 batch summary");

const ctrlStatusAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlUntouched =
  ctrlStatusBefore.exitCode === 0 &&
  ctrlStatusAfter.exitCode === 0 &&
  ctrlStatusBefore.stdout === ctrlStatusAfter.stdout;
const outcomes = settled.map((s, i) => {
  const spec = LANES[i];
  if (s.status === "fulfilled") {
    return { ...s.value.result, lane: spec.id, commits: s.value.laneCommits, branchVerified: s.value.laneCommits > 0 };
  }
  return {
    lane: spec.id, status: "blocked" as const, commits: 0, outcome: "",
    reportPath: `${CTRL}/${CAMP}/lanes/${spec.id}-REPORT.md`,
    summary: "the worker session failed before returning a result",
    blockers: String(s.reason), branchVerified: false,
  };
});
const done = outcomes.filter((o) => o.status === "done").length;

await artifact.markdown(
  "r2-summary",
  [
    `# R2 authoring batch — ${done}/${LANES.length} lanes done`,
    "",
    ...outcomes.map(
      (o) => `- **${o.lane} — ${o.outcome || o.status}** (${o.commits} commits, branch ${o.branchVerified ? "verified" : "NOT verified"}): ${o.summary}` +
        (o.blockers ? ` — blockers: ${o.blockers}` : ""),
    ),
    "",
    `Per-lane reports: \`${CAMP}/lanes/\` on each branch. Reviews (GLM-5.3, fresh context) dispatch separately before any merge.`,
  ].join("\n"),
  { title: "R2 authoring batch summary", description: "Three Flash lowering lanes: cardalog locked-module compile, cabol IS OMITTED lowering, adabasic initialized DIM.", primary: true },
);

return {
  conclusion:
    `R2 authoring batch complete: ${done}/${LANES.length} lanes done — outcomes: ${outcomes.map((o) => `${o.lane}=${o.outcome || o.status}`).join(", ")}. ` +
    `All lane code sits on family/<slug>-res01 branches awaiting the review wave and controller merges. ` +
    `Controller repo ${ctrlUntouched ? "was untouched by workers" : "STATUS CHANGED during the run — inspect before merging"}.`,
  lanes: outcomes,
  verified: [
    "each lane's worktree branch name and dispatch-time HEAD verified against the controller HEAD before dispatch",
    "each lane's commit count measured by git rev-list --count <dispatch-HEAD>..HEAD",
    "controller-repo porcelain status compared before and after the batch",
  ],
  notCovered: [
    "independent review of the lane diffs (separate GLM-5.3 review workflow)",
    "merge-time gates (controller, serial)",
  ],
};
