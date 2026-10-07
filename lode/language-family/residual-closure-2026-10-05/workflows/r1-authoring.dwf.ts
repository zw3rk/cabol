// RESIDUAL-CLOSURE 2026-10-05 — R1 authoring workflow (stage R1).
// Provider law (goal §1): implementation workers = GLM-5.3-Flash via the
// run's subagent_model; the controller (session GLM-5.3) merges serially;
// reviews run in a SEPARATE later workflow on GLM-5.3 (non-Flash).
// Twelve lanes over the 102 residual rows (class split verified by
// work-orders/gen-r1.py against goal §0.1), one agent per lane, disjoint
// worktrees/branches family/<slug>-res01.

interface LaneSpec {
  /** Display id, e.g. "K1" — also the report/dispositions stem. */
  id: string;
  /** Branch/worktree slug, e.g. "k1". */
  slug: string;
  /** One-line mission for the user-facing card. */
  mission: string;
  /** Work-order file under the campaign work-orders dir. */
  wo: string;
}

interface LaneResult {
  /** Lane id as dispatched, e.g. "K1". */
  lane: string;
  /** done = all rows terminal + report + dispositions committed; partial = some; blocked = ACL/design blocker. */
  status: "done" | "partial" | "blocked";
  /** Number of commits the lane left on its branch (measured, not claimed). */
  commits: number;
  /** Rows reported accepted / recorded-gap (worker's own tally; reviewer verifies). */
  acceptedRows: number;
  recordedGapRows: number;
  /** Absolute path of the lane report inside the worktree. */
  reportPath: string;
  /** 2-4 sentences: what shipped, what was recorded, what tests were added. */
  summary: string;
  /** Empty when none; otherwise the precise blocker or admitted limitation. */
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";
const REPORTS = `${CTRL}/${CAMP}/lanes`;

const LANES: LaneSpec[] = [
  { id: "K1", slug: "k1", mission: "karda module-shape residuals ×17 (E2832)", wo: "WO-K1.md" },
  { id: "K2", slug: "k2", mission: "karda list-traversal residuals ×14 (vector-empty)", wo: "WO-K2.md" },
  { id: "K3", slug: "k3", mission: "karda undeclared-type residuals ×13 (E2830)", wo: "WO-K3.md" },
  { id: "K4", slug: "k4", mission: "karda schema-field residuals ×9 (E2826)", wo: "WO-K4.md" },
  { id: "L1", slug: "l1", mission: "cardalog LC2 parse residuals ×14 (strict-< routing + arithmetic)", wo: "WO-L1.md" },
  { id: "L2A", slug: "l2a", mission: "cardalog aggregate relations ×4 (count/2, sum/3 on the check route)", wo: "WO-L2a.md" },
  { id: "L2B", slug: "l2b", mission: "cardalog mode-error residuals ×2 (E3009)", wo: "WO-L2b.md" },
  { id: "C1", slug: "c1", mission: "cabol unsupported-construct residuals ×13 (SYNTAX-ERROR)", wo: "WO-C1.md" },
  { id: "C2", slug: "c2", mission: "cabol level-family residuals ×10 (PARSE-041)", wo: "WO-C2.md" },
  { id: "CD", slug: "cd", mission: "cabol defect: uncaught int_of_string on 2^63-1 literal (CU-130)", wo: "WO-CD.md" },
  { id: "A1", slug: "a1", mission: "adabasic block-construct residuals ×3 (E2101)", wo: "WO-A1.md" },
  { id: "P1", slug: "p1", mission: "pascard residuals ×2 (E2001 + P5-E010)", wo: "WO-P1.md" },
];

function worktreeOf(lane: LaneSpec): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${lane.slug}-res01`;
}

function promptFor(lane: LaneSpec): string {
  const wt = worktreeOf(lane);
  return [
    `You are the implementation worker for lane ${lane.id} (${lane.mission}) of the CABOL family residual-closure campaign.`,
    ``,
    `Work exclusively inside your isolated worktree: ${wt} (branch family/${lane.slug}-res01, already created at the R0 baseline HEAD and direnv-allowed).`,
    `The controller repository at ${CTRL} is READ-ONLY for you (read for reference; never write there).`,
    ``,
    `Read first, in order, inside your worktree:`,
    `1. ${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws (terminal-state success law, amended protection law, ACL, build discipline, fixture pins, commits, report + dispositions contract).`,
    `2. ${CAMP}/work-orders/${lane.wo} — your work order: your row table, class guidance, exact ACL, definition of done.`,
    `3. The class cards and per-row source windows for your rows: lode/language-family/gap-closure-2026-10-03/residuals-report.html (worktree-root-relative; read your lane's class card(s) and every one of your rows' details first).`,
    `4. The style-guide register for your language: lode/language-family/corpus-translation-2026-09-17/sections/<lang>.md (controller-owned — propose, never edit).`,
    ``,
    `Then drive every one of your rows to a terminal state per the work order: 'accepted' (route exits 0 on the rewritten artifact, provenance noted) or 'recorded-gap' (note sharpened to name the exact blocking form). A refusal that is correct under the register is FINISHED work when its note names the law it enforces — never force a flip.`,
    ``,
    `Discipline: serialized builds (DUNE_CACHE=enabled direnv exec . dune build -j 1; dune test -j 1), value-level tests for any new surface, located diagnostics for new refusals, fixture pin check before and after, small well-described commits (no attribution trailers, never push), the report at ${CAMP}/lanes/${lane.id}-REPORT.md and the per-row dispositions at ${CAMP}/lanes/${lane.id}-dispositions.json, both committed on your branch.`,
    ``,
    `Honesty law: if you cannot land a deliverable inside your ACL, or a gate is impossible to pass, escalate/record it plainly in your report and return status "blocked" or "partial" with the precise blocker — never fake a test result or weaken an assertion. An independent GLM-5.3 review of your diff follows; a plainly recorded correct posture passes review, a forced flip or hidden limitation does not.`,
    ``,
    `Return the LaneResult: lane "${lane.id}", status, commits (integer), acceptedRows, recordedGapRows, reportPath (absolute), summary, blockers.`,
  ].join("\n");
}

artifact.board("r1-lanes", {
  title: "R1 residual lanes",
  key: "lane",
  status: "status",
  columns: ["working", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [
    { field: "summary", label: "Summary" },
    { field: "commits", label: "Commits" },
    { field: "acceptedRows", label: "Accepted rows" },
    { field: "recordedGapRows", label: "Recorded-gap rows" },
  ],
});

phase("Verify the twelve lane worktrees sit at the R0 baseline before dispatch");

// Anchor the evidence predicate per lane: dispatch-time HEAD + branch name +
// worktree cleanliness, so commit counts and the "workers only wrote inside
// their worktrees" claim are measured, not asserted.
const startHeads: Record<string, string> = {};
for (const lane of LANES) {
  const wt = worktreeOf(lane);
  const head = await world.run("git", ["-C", wt, "rev-parse", "HEAD"]);
  const branch = await world.run("git", ["-C", wt, "branch", "--show-current"]);
  const base = await world.run("git", ["-C", CTRL, "rev-parse", "HEAD"]);
  if (head.exitCode !== 0 || branch.stdout.trim() !== `family/${lane.slug}-res01`) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is missing, unreadable, or on the wrong branch (${branch.stdout.trim() || "detached"}).`,
      lanes: [],
      verified: [],
      notCovered: ["no lanes were dispatched"],
    };
  }
  if (base.exitCode !== 0) {
    return {
      conclusion: `Aborted before dispatch: could not read the controller HEAD (${base.stderr.trim().slice(0, 120)}).`,
      lanes: [],
      verified: [],
      notCovered: ["no lanes were dispatched"],
    };
  }
  if (head.stdout.trim() !== base.stdout.trim()) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is not at the controller HEAD (lane ${head.stdout.trim().slice(0, 12)} vs controller ${base.stdout.trim().slice(0, 12)}) — recreate worktrees from the R0 baseline commit before dispatching.`,
      lanes: [],
      verified: [],
      notCovered: ["no lanes were dispatched"],
    };
  }
  startHeads[lane.id] = head.stdout.trim();
}
const ctrlStatusBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

phase("Run the twelve residual lanes in parallel (102 rows to terminal states)");

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    report({ lane: lane.id, status: "working", summary: lane.mission, commits: 0, acceptedRows: 0, recordedGapRows: 0 }, "r1-lanes");
    const result = await agent(`${lane.id} residual lane worker`, {
      system:
        "You are an expert OCaml compiler and corpus engineer driving one residual-class lane to terminal states in an isolated worktree. " +
        "You follow the work order and lane laws exactly, run the real builds and tests yourself, commit as you go, and report honestly — " +
        "a correct refusal recorded with its law, or a blocker escalated plainly, is acceptable work; a forced acceptance, a faked test, " +
        "or a weakened assertion never is. If your instructions conflict or a check is impossible to pass, escalate and say so rather than working around it.",
    }).ask<LaneResult>(promptFor(lane));
    // Deterministic cross-check measured from the dispatch-time HEAD: count
    // exactly the commits this lane added, and read the branch tip back.
    const count = await world.run("git", [
      "-C", worktreeOf(lane), "rev-list", "--count", `${startHeads[lane.id]}..HEAD`,
    ]);
    const tip = await world.run("git", ["-C", worktreeOf(lane), "log", "--oneline", "-3"]);
    const laneCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    report(
      {
        lane: lane.id,
        status: result.status,
        summary: result.summary,
        commits: laneCommits,
        acceptedRows: result.acceptedRows,
        recordedGapRows: result.recordedGapRows,
        blockers: result.blockers,
      },
      "r1-lanes",
    );
    return { result, laneCommits, tipEvidence: tip.stdout.trim() };
  }),
);

phase("Verify controller-repo integrity and publish the R1 batch summary");

const ctrlStatusAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlUntouched =
  ctrlStatusBefore.exitCode === 0 &&
  ctrlStatusAfter.exitCode === 0 &&
  ctrlStatusBefore.stdout === ctrlStatusAfter.stdout;
const outcomes = settled.map((s, i) => {
  const spec = LANES[i];
  if (s.status === "fulfilled") {
    return {
      ...s.value.result,
      lane: spec.id,
      commits: s.value.laneCommits,
      branchVerified: s.value.laneCommits > 0,
    };
  }
  return {
    lane: spec.id,
    status: "blocked" as const,
    commits: 0,
    acceptedRows: 0,
    recordedGapRows: 0,
    reportPath: `${REPORTS}/${spec.id}-REPORT.md`,
    summary: "the worker session failed before returning a result",
    blockers: String(s.reason),
    branchVerified: false,
  };
});
const done = outcomes.filter((o) => o.status === "done").length;
const partial = outcomes.filter((o) => o.status === "partial").length;
const blocked = outcomes.filter((o) => o.status === "blocked").length;
const acceptedTotal = outcomes.reduce((n, o) => n + (o.acceptedRows || 0), 0);
const gapTotal = outcomes.reduce((n, o) => n + (o.recordedGapRows || 0), 0);

await artifact.markdown(
  "r1-summary",
  [
    `# R1 authoring batch — ${done} done, ${partial} partial, ${blocked} blocked of ${LANES.length} lanes`,
    "",
    `Worker-tallied row dispositions: ${acceptedTotal} accepted, ${gapTotal} recorded-gap (of 102; the independent review wave verifies both tallies and the artifacts before any merge).`,
    "",
    ...outcomes.map(
      (o) =>
        `- **${o.lane}** — ${o.status} (${o.commits} commits, ${o.acceptedRows} accepted / ${o.recordedGapRows} recorded-gap, branch ${o.branchVerified ? "verified" : "NOT verified"}): ${o.summary}` +
        (o.blockers ? ` — blockers: ${o.blockers}` : ""),
    ),
    "",
    `Per-lane reports + dispositions: \`${CAMP}/lanes/\` on each branch. Reviews (GLM-5.3, fresh context) dispatch separately before any merge; ledger flips are controller-scripted from the dispositions files at stage exit.`,
  ].join("\n"),
  {
    title: "R1 authoring batch summary",
    description: `${LANES.length} Flash implementation lanes driving the 102 residual rows to terminal states across the five languages.`,
    primary: true,
  },
);

return {
  conclusion:
    `R1 authoring batch complete: ${done}/${LANES.length} lanes done, ${partial} partial, ${blocked} blocked; workers tallied ${acceptedTotal} rows accepted and ${gapTotal} recorded-gap. ` +
    `All lane code sits on family/<slug>-res01 branches in their worktrees awaiting the independent review wave and controller merges. ` +
    `Controller repo ${ctrlUntouched ? "was untouched by workers (git status identical before and after)" : "STATUS CHANGED during the run — inspect before merging"}.`,
  lanes: outcomes,
  verified: [
    "each lane's worktree branch name and dispatch-time HEAD verified against the controller HEAD before dispatch",
    "each lane's commit count measured by git rev-list --count <dispatch-HEAD>..HEAD from the dispatch-time anchor",
    "controller-repo porcelain status compared before and after the batch",
  ],
  notCovered: [
    "independent review of the lane diffs (separate GLM-5.3 review workflow, dispatched by the controller)",
    "per-row verification of the accepted/recorded-gap tallies against the actual artifacts and route exits (review wave + merge gates)",
    "merge-time gates: full build, failure-set test gate, fixture pins, language-scoped sweep (controller, serial)",
    "coverage-ledger flips from the dispositions files (controller-scripted at stage exit)",
  ],
};
