// RESIDUAL-CLOSURE R4 - R4P1C fix round (after round-1 REVISE).
// One GLM-5.3-Flash worker; subagent_model = Flash per the provider law.

interface FixResult {
  status: "done" | "blocked";
  commits: number;
  summary: string;
  blockers: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-r4p1c-res01";

phase("Apply the R4P1C round-1 dossier fixes in the lane worktree");

const headBefore = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);
const anchor = headBefore.exitCode === 0 ? headBefore.stdout.trim() : "";
if (!anchor) {
  return { conclusion: "DISPATCH ABORTED: worktree rev-parse failed", fix: { status: "blocked", commits: 0, summary: "", blockers: "rev-parse failed" }, verified: [], notCovered: ["lane not dispatched"] };
}

const result = await agent("R4P1C fix worker", {
  system:
    "You are an expert OCaml engineer applying a senior reviewer's fix findings in an isolated worktree. " +
    "You fix exactly what the dossier names, run the real gates yourself (forced where caching masks), " +
    "commit plainly (no trailers, never push), and report honestly.",
}).ask<FixResult>([
  "You are the fix-round worker for lane R4P1C (cabol parameter spelling, residual-closure R4-P1).",
  "Worktree: " + WT + " (branch family/r4p1c-res01; HEAD = the round-1 REVISE dossier commit b8efd738c; tree clean).",
  "",
  "Read first: lode/critical-review/residual-closure-r4/r4p1c/REVIEW.md (on this branch). Its two REVISE-blocking findings:",
  "",
  "F1 (HIGH): the parse-global carrier table r4p1c_params_by_division (src/parser/parser.mly:164-166) is keyed by the data_division record under structural equality, consumed find-only, NEVER cleared - through the public cabol batch route one program's declarations contaminate a later program in the SAME process (a param-free program's artifact silently gains a phantom leading binder; an unrelated Midnight program gets a spurious PARSE-045 pointing into the other file). FIX: per-parse table reset (clear at parse entry / key by a fresh token) + a batch regression test proving two same-process compiles (params-program then param-free program AND params-program then Midnight program) are byte-identical to fresh-process compiles with no phantom binder and no cross-file refusal.",
  "",
  "F2 (MEDIUM): the SUB-PARAM-1 write guard refuse_script_param_writes (src/cps/transform.ml:6223) exempts InspectReplacingStmt/InspectStmt/CallStmt in its catch-all (transform.ml:6288-6291) - INSPECT param REPLACING and CALL ... RETURNING param both compile exit-0 and rebind the parameter binder (TLet at transform_validate.ml:1944 / transform.ml:4249). FIX: extend the guard to those forms + located-refusal tests for both spellings (the drafted CBL-41 'never write it' law must be TRUE after your fix).",
  "",
  "F3 (report): correct the false 'Zero behavior change for any program without the section' claim (report sec 2.1) - state the F1 contamination honestly with the fix; note the batch verb still emits the curried form without the audit warning (the disclosed controller one-liners stand); fix the 4-vs-5 commits line.",
  "",
  "Gates (serialized, DUNE_CACHE=enabled, --force): build; test_call_cps + test_features green including your new tests; the full failure-set gate vs lode/language-family/residual-closure-2026-10-05/base-test-failures.txt (17, 0 NEW, one rerun discriminates the known flakes); cabol sweep 154 HOLD / 0 REGRESS; fixture pins + five route exits unchanged. Report corrections per the L2A precedent (name the mechanism; keep round-1 text as history).",
  "",
  "Return the FixResult (status, commits, summary with gate tails, blockers).",
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", anchor + "..HEAD"]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;

return {
  conclusion:
    "R4P1C fix round " + result.status + ": " + result.summary + " Measured " + measured + " commit(s) beyond the dossier. Next: focused round-2 GLM-5.3 re-review (writes REVIEW-R2.md), then lane-merge.sh r4p1c r4.",
  fix: { ...result, commits: measured },
  verified: ["commit count measured by git rev-list --count <dispatch-HEAD>..HEAD"],
  notCovered: ["round-2 re-review (dispatched separately)", "merge gates (controller)"],
};
