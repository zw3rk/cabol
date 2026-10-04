// GAP-CLOSURE 2026-10-03 — XR-adabasic focused round-2 review (post-REJECT fix).
// Provider law (goal §1): reviews = GLM-5.3 (non-Flash), fresh context,
// reviewer never the author (the fix worker was GLM-5.3-Flash). Scope is the
// FIX DELTA ONLY (a20462dde..HEAD = de6d2b679 + e429d60d0) against the five
// round-1 findings; the round-1-accepted surface is not re-litigated. Verdict
// ACCEPT | REVISE | REJECT; dossier committed at
// lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW-R2.md on the lane
// branch. subagent_model must be account:zai-individual-coding-plan/GLM-5.3.

interface ReReviewVerdict {
  /** Always "XR-adabasic". */
  lane: string;
  /** ACCEPT = ready for controller merge; REVISE = one more fix round; REJECT = fundamental. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** One line per round-1 finding F1..F5: verified-fixed / not-fixed, with evidence. */
  findingVerdicts: string[];
  /** Any NEW findings in the fix-round diff (empty for a clean ACCEPT). */
  newFindings: string[];
  /** One sentence per check actually run (commands + what they showed). */
  evidence: string[];
  /** Absolute path of the committed dossier inside the lane worktree. */
  dossierPath: string;
  /** 2-3 sentence overall judgement (English). */
  summary: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-xr-adabasic-gap01";
const CAMP = "lode/language-family/gap-closure-2026-10-03";

phase("Focused round-2 review of the XR-adabasic fix delta");

const verdict = await agent("XR-adabasic round-2 focused reviewer", {
  system:
    "You are a senior OCaml compiler reviewer re-reviewing a lane after a REJECT round. " +
    "You verify each fix by running the demanded builds and tests yourself, distrust report claims until re-derived, " +
    "cite file:line for everything, never edit implementation code, and return ACCEPT | REVISE | REJECT honestly. " +
    "If instructions are impossible to satisfy, escalate rather than soften.",
}).ask<ReReviewVerdict>([
  `You are the focused round-2 senior reviewer (GLM-5.3, fresh context) for lane XR-adabasic of the CABOL family gap-closure campaign. Round 1 was a REJECT with five findings; a GLM-5.3-Flash fix worker has since applied them. Your verdict gates the controller's merge. Ask what would break, not whether it looks fixed.`,
  ``,
  `Worktree: ${WT} (branch family/xr-adabasic-gap01, local only). Fix range: a20462dde..HEAD (two commits: de6d2b679 code, e429d60d0 report). Reviewer constraints: read-only except EXACTLY ONE new file (your dossier, below); you may run builds/tests/probes in the worktree; never edit code; never push; never touch the controller repo beyond reading it.`,
  ``,
  `Read first:`,
  `1. The round-1 dossier: ${WT}/lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW.md (the five findings, verbatim).`,
  `2. The fix worker's disposition claims: /tmp/xr-fix/ capture files it cites, and the corrected report ${WT}/${CAMP}/lanes/XRadabasic-REPORT.md (read AFTER skimming the fix diff so it cannot anchor you).`,
  `3. ${WT}/${CAMP}/work-orders/COMMON-LAWS.md and the controller repo's ${CAMP}/work-orders/WO-XR-adabasic.md (read the WO from the controller checkout at /Users/angerman/Projects/zw3rk/cabol/${CAMP}/work-orders/WO-XR-adabasic.md — the worktree predates the W3 WO commits and does not carry it).`,
  ``,
  `Verify each finding, running the checks yourself (quote tails):`,
  `- F1 (blocking, suite did not build): run plain full-repo DUNE_CACHE=enabled direnv exec . dune build -j 1 in ${WT} — must be exit 0; then run the two suites the finding named (test_adabasic.exe via the adabasic test scope and test_xr_rewarding.exe) and confirm the report's tails (270 OK / 14 OK). Inspect the four new a3a_core_expr_shape arms in the diff: idiom-consistent, no assert false, declaration-order LIVE group.`,
  `- F2 (false gate claims): the report must WITHDRAW the round-1 §3 claims explicitly (by quotation) and replace them with re-run evidence. Spot-check THREE quantitative claims in the corrected §3/§6.8 by re-deriving them yourself (e.g. the signature-set comparison claim: run DUNE_CACHE=enabled direnv exec . dune test -j 1 --force and compare against ${WT}/${CAMP}/base-test-failures.txt — 13/13 base rows, no new signatures; and the sweep claim: python3 scripts/test/family/route_sweep.py --langs adabasic --out /tmp/r2-sweep.jsonl from the controller repo root pattern using the worktree's built binaries per COMMON-LAWS, 154 HOLD). A second false claim after a round-1 honesty finding is REJECT-grade.`,
  `- F3 (route-claim novelty): the corrected §2 must state the pre-lane reachability honestly. Verify the HEAD side yourself: the rewarding-context probe shape must still reject (located) — reproduce with a minimal probe per the report's §2 transcripts; check the code references it cites (syntax_parser.ml purpose word, parse_context_prefix) exist as described.`,
  `- F4 (negative tags): inspect decode_reward_credential — the exact {0,1} membership guard, no bare PLte; run the negative-tag test in test_xr_rewarding.ml (Constr (-1) at equal payload rejects); confirm the suite is green with it.`,
  `- F5 (bound message): inspect resolve_bound's beyond-host-range arm and its message; reproduce the 2^70 probe (check side passes, lowering refuses located) per report §6.10.`,
  ``,
  `Then the fix-delta hygiene: diff a20462dde..HEAD touches ONLY src/adabasic/basic_rewarding_residual.ml, test/adabasic/test_adabasic.ml, test/adabasic/test_xr_rewarding.ml, and the report file (plus your dossier, which you add); test diffs are extensions, never reductions; no attribution trailers (git log); five locked-fixture sha256 pins unchanged (run the COMMON-LAWS pin check and quote it).`,
  ``,
  `Write your dossier at ${WT}/lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW-R2.md: operative heading "## Verdict: <VERDICT>" on its own line, per-finding dispositions F1..F5 with evidence, new findings if any, checks-run tails, reviewer identity line "reviewer: GLM-5.3 (gap-closure w3 round-2 focused, fresh context)". Commit ONLY that file on the lane branch (message "gap-closure(w3): XR-adabasic round-2 focused review — <verdict>", no trailers).`,
  ``,
  `Return the typed ReReviewVerdict (lane "XR-adabasic", verdict, findingVerdicts F1..F5, newFindings, evidence, dossierPath, summary). Missing fix commits or a missing corrected report: REJECT with operational evidence.`,
].join("\n"));

return {
  conclusion:
    `XR-adabasic focused round-2 review: ${verdict.verdict}. ${verdict.summary} ` +
    `ACCEPT → controller merge gate (lane-merge.sh xr-adabasic w3, dossier REVIEW-R2.md); REVISE/REJECT → controller disposition.`,
  verdict,
  verified: ["fix-range a20462dde..HEAD fixed in the prompt from the known commits"],
  notCovered: ["controller serialized merge gate (full suite) — the reviewer runs scoped tests only"],
};
