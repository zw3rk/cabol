// RESIDUAL-CLOSURE R4 — P0 authoring workflow (parameterization substrate core).
// One GLM-5.3-Flash worker; subagent_model = Flash per the provider law.

interface LaneResult {
  status: "done" | "partial" | "blocked";
  commits: number;
  outcome: string;
  reportPath: string;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";
const WT = "/Users/angerman/Projects/zw3rk/cabol-r4p0-res01";

phase("Run the R4-P0 substrate lane");

const headBefore = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);
const anchor = headBefore.exitCode === 0 ? headBefore.stdout.trim() : "";
if (!anchor) {
  return { conclusion: "DISPATCH ABORTED: worktree rev-parse failed", lane: { status: "blocked", commits: 0, outcome: "", reportPath: "", summary: "no dispatch-time anchor", blockers: "rev-parse failed" }, verified: [], notCovered: ["lane not dispatched"] };
}
const ctrlDirtyBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

const result = await agent("R4-P0 substrate lane worker", {
  system:
    "You are an expert OCaml substrate engineer implementing the design-reviewed parameterization core in an isolated worktree. " +
    "The design dossier is BINDING — implement its recommendation, not your own alternative. You run the real gates yourself " +
    "(forced where caching masks), commit plainly (no trailers, never push), and report honestly; a design conflict or an " +
    "impossible gate is escalated, never worked around.",
}).ask<LaneResult>([
  `You are the implementation worker for lane R4-P0 (parameterization substrate core) of the CABOL residual-closure campaign.`,
  `Worktree: ${WT} (branch family/r4p0-res01). The controller repo at ${CTRL} is READ-ONLY for you.`,
  ``,
  `Read first, in order:`,
  `1. ${CAMP}/R4-parameterization-design/DESIGN-REVIEW.md — BINDING (its §4 P0 checklist is your definition of done's backbone).`,
  `2. ${CAMP}/work-orders/COMMON-LAWS.md — lane laws.`,
  `3. ${CAMP}/work-orders/WO-R4-P0.md — your mission (compile-time parameter application from a deployment sidecar; hash-after-apply; FAM-2 wall; the sidecar-through-compile seam — the standalone apply-over-saved-.uplc verb is a recorded non-goal per the dossier §4 item 5), method constraints, ACL, definition of done.`,
  ``,
  `Discipline: serialized builds (DUNE_CACHE=enabled, -j 1); the full-suite failure-set gate --force vs ${CAMP}/base-test-failures.txt (17 signatures, 0 NEW, one rerun discriminates the known flake classes); value-level tests through the real pipeline (multi-param programs, arity mismatches located, determinism goldens, envelope contents); additive-only (existing routes byte-stable); one language's route sweep as a control (0 REGRESS); fixture pins + five locked route exits unchanged; small plain commits; the report at ${CAMP}/lanes/R4P0-REPORT.md with the dossier checklist satisfied item by item + the substrate-side REGISTER PROPOSAL.`,
  ``,
  `Return the LaneResult (status, commits, outcome "shipped"|"recorded-with-design", reportPath, summary, blockers).`,
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${anchor}..HEAD`]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
const ctrlDirtyAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlClean = ctrlDirtyBefore.exitCode === 0 && ctrlDirtyAfter.exitCode === 0 && ctrlDirtyBefore.stdout === ctrlDirtyAfter.stdout;

return {
  conclusion:
    `R4-P0 authoring ${result.status}: ${result.summary} Measured ${measured} commit(s) on family/r4p0-res01. ` +
    `Next: GLM-5.3 review (fresh context), then lane-merge.sh r4p0 r4. Controller repo ${ctrlClean ? "untouched by the worker" : "STATUS DRIFTED — inspect before merging"}.`,
  lane: { ...result, commits: measured },
  verified: ["commit count measured by git rev-list --count <dispatch-HEAD>..HEAD"],
  notCovered: ["independent review (dispatched separately)", "merge gates (controller)"],
};
