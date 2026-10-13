// RESIDUAL-CLOSURE R4 - P3 authoring workflow (CC-0238 recorded posture).
// One GLM-5.3-Flash worker; docs-only.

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
const WT = "/Users/angerman/Projects/zw3rk/cabol-r4p3-res01";

phase("Run the R4-P3 posture lane");

const ctrlDirtyBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const headBefore = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);
const anchor = headBefore.exitCode === 0 ? headBefore.stdout.trim() : "";
if (!anchor) {
  return { conclusion: "DISPATCH ABORTED: worktree rev-parse failed", lane: { status: "blocked", commits: 0, outcome: "", reportPath: "", summary: "", blockers: "rev-parse failed" }, verified: [], notCovered: ["lane not dispatched"] };
}

const result = await agent("R4-P3 posture lane worker", {
  system:
    "You are an expert corpus-documentation worker closing the CC-0238 higher-order-callback class to its terminal recorded posture. " +
    "The deliverable IS the posture record — ZERO compiler/test/artifact-byte changes; the goal law forbids inventing interpreter surfaces. " +
    "You run the docs-scope gates yourself (build, one sweep control, pins), commit plainly (no trailers, never push), and report honestly.",
}).ask<LaneResult>([
  "You are the implementation worker for lane R4-P3 (CC-0238 recorded posture) of the CABOL residual-closure campaign, stage R4 wave 3.",
  "Worktree: " + WT + " (branch family/r4p3-res01). The controller repo at " + CTRL + " is READ-ONLY for you.",
  "",
  "Read first:",
  "1. " + CAMP + "/work-orders/COMMON-LAWS.md (binding lane laws).",
  "2. " + CAMP + "/work-orders/WO-R4P3.md - your mission: derive the (b)-class rows per the dossier method, write per-unit re-derivation posture notes (why no locked surface can carry the callback shape; the closest sanctioned spelling per language with register citations; the honest unblocking condition), refresh the 3 karda recorded-gap notes via the dispositions JSON, ZERO surface changes.",
  "3. " + CAMP + "/R4-parameterization-design/DESIGN-REVIEW.md SS1 (the (b)-class method + the strict callback regex + the 17/9/8/13/18 expectation).",
  "",
  "Discipline: the diff must be LIMITATIONS.md/VERIFICATION.md/report/dispositions ONLY (verify zero artifact/src/test bytes before finishing); gates = DUNE_CACHE=enabled direnv exec . dune build -j 1 + one language sweep (0 REGRESS) + fixture pins unchanged; small plain commits; the report at " + CAMP + "/lanes/R4P3-REPORT.md with the derived class list + counts + the per-unit posture table.",
  "",
  "Return the LaneResult (status, commits, outcome 'recorded-posture', reportPath, summary, blockers).",
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", anchor + "..HEAD"]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
const ctrlDirtyAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlClean = ctrlDirtyBefore.exitCode === 0 && ctrlDirtyAfter.exitCode === 0 && ctrlDirtyBefore.stdout === ctrlDirtyAfter.stdout;

return {
  conclusion:
    "R4-P3 authoring " + result.status + ": " + result.summary + " Measured " + measured + " commit(s). Controller repo " + (ctrlClean ? "untouched" : "STATUS DRIFTED - inspect") + ". Next: GLM-5.3 review, then lane-merge.sh r4p3 r4.",
  lane: { ...result, commits: measured },
  verified: ["commit count measured from the dispatch-time anchor", "controller porcelain compared"],
  notCovered: ["independent review (dispatched separately)", "merge gates (controller)"],
};
