// RESIDUAL-CLOSURE R4 - P2 revise rounds (R4P2C, R4P2P, R4P2K after round-1 REVISE).
// Three GLM-5.3-Flash workers in parallel; all fixes documentation-only.

interface FixResult {
  lane: string;
  status: "done" | "blocked";
  commits: number;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const ROUNDS: Array<{ lane: string; slug: string; dossier: string; findings: string }> = [
  {
    lane: "R4P2C", slug: "r4p2c",
    dossier: "lode/critical-review/residual-closure-r4/r4p2c/REVIEW.md",
    findings: [
      "F1 (HIGH): the CU-045 sharpened clause sanctions the artifact's OWN WS-POOL-HASH ('the pool address's own script hash', CU-045 .cabol:105-106) as sidecar 'external configuration' — barred by SUB-PARAM-1/CBL-41 under BOTH readings of the disclosed SS5.4 ambiguity, contradicting the artifact AND the report's own 'mixed' classification. FIX: rewrite the clause to the CU-044/CU-212 pattern (external-config components named served; the own-hash component named as the FAM-2 residual: SUB-PARAM-1 forbids, hash-after-apply fixpoint).",
      "F2 (MEDIUM): CU-214#6 and CU-207#9 are dossier-method-gated (a)-home bullets absent from both the 66 derived rows and the 41 itemized exclusions, contradicting 'every remaining (a) bullet was read and classified'. FIX: derive both (dead-consumer residuals; CU-214's served expiry/ownerPkh component named) or record their exclusion reasons in the SS1 table.",
      "F3 (LOW): the report self-cites stale HEAD 04caa6dd2 (actual 0ede801f0, a benign commit-then-amend). FIX: correct the self-HEAD line.",
    ].join("\n"),
  },
  {
    lane: "R4P2P", slug: "r4p2p",
    dossier: "lode/critical-review/residual-closure-r4/r4p2p/REVIEW.md",
    findings: [
      "F1 (MEDIUM): the CU-201 refreshed note (dispositions.json entry, report SS2a + finding 4, LIMITATIONS.md:60) claims 'Both R1 blockers stand unchanged' / '(R1 recorded 36:39 - same refusal class, site drift noted)' — FALSE: the ledger's R3-exit update retired blocker (1) (the mint-view parse refusal) and the measured first error changed class E2001@36:39 to P5-E010@37:37 (line 36 now parses). This note is stamped verbatim into the ledger. FIX: reword to ONE standing blocker (the TxId 64-hex decoder) + the honest history (blocker 1 retired at R3; the first error moved past it); update all three sites consistently.",
      "F2 (MEDIUM): the SS1 direct-beneficiary count (6) sits at the narrow end of the defensible mesh (the reviewer's re-derivation: ~14 more accepted units qualify under the dossier's placeholder-home reading, CU-021 the clearest) without disclosing the load-bearing edge (PAS-21(3)-cite/datum-mention bullets sorted as datum-home). Outcome unaffected (both recorded-gap rows are outside the class under every variant). FIX: add the disclosure to SS1 naming the edge explicitly and either sharpen the wider class's bullets or record the item-3 scope deferral to the controller — pick one and justify.",
    ].join("\n"),
  },
  {
    lane: "R4P2K", slug: "r4p2k",
    dossier: "lode/critical-review/residual-closure-r4/r4p2k/REVIEW.md",
    findings: [
      "F1 (MEDIUM): SS2a's exclusion partition reconciles 34 of 37 recorded-gap rows (9 no-gate + 2 datum-home + 23 dispositioned); CU-083/CU-085/CU-088 (the (b)-class rows, correctly R4-P3-owned per the dossier) are unlisted there (their reason lives only in SS6.4). FIX: add the '(b)-class rows (3): CU-083/CU-085/CU-088 - R4-P3 posture lane' exclusion bullet so 9+2+3+23=37 reconciles in SS2a.",
      "F2 (MINOR): CU-010's sharpened bullet claims AmmParams is wholesale 'integer/time-valued - exactly the class the channel now carries'; the artifact's own banner (CU-010...constant-pro.karda:75-78) types t0/t1 as (PolicyId, TokenName) — non-integer/identity-blocked. FIX: correct the bullet to MIXED (feeNumerator/feeDenominator served; t0/t1 identity-blocked per FAM-2).",
    ].join("\n"),
  },
];

phase("Apply the three P2 revise rounds in parallel (documentation-only fixes)");

const settled = await Promise.allSettled(
  ROUNDS.map(async (r) => {
    const wt = `${CTRL.replace("/cabol", "/cabol-" + r.slug + "-res01")}`;
    const headBefore = await world.run("git", ["-C", wt, "rev-parse", "HEAD"]);
    const anchor = headBefore.exitCode === 0 ? headBefore.stdout.trim() : "";
    if (!anchor) {
      return { lane: r.lane, status: "blocked" as const, commits: 0,
        summary: "dispatch aborted: rev-parse failed", blockers: "rev-parse failed" };
    }
    const result = await agent(`${r.lane} revise worker`, {
      system:
        "You are an expert documentation-accuracy fixer applying a senior reviewer's findings on a corpus lane. " +
        "You fix exactly what the dossier names - wording and record accuracy only, no artifact bytes, no code, no ledger. " +
        "You re-run only the gates your WO scope demands for a docs-only change (build + your language's sweep; the failure-set gate unchanged from round 1 unless your edits touch test inputs), " +
        "commit plainly (no trailers, never push), and report honestly.",
    }).ask<FixResult>([
      `You are the revise-round worker for lane ${r.lane} (residual-closure R4-P2).`,
      `Worktree: ${wt} (branch family/${r.slug}-res01; HEAD = the round-1 dossier commit; tree clean).`,
      ``,
      `Read first: ${r.dossier} (on this branch) - the round-1 findings, restated:`,
      ``,
      r.findings,
      ``,
      `Laws: documentation-only (LIMITATIONS/VERIFICATION/report/dispositions text; ZERO artifact bytes, ZERO src/test changes, ledger untouched); the corrections carry markers per the L2A precedent where they reverse a round-1 claim; the dispositions JSON stays contract-valid (if you touch a note that lives in it, update that entry consistently).`,
      `Gates: DUNE_CACHE=enabled direnv exec . dune build -j 1; your language's sweep 0 REGRESS; fixture pins unchanged (a docs-only diff cannot move them - verify).`,
      `Return the FixResult (lane "${r.lane}", status, commits, summary with gate tails, blockers).`,
    ].join("\n"));
    const count = await world.run("git", ["-C", wt, "rev-list", "--count", `${anchor}..HEAD`]);
    const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    return { ...result, lane: r.lane, commits: measured };
  }),
);

const outcomes = settled.map((s, i) =>
  s.status === "fulfilled" ? s.value : {
    lane: ROUNDS[i].lane, status: "blocked" as const, commits: 0,
    summary: "worker session failed", blockers: String(s.reason),
  });

return {
  conclusion:
    `R4-P2 revise rounds: ${outcomes.map((o) => `${o.lane}=${o.status}`).join(", ")}. ` +
    `Next: focused round-2 GLM-5.3 re-reviews (REVIEW-R2.md), then lane-merge.sh per lane.`,
  fixes: outcomes,
  verified: ["commit counts measured from dispatch-time anchors"],
  notCovered: ["round-2 re-reviews (dispatched separately)", "merge gates (controller)"],
};
