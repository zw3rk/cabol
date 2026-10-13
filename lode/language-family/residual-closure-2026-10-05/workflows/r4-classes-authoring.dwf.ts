// RESIDUAL-CLOSURE 2026-10-05 — R4 census-class authoring workflow.
// Provider law (goal §1): implementation workers = GLM-5.3-Flash via the
// run's subagent_model; reviews in a separate GLM-5.3 workflow after.
// Six census-class lanes (goal SS0.4 remaining classes) on the R3 X-R pattern.
// the six remaining SS0.4 census classes; parameterization giant closed at P3.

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
  /** "shipped" = every language's class outcome terminal (capability or named posture) with value-level evidence. */
  outcome: string;
  reportPath: string;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";

const LANES: LaneSpec[] = [
  { id: "R4CL", slug: "r4cl", mission: "list-traversal census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-CL.md" },
  { id: "R4MV", slug: "r4mv", mission: "mint-field-views census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-MV.md" },
  { id: "R4MO", slug: "r4mo", mission: "map-ops census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-MO.md" },
  { id: "R4RI", slug: "r4ri", mission: "reference-inputs census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-RI.md" },
  { id: "R4PI", slug: "r4pi", mission: "positional-io census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-PI.md" },
  { id: "R4BS", slug: "r4bs", mission: "bytestring census class (ship-or-record per language on the R3 pattern)", wo: "WO-R4C-BS.md" },
];

function worktreeOf(lane: LaneSpec): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${lane.slug}-res01`;
}

function promptFor(lane: LaneSpec): string {
  const wt = worktreeOf(lane);
  return [
    `You are the implementation worker for lane ${lane.id} (${lane.mission}) of the CABOL family residual-closure campaign, stage R4 census-class wave.`,
    ``,
    `Work exclusively inside your isolated worktree: ${wt} (branch family/${lane.slug}-res01, branched from the controller HEAD at dispatch (>= the R4-P0 merge; includes your work order) and direnv-allowed).`,
    `The controller repository at ${CTRL} is READ-ONLY for you (read for reference; never write there).`,
    ``,
    `Read first, in order, inside your worktree:`,
    `1. ${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws (build discipline, fixture pins — note the route baseline: all five locked fixtures PASS their routes at this base, additive-only, commits, report contract). The R1 terminal-state success law applies to capability rows only if your work order names rows.`,
    `2. ${CAMP}/work-orders/${lane.wo} — your work order: mission, the class census method, the ship-or-record law per language (reuse existing carriers; additive-only new surface; honest posture naming the missing form), the protection law, method constraints, ACL, definition of done.`,
    `3. The R1/R2 lane reports and register rows your WO names (its Ground truth list; sections/<lang>.md is controller-owned — propose, never edit).`,
    ``,
    `Discipline: root-cause first (quote the refusing code path file:line in your report); value-level tests for any lowered form (concrete-case semantics through the compiler, never structural smoke); located diagnostics for new refusals; serialized builds (DUNE_CACHE=enabled direnv exec . dune build -j 1; dune test -j 1); the full-suite failure-set gate vs ${CAMP}/base-test-failures.txt (18 signatures, no NEW, one rerun discriminates flakes — use --force, cached green runs mask breaks); the fixture pin check before and after (bytes AND five route exits unchanged); the language route sweep (0 REGRESS); small well-described commits (no attribution trailers, never push); the report at ${CAMP}/lanes/${lane.id}-REPORT.md committed on your branch with the REGISTER PROPOSAL (dispositions JSON committed per COMMON-LAWS; flips carry --verify-able route evidence + note refreshes).`,
    ``,
    `Honesty law: if the gate cannot close inside your ACL, a forced flip, an identity smuggle, a byte change to a frozen artifact, or a weakened gate never is. Expect an independent GLM-5.3 review of your diff.`,
    ``,
    `Return the LaneResult: lane "${lane.id}", status, commits (integer), outcome ("shipped" | "recorded-posture"), reportPath (absolute), summary, blockers.`,
  ].join("\n");
}

artifact.board("r4classes-lanes", {
  title: "census-class lanes",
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

phase("Verify the six census-class worktrees sit at the controller HEAD before dispatch");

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
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is not at the controller HEAD (lane ${head.stdout.trim().slice(0, 12)} vs controller ${base.stdout.trim().slice(0, 12)}) — fork the census-class worktrees from the current controller HEAD (which includes the R4 census-class work orders) before dispatching.`,
      lanes: [], verified: [], notCovered: ["no lanes were dispatched"],
    };
  }
  startHeads[lane.id] = head.stdout.trim();
}
const ctrlStatusBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

phase("Run the six census-class lanes in parallel");

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    report({ lane: lane.id, status: "working", summary: lane.mission, commits: 0, outcome: "" }, "r4classes-lanes");
    const result = await agent(`${lane.id} census-class lane worker`, {
      system:
        "You are an expert OCaml compiler engineer implementing one census-class lane in an isolated worktree. " +
        "You follow the work order and lane laws exactly, run the real builds and tests yourself (forced where caching masks results), " +
        "commit as you go, and report honestly — a recorded terminal posture for an unsanctionable form is acceptable finished work; " +
        "a silently-true policy, wrong-purpose acceptance, faked gate, or weakened assertion never is. If your instructions conflict or a check is impossible to pass, " +
        "escalate and say so rather than working around it.",
    }).ask<LaneResult>(promptFor(lane));
    const count = await world.run("git", [
      "-C", worktreeOf(lane), "rev-list", "--count", `${startHeads[lane.id]}..HEAD`,
    ]);
    const tip = await world.run("git", ["-C", worktreeOf(lane), "log", "--oneline", "-3"]);
    const laneCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    report(
      { lane: lane.id, status: result.status, summary: result.summary, commits: laneCommits, outcome: result.outcome },
      "r4classes-lanes",
    );
    return { result, laneCommits, tipEvidence: tip.stdout.trim() };
  }),
);

phase("Verify controller-repo integrity and publish the R4 census-class batch summary");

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
  "r4classes-summary",
  [
    `# R4 census-class authoring batch — ${done}/${LANES.length} lanes done`,
    "",
    ...outcomes.map(
      (o) => `- **${o.lane} — ${o.outcome || o.status}** (${o.commits} commits, branch ${o.branchVerified ? "verified" : "NOT verified"}): ${o.summary}` +
        (o.blockers ? ` — blockers: ${o.blockers}` : ""),
    ),
    "",
    `Per-lane reports: \`${CAMP}/lanes/\` on each branch. Reviews (GLM-5.3, fresh context) dispatch separately before any merge.`,
  ].join("\n"),
  { title: "R4 census-class authoring batch summary", description: "Six Flash census-class lanes: list traversal, mint-field views, map ops, reference inputs, positional I/O, bytestring.",
  },
);

return {
  conclusion:
    `R4 census-class authoring batch complete: ${done}/${LANES.length} lanes done — outcomes: ${outcomes.map((o) => `${o.lane}=${o.outcome || o.status}`).join(", ")}. ` +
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
