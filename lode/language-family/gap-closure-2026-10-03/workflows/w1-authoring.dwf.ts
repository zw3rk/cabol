// GAP-CLOSURE 2026-10-03 — W1 authoring workflow (stage P0).
// Provider law (goal §1): implementation workers = GLM-5.3-Flash via
// subagent_model; the controller (session GLM-5.3) merges; reviews run in a
// SEPARATE later workflow on GLM-5.3 (non-Flash) — never in this run.
// Nine lanes, one agent per lane, disjoint worktrees (goal §2 W1 batch).

interface LaneSpec {
  /** Short lane id, e.g. "V-C". */
  id: string;
  /** Lowercase dir/branch segment, e.g. "vc". */
  slug: string;
  /** Style-guide section file for the lane's language, e.g. "pascard.md". */
  lang: string;
  /** One-line mission for the user-facing card. */
  mission: string;
  /** Work-order file name under the campaign work-orders dir. */
  wo: string;
}

interface LaneResult {
  /** Lane id as dispatched, e.g. "V-C". */
  lane: string;
  /** done = all work-order deliverables committed; partial = some; blocked = ACL/design blocker. */
  status: "done" | "partial" | "blocked";
  /** Number of commits the lane left on its branch. */
  commits: number;
  /** Absolute path of the lane report inside the worktree. */
  reportPath: string;
  /** 2-4 sentences: what forms shipped, what tests were added. */
  summary: string;
  /** Empty when none; otherwise the precise blocker or admitted limitation. */
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/gap-closure-2026-10-03";

const LANES: LaneSpec[] = [
  { id: "V-C", slug: "vc", lang: "cabol.md", mission: "cabol value/multi-asset CALL catalogue", wo: "WO-VC.md" },
  { id: "V-P", slug: "vp", lang: "pascard.md", mission: "pascard value/token predicates", wo: "WO-VP.md" },
  { id: "V-A", slug: "va", lang: "adabasic.md", mission: "adabasic value predicates", wo: "WO-VA.md" },
  { id: "V-K", slug: "vk", lang: "karda.md", mission: "karda checked value views", wo: "WO-VK.md" },
  { id: "V-L", slug: "vl", lang: "cardalog.md", mission: "cardalog value relations", wo: "WO-VL.md" },
  { id: "R-P", slug: "rp", lang: "pascard.md", mission: "pascard redeemer field binds", wo: "WO-RP.md" },
  { id: "R-A", slug: "ra", lang: "adabasic.md", mission: "adabasic SELECT CASE redeemer binds", wo: "WO-RA.md" },
  { id: "R-K", slug: "rk", lang: "karda.md", mission: "karda redeemer dispatch", wo: "WO-RK.md" },
  { id: "R-L", slug: "rl", lang: "cardalog.md", mission: "cardalog redeemer clause heads", wo: "WO-RL.md" },
];

function worktreeOf(lane: LaneSpec): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${lane.slug}-gap01`;
}

function promptFor(lane: LaneSpec): string {
  const wt = worktreeOf(lane);
  return [
    `You are the implementation worker for lane ${lane.id} (${lane.mission}) of the CABOL family gap-closure campaign.`,
    ``,
    `Work exclusively inside your isolated worktree: ${wt} (branch family/${lane.slug}-gap01, already created and direnv-allowed).`,
    `The controller repository at ${CTRL} is READ-ONLY for you (you may read it for reference; never write there).`,
    ``,
    `Read first, in order, inside your worktree:`,
    `1. ${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws (ACL, additive-only, build discipline, fixture pins, commits, report contract).`,
    `2. ${CAMP}/work-orders/${lane.wo} — your work order (mission, design constraints, ACL, exemplars, definition of done).`,
    `3. The style-guide register for your language: lode/language-family/corpus-translation-2026-09-17/sections/${lane.lang}.`,
    ``,
    `Then implement the lane to its definition of done: expert-grade OCaml work in your ACL paths, value-level tests (never structural smoke), located error diagnostics, additive-only grammar changes, serialized builds (direnv exec . dune build -j 1; dune test -j 1), the fixture pin check before and after, frequent well-described commits on your branch, and the lane report committed at ${CAMP}/lanes/${lane.id.replace("-", "")}-REPORT.md.`,
    ``,
    `Honesty law: if you cannot land a deliverable inside your ACL, or a gate is impossible to pass, say so plainly in your report and return status "blocked" or "partial" with the precise blocker — never fake a test result or weaken an assertion. Expect an independent GLM-5.3 review of your diff afterwards.`,
    ``,
    `Return the LaneResult: lane "${lane.id}", status, commits (integer), reportPath (absolute), summary, blockers.`,
  ].join("\n");
}

artifact.board("lanes", {
  title: "W1 lane board",
  key: "lane",
  status: "status",
  columns: ["working", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [
    { field: "summary", label: "Summary" },
    { field: "commits", label: "Commits" },
  ],
});

phase(`Dispatch the ${LANES.length} W1 implementation lanes in parallel (value algebra + redeemer binding)`);

// Anchor the evidence predicate: record each worktree's dispatch-time HEAD and
// the controller repo's status now, so commit counts and the "no worker wrote
// to the controller repo" claim are measured, not asserted.
const startHeads: Record<string, string> = {};
for (const lane of LANES) {
  const head = await world.run("git", ["-C", worktreeOf(lane), "rev-parse", "HEAD"]);
  if (head.exitCode !== 0) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is missing or unreadable.`,
      lanes: [],
      verified: [],
      notCovered: ["no lanes were dispatched"],
    };
  }
  startHeads[lane.id] = head.stdout.trim();
}
const ctrlStatusBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    report({ lane: lane.id, status: "working", summary: lane.mission, commits: 0 }, "lanes");
    const result = await agent(`${lane.id} lane worker`, {
      system:
        "You are an expert OCaml compiler engineer implementing one language-feature lane in an isolated worktree. " +
        "You follow the work order and lane laws exactly, run the real builds and tests yourself, commit as you go, " +
        "and report honestly — a blocker escalated plainly is acceptable work; a faked or weakened gate never is. " +
        "If your instructions conflict or a check is impossible to pass, escalate and say so rather than working around it.",
    }).ask<LaneResult>(promptFor(lane));
    // Deterministic cross-check measured from the dispatch-time HEAD: count
    // exactly the commits this lane added (an untouched branch counts 0), and
    // read back the branch tip as evidence.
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
        blockers: result.blockers,
      },
      "lanes",
    );
    return { result, laneCommits, tipEvidence: tip.stdout.trim() };
  }),
);

const outcomes = settled.map((s, i) => {
  const spec = LANES[i];
  const reportName = `${spec.id.replace("-", "")}-REPORT.md`;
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
    reportPath: `${worktreeOf(spec)}/${CAMP}/lanes/${reportName}`,
    summary: "the worker session failed before returning a result",
    blockers: String(s.reason),
    branchVerified: false,
  };
});

phase(`Verify controller-repo integrity and lane branches, then publish the batch summary`);

const ctrlStatusAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlUntouched =
  ctrlStatusBefore.exitCode === 0 &&
  ctrlStatusAfter.exitCode === 0 &&
  ctrlStatusBefore.stdout === ctrlStatusAfter.stdout;
const worktrees = await world.run("git", ["worktree", "list"]);
const done = outcomes.filter((o) => o.status === "done").length;
const partial = outcomes.filter((o) => o.status === "partial").length;
const blocked = outcomes.filter((o) => o.status === "blocked").length;

await artifact.markdown(
  "w1-summary",
  [
    `# W1 authoring batch — ${done} done, ${partial} partial, ${blocked} blocked of ${LANES.length} lanes`,
    "",
    ...outcomes.map(
      (o) =>
        `- **${o.lane}** — ${o.status} (${o.commits} commits, branch ${o.branchVerified ? "verified" : "NOT verified"}): ${o.summary}` +
        (o.blockers ? ` — blockers: ${o.blockers}` : ""),
    ),
    "",
    `Per-lane reports: \`${CAMP}/lanes/\` on each branch. Reviews (GLM-5.3, fresh context) are dispatched separately by the controller before any merge.`,
  ].join("\n"),
  {
    title: "W1 authoring batch summary",
    description: `${LANES.length} Flash implementation lanes: value/multi-asset access and redeemer payload binding across the five languages.`,
    primary: true,
  },
);

return {
  conclusion:
    `W1 authoring batch complete: ${done}/${LANES.length} lanes done, ${partial} partial, ${blocked} blocked. ` +
    `All lane code sits on family/<lane>-gap01 branches in their worktrees awaiting controller review-merge. ` +
    `Controller repo ${ctrlUntouched ? "was untouched by workers (git status identical before and after)" : "STATUS CHANGED during the run — inspect before merging"}.`,
  lanes: outcomes,
  verified: [
    `each lane's commit count measured by git rev-list --count <dispatch-HEAD>..HEAD from the dispatch-time anchor`,
    `controller-repo porcelain status compared before and after the batch`,
    `git worktree list exit ${worktrees.exitCode}`,
  ],
  notCovered: [
    "independent review of the lane diffs (separate GLM-5.3 review workflow, dispatched by the controller)",
    "merge-time gates: full build, dune test -j 1, fixture pins, language-scoped sweep delta (controller, serial)",
  ],
};
