// RESIDUAL-CLOSURE R4 - census-class re-base wave (after the explicit-purpose landing).
// Six GLM-5.3-Flash workers; each merges LANDED into its lane branch, resolves
// conflicts, re-runs gates on the new base (steering law).

interface RebaseResult {
  lane: string;
  status: "done" | "blocked";
  commits: number;
  conflicts: string;
  gates: string;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const LANDED = "a0cb5da33";
const SLUGS = ["r4cl", "r4mv", "r4mo", "r4ri", "r4pi", "r4bs"];

phase("Re-base the six census-class lanes onto the landed head");

const dirtyBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

const settled = await Promise.allSettled(SLUGS.map(async (slug) => {
  const wt = `${CTRL}-${slug}-res01`;
  const result = await agent(`${slug} re-base worker`, {
    system:
      "You are an expert OCaml engineer integrating your lane's work onto a landed upstream head. " +
      "You merge the landed head into your lane branch, resolve every text conflict FAITHFULLY (both sides' intent preserved: the upstream purpose-paragraph migration AND your lane's edits), re-run every gate on the new base, commit plainly (no trailers, never push), and report honestly; an unresolvable conflict or a gate that cannot pass is escalated with the exact evidence, never worked around by weakening.",
  }).ask<RebaseResult>([
    `You are the re-base worker for lane ${slug} (residual-closure R4 census-class wave).`,
    `Worktree: ${wt} (branch family/${slug}-res01). Controller repo ${CTRL} is READ-ONLY.`,
    ``,
    `TASK: git merge ${LANDED} (the explicit-purpose landing: CABOL purpose paragraphs PURP001-6 + TAG-word groups + 154-corpus migration; the PasCard ep_* compiler with the state machine DELETED; cardalog locked modules now compile; new cabol fixture pin). Resolve every conflict:`,
    `- corpus .cabol files: BOTH your lane's edits AND the purpose-paragraph migration apply — the migrated text (SCRIPT-PURPOSE paragraph, TAG-word groups, FILLER items per purpose arity per the landing's rules) is the new ground truth; re-apply your lane's edits on top of it faithfully.`,
    `- test/test_call_cps.ml, test/test_features.ml (cabol substrate lanes): the CBL-41 samples were migrated upstream — take the upstream text, re-apply your lane's additions.`,
    `- PasCard lanes: the state machine is GONE (AST nodes deleted, ep_* files are the compiler); if your lane's work touched the deleted machinery, port it to the ep_* surface faithfully; if it only touched corpus docs/tests, resolve trivially.`,
    ``,
    `Then RE-RUN EVERY GATE on the merged tree (the steering law - no merge on old-base gates): DUNE_CACHE=enabled direnv exec . dune build -j 1; the full failure-set gate dune test -j 1 --force vs lode/language-family/residual-closure-2026-10-05/base-test-failures.txt (18 signatures incl. reg-c07:15; 0 NEW; the known driver/Equivalence flake classes one-rerun-discriminated); your language sweeps 0 REGRESS; fixture pins (the NEW cabol pin 8d249a7e...) + five locked-fixture route exits (CABOL fixture now requires its purpose paragraph - use the landed text).`,
    ``,
    `NOTE: the landing changed cabol semantics - if your lane's tests or corpus artifacts used the old TAG-number/purpose-less forms, migrate them per the landing rules (SCRIPT-PURPOSE. <word>. after CONTRACT-ID; TAG <word> groups; FILLER USAGE DATA. per unread field). Update your lane report with a dated re-base section (conflicts resolved, gates re-run).`,
    ``,
    `Return the RebaseResult (lane "${slug}", status, commits beyond the merge, conflicts=the resolved-file list, gates=one line per gate with its outcome, summary, blockers).`,
  ].join("\n"));
  const count = await world.run("git", ["-C", wt, "rev-list", "--count", `${LANDED}..HEAD`]);
  const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
  return { ...result, lane: slug, commits: measured };
}));

const dirtyAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const outcomes = settled.map((s, i) => s.status === "fulfilled" ? s.value : { lane: SLUGS[i], status: "blocked", commits: 0, conflicts: "", gates: "", summary: "worker failed", blockers: String(s.reason) });
const clean = dirtyBefore.exitCode === 0 && dirtyAfter.exitCode === 0 && dirtyBefore.stdout === dirtyAfter.stdout;

return {
  conclusion: `Re-base wave: ${outcomes.map(o => `${o.lane}=${o.status}`).join(", ")}. Controller repo ${clean ? "untouched" : "DRIFTED"}. Next: the review wave on the re-based lanes, then serial merges.`,
  lanes: outcomes,
  verified: ["commit counts measured beyond the landed head", "controller porcelain compared"],
  notCovered: ["independent review (separate)", "merge gates (controller, serial)"],
};
