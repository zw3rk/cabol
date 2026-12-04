// RESIDUAL-CLOSURE R3 — MP fix round (disclosure-only, after round-1 REVISE).
// One GLM-5.3-Flash worker. subagent_model = Flash per the provider law.

interface FixResult {
  status: "done" | "blocked";
  commits: number;
  summary: string;
  blockers: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-mp-res01";

phase("Apply the MP round-1 disclosure fix in the lane worktree");

const result = await agent("MP fix worker", {
  system:
    "You are an expert OCaml engineer applying a senior reviewer's fix findings in an isolated worktree. " +
    "You fix exactly what the dossier names, run the real gates, commit plainly (no trailers, never push), " +
    "and report honestly; a gate you cannot pass is escalated, never worked around.",
}).ask<FixResult>([
  `You are the fix-round worker for lane MP (pascard minting, residual-closure R3).`,
  `Worktree: ${WT} (branch family/mp-res01, HEAD 873a16178 = the round-1 REVISE dossier commit; tree clean).`,
  ``,
  `Read first: lode/critical-review/residual-closure-r3/mp/REVIEW.md (on this branch) — the round-1 dossier.`,
  ``,
  `The single required revision is DISCLOSURE-ONLY (no behavior change of any kind):`,
  `The report's Evidenced-flip section (lode/language-family/residual-closure-2026-10-05/lanes/MP-REPORT.md:113-114) and the test comment (test/pascard/test_r3_mint_views.ml:386-392) claim declared non-minting purposes "keep refusing"/"same direction". The reviewer measured at base b23ed9314 (scratch base worktree, evidence in the dossier): purpose-spending + require-mints-one COMPILED (exit 0) to an artifact byte-identical to the undeclared spelling's — the lane CLOSED a wrong-purpose acceptance hole (compile→located PASC-E2330 refuse), a sanctioned flip that must be disclosed as one.`,
  ``,
  `Fix: (1) correct the report's Evidenced-flip section to state the before-state truthfully and the after-state, citing the round-1 dossier as evidence — annotate/correct in place or append a corrections note per the L2A precedent, never rewrite history; (2) fix the test comment to describe the flip accurately — do NOT touch test logic; (3) rerun the affected suite serialized (DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/ — expect 12 mint-view tests OK, and the 3 recorded base signatures unchanged) and quote the tail in the report; (4) commit plainly, 1-2 commits.`,
  ``,
  `Return the FixResult (status, commits, summary with the suite tail, blockers).`,
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", "873a16178..HEAD"]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;

return {
  conclusion:
    `MP fix round ${result.status}: ${result.summary} Measured ${measured} commit(s) beyond the round-1 dossier. ` +
    `Next: focused round-2 GLM-5.3 re-review (writes REVIEW-R2.md), then lane-merge.sh mp r3.`,
  fix: { ...result, commits: measured },
  verified: ["commit count measured by git rev-list --count 873a16178..HEAD"],
  notCovered: ["round-2 re-review (dispatched separately)", "merge gates (controller)"],
};
