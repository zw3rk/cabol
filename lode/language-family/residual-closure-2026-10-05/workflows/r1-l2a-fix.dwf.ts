// RESIDUAL-CLOSURE 2026-10-05 — L2A fix round (r1, after REVISE).
// Single GLM-5.3-Flash worker applying the gate-approved fix package for
// the L2A round-1 dossier findings. Run's subagent_model = Flash.

interface FixResult {
  /** done = all three findings addressed and gates green; blocked = could not. */
  status: "done" | "blocked";
  /** Commits added on family/l2a-res01 by this round (measured externally too). */
  commits: number;
  /** The re-pinned digest as committed (must be the fresh-@install md5). */
  repinnedDigest: string;
  /** 2-3 sentences: what changed, gate results. */
  summary: string;
  /** Empty when none; the precise blocker otherwise. */
  blockers: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-l2a-res01";

phase("Apply the L2A round-1 dossier fixes in the lane worktree");

const result = await agent("L2A fix worker", {
  system:
    "You are an expert OCaml engineer applying a senior reviewer's fix findings in an isolated worktree. " +
    "You fix exactly what the dossier names — no scope creep, no unrelated edits — run the real gates yourself, " +
    "commit plainly (no attribution trailers, never push), and report honestly; if a gate cannot pass you escalate " +
    "and say so rather than working around it.",
}).ask<FixResult>([
  `You are the fix-round worker for lane L2A of the CABOL residual-closure campaign.`,
  `Worktree: ${WT} (branch family/l2a-res01, HEAD 381f66143 = the round-1 REVISE dossier commit; tree clean).`,
  ``,
  `Read first:`,
  `1. lode/critical-review/residual-closure-r1/l2a/REVIEW.md (on this branch) — the round-1 dossier; your fixes are its findings 1-3.`,
  `2. lode/language-family/residual-closure-2026-10-05/work-orders/COMMON-LAWS.md — lane laws still bind (ACL: src/cardalog/, test/cardalog/, the four CU-032/040/144/214 units' files, lanes/L2A-REPORT.md + L2A-dispositions.json).`,
  ``,
  `Finding 1 (BLOCKING) — the public-mli digest re-pin:`,
  `test/cardalog/test_ox_h11_installed_client.ml:238 pins the QR-era baseline_interfaces digest for locked_surface.mli (a9425f9914946a20db2930255432c119); the lane's aggregates field changed the mli (expected md5 9674a8389e493d5047a56653ebe00b05). Re-pin per the precedent commit 7df9a6c5d (read it first: git show 7df9a6c5d — same file, same class, WITH a provenance comment). The digest MUST be derived through the test's own pipeline — fresh DUNE_CACHE=enabled direnv exec . dune build @install, then md5 of the file the test reads (_build/install/default/lib/cabol/cardalog/locked_surface.mli) — never hand-copied from a stale _build (the stale-install masking class is documented in base-test-failures.txt INHERITED-1..3). The expected value equals md5 of src/cardalog/locked_surface.mli at your fix commit. Update the stale Q-R provenance comment above the pin to record the L2A aggregates re-pin (what merged, assertion strength unchanged, how the digest was derived) — not a bare digest swap.`,
  ``,
  `Finding 2 (minor) — stale manifest positions in lanes/L2A-dispositions.json: update CU-032 → 80:5, CU-040 → 146:5 + 148:5, CU-144 → 108:5 (CU-214's 233:5 is already correct).`,
  ``,
  `Finding 3 (minor) — the REGISTER PROPOSAL in lanes/L2A-REPORT.md currently blesses the double-producer shape (twice(N) :- count(item(_),N), count(item(_),N) checks clean today via the unconditional head_out_vars exemption at src/cardalog/locked_surface.ml:1360): scope the proposal to single-produce or add the exclusion explicitly. Text-only; no src change required.`,
  ``,
  `Report correction (mandatory honesty): L2A-REPORT.md's gate claims at ~line 92 ("no FAILED/Error lines") and ~129-134 ("EXACTLY the 17 … 17 = 17") are false under a forced rerun. Correct them WITH THE MECHANISM — the non-forced dune-test run served cached green results and masked the break — and record the new forced-rerun evidence.`,
  ``,
  `Gates (run all, serialize, keep DUNE_CACHE=enabled):`,
  `1. DUNE_CACHE=enabled direnv exec . dune build -j 1 && DUNE_CACHE=enabled direnv exec . dune build @install -j 1`,
  `2. DUNE_CACHE=enabled direnv exec . dune test -j 1 --force — full suite; the failing-signature set must equal EXACTLY the 17 in lode/language-family/residual-closure-2026-10-05/base-test-failures.txt (0 NEW; one rerun discriminates flakes — quote the diff)`,
  `3. dune exec cardalog -- check on the four artifacts (CU-032/040/144/214) — exit 0 ×4`,
  `4. shasum -a 256 test/family/locked_fc01/family_vesting_claim.* — byte-identical to the recorded pins; the five locked-fixture routes exit 0`,
  `5. python3 scripts/test/family/route_sweep.py --langs cardalog — REGRESS 0, IMPROVE exactly your four rows`,
  ``,
  `Commits: small, plain messages, no trailers, never push. Then return the FixResult (status, commits, repinnedDigest, summary, blockers).`,
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", "381f66143..HEAD"]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;

return {
  conclusion:
    `L2A fix round ${result.status}: ${result.summary} ` +
    `Measured ${measured} commit(s) on family/l2a-res01 beyond the round-1 dossier. ` +
    `Next: focused round-2 GLM-5.3 re-review (writes REVIEW-R2.md), then lane-merge.sh l2a r1.`,
  fix: { ...result, commits: measured },
  verified: [
    "commit count measured by git rev-list --count 381f66143..HEAD on the lane branch",
  ],
  notCovered: [
    "independent round-2 re-review of the fix (dispatched separately by the controller)",
    "merge gates (controller, serial)",
  ],
};
