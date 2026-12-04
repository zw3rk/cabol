// GAP-CLOSURE 2026-10-03 — Q-R round-2 reviews (post-revise).
// Provider law: reviews = GLM-5.3 (non-Flash), fresh context, findings-aware.
// Ten lanes (I-A, D-P, D-K, D-L, T-A, T-K, T-L, M-A, M-K, D-S). Each round-2 reviewer verifies
// its lane's round-1 dossier findings are actually fixed per the controller
// rulings, re-attacks the fixed diff, and re-runs the scoped gates. Verdicts
// ACCEPT | REVISE | REJECT; dossiers committed at
// lode/critical-review/gap-closure-qr/<slug>/REVIEW-R2.md on the lane branch.

interface Verdict {
  /** Lane id, e.g. "I-A". */
  lane: string;
  /** ACCEPT = ready for controller merge; REVISE = one more fix round; REJECT = fundamental. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** One line per round-1 finding: verified-fixed / not-fixed / waived-per-ruling, with evidence. */
  findingVerdicts: string[];
  /** Any NEW findings in the fix-round diff (round-2 scope: the new commits since round 1). */
  newFindings: string[];
  evidence: string[];
  dossierPath: string;
  summary: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/gap-closure-2026-10-03";
const INTEGRATION = "integration/corpus-idiomatic-translation-20260917";

const LANES: Array<{ id: string; slug: string; lang: string }> = [
  { id: "QR-karda", slug: "qr-karda", lang: "karda.md" },
  { id: "QR-cardalog", slug: "qr-cardalog", lang: "cardalog.md" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-gap01`;
}

function promptFor(lane: { id: string; slug: string; lang: string }): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the round-2 senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL family gap-closure campaign. Round 1 found the lane REVISE; a fix worker has since applied the findings under controller rulings. Your verdict gates the merge. Ask what would break, not whether it looks fixed.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-gap01). Two relevant ranges: the whole lane diff is ${INTEGRATION}..HEAD; the fix round is the commits after the round-1 review dossier commit (find it: git -C ${wt} log --oneline -- lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW.md). Reviewer constraints: read-only except EXACTLY ONE new file (your dossier); run scoped checks and tests in the worktree; never edit code; never push.`,
    ``,
    `Read first: the round-1 dossier at lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW.md (findings + evidence), the controller rulings embedded in the fix round — read them verbatim in the controller repo (read-only) at /Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/qr-revise.dwf.ts (the rulings array; the fix commits also cite them), the updated lane report at ${CAMP}/lanes/${lane.id.replace("-", "")}-REPORT.md, and ${CAMP}/work-orders/COMMON-LAWS.md.`,
    ``,
    `Verify, in order:`,
    `1. EVERY round-1 finding (including minors and any waived-by-ruling items): fixed correctly and really tested (run the new tests yourself — a fix without its demanded test is NOT fixed), or explicitly waived per a controller ruling with the waiver recorded in the report. A silently-dropped finding is REVISE at minimum.`,
    `2. The fix-round diff itself: no new out-of-ACL paths (WO-ACL plus any controller-ruled amendment), no weakened assertions (test diffs are extensions), no attribution trailers, additive-only still holds, five locked-fixture pins and recorded route rejections unchanged (run the COMMON-LAWS pin check and quote it).`,
    `3. The lane report's accuracy after the honesty corrections: spot-check three quantitative claims by re-deriving them (a second false claim after a round-1 honesty finding is REJECT-grade).`,
    `4. Scoped gates: DUNE_CACHE=enabled direnv exec . dune build -j 1, then the lane's language-scoped tests (find the scope from the tests the rulings demanded); record tails. Ruling-demanded probes per lane (from qr-revise.dwf.ts): karda — the bound integer datum field residual must ACCEPT a satisfying context through the alias chain (value-level, not just check-green) and emit unIData at the use; the Boolean x unchecked-field and doubly-aliased-vector shapes must refuse located (KARD-E2823 et al). cardalog — the FORCED cardalog runtest must be green with @install built (the cache-mask class); the bare-atom purpose probe must refuse located CLOG-E3007; the report's corrected 'no new failing signature' claim must hold under the recorded method. I-A — the same-index/different-txid spoofer probes must now reject; T-A — the bare/wrapped signer-only probes must match base byte-identically; M-A — P1 stays ABAS-E2401 and P2's artifact keeps the base purpose guard; M-K — the out-of-domain literal probe (32 nines) rejects with KARD-E2704; T-K — NegInf-upper disjunction accepts like PosInf; T-L — the negated fence refuses located; D-K — forced karda runtest green with @install built; run your lane's equivalents yourself and quote them.`,
    `5. Anything the fix round touched beyond the findings (scope creep) — flag it.`,
    ``,
    `Write your dossier at ${wt}/lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW-R2.md: verdict, per-finding dispositions with evidence, new findings if any, checks run with output tails, reviewer identity line "reviewer: GLM-5.3 (gap-closure qr round-2, fresh context)". Commit ONLY that file on the lane branch (message "gap-closure(qr): ${lane.id} round-2 review — <verdict>", no trailers).`,
    ``,
    `Return the typed Verdict (lane "${lane.id}", verdict, findingVerdicts, newFindings, evidence, dossierPath, summary). Missing report or missing fix commits: REJECT with operational evidence.`,
  ].join("\n");
}

artifact.board("r2-board", {
  title: "Q-R round-2 review board",
  key: "lane",
  status: "verdict",
  columns: ["reviewing", "ACCEPT", "REVISE", "REJECT"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Dispatch the two Q-R round-2 reviewers in parallel (findings-aware, fresh context)");

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    const wt = worktreeOf(lane.slug);
    const dossierCommit = await world.run("git", [
      "-C", wt, "log", "-1", "--format=%H", "--",
      `lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW.md`,
    ]);
    const fixCount = await world.run("git", [
      "-C", wt, "rev-list", "--count", `${dossierCommit.stdout.trim()}..HEAD`,
    ]);
    const fixes = dossierCommit.exitCode === 0 && fixCount.exitCode === 0
      ? parseInt(fixCount.stdout.trim(), 10) || 0
      : -1;
    if (fixes <= 0) {
      const v: Verdict = {
        lane: lane.id, verdict: "REJECT",
        findingVerdicts: ["operational: no fix-round commits found after the round-1 dossier"],
        newFindings: [], evidence: [`dossier-commit lookup exit ${dossierCommit.exitCode}`],
        dossierPath: "",
        summary: fixes === -1
          ? "Nothing reviewed — the round-1 dossier commit could not be located on the lane branch."
          : "Nothing reviewed — the fix round left no commits after the round-1 dossier.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: v.summary }, "r2-board");
      return v;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `verifying ${fixes} fix commits` }, "r2-board");
    const v = await agent(`${lane.id} round-2 reviewer`, {
      system:
        "You are a senior OCaml compiler reviewer re-reviewing a lane after its findings were applied. " +
        "You verify each fix by running the demanded tests yourself, distrust report claims until re-derived, " +
        "cite file:line for everything, never edit implementation code, and return ACCEPT | REVISE | REJECT honestly. " +
        "If instructions are impossible to satisfy, escalate rather than soften.",
    }).ask<Verdict>(promptFor(lane));
    report({ lane: lane.id, verdict: v.verdict, summary: v.summary }, "r2-board");
    return { ...v, lane: lane.id };
  }),
);

phase("Collect round-2 verdicts and publish the summary");

const verdicts = await Promise.all(
  settled.map(async (s, i) => {
    const lane = LANES[i];
    const base: Verdict =
      s.status === "fulfilled"
        ? { ...s.value, lane: lane.id }
        : {
            lane: lane.id, verdict: "REJECT" as const, findingVerdicts: [],
            newFindings: [`operational: reviewer session failed — ${String(s.reason)}`],
            evidence: [], dossierPath: "",
            summary: "Round-2 reviewer session failed; re-dispatch.",
          };
    // Deterministic dossier gate (tail phase): every non-REJECT verdict must
    // have its REVIEW-R2 dossier committed at the canonical path on the lane
    // branch — checked by path, never trusting an agent-supplied path; an
    // empty dossierPath on a non-REJECT verdict is itself a REJECT.
    if (base.verdict !== "REJECT") {
      const canonical = `lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW-R2.md`;
      const landed = await world.run("git", [
        "-C", worktreeOf(lane.slug), "log", "--oneline", "-1", "--", canonical,
      ]);
      const ok = landed.exitCode === 0 && landed.stdout.trim() !== "";
      if (!ok || base.dossierPath === "") {
        const downgraded: Verdict = {
          ...base,
          verdict: "REJECT",
          newFindings: [...base.newFindings,
            ok ? "operational: verdict returned without a dossierPath" : "operational: REVIEW-R2 dossier not committed at the canonical path on the lane branch"],
          summary: `${base.summary} [downgraded: dossier gate]`,
        };
        report({ lane: lane.id, verdict: "REJECT", summary: downgraded.summary }, "r2-board");
        return downgraded;
      }
    }
    return base;
  }),
);
const accept = verdicts.filter((v) => v.verdict === "ACCEPT").length;

await artifact.markdown(
  "qr-r2-summary",
  [
    `# Q-R round-2 reviews — ${accept} ACCEPT of ${LANES.length} lanes`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.newFindings.length ? ` (${v.newFindings.length} new findings)` : ""}`),
    "",
    "Dossiers at `lode/critical-review/gap-closure-qr/<slug>/REVIEW-R2.md` on each lane branch. ACCEPT lanes proceed to controller merge gates.",
  ].join("\n"),
  { title: "Q-R round-2 review summary", description: "Verdicts on the ten revised lanes after findings were applied.", primary: true },
);

return {
  conclusion:
    `Q-R round-2 reviews complete: ${accept}/${LANES.length} ACCEPT. Controller merges ACCEPT lanes serially via lane-merge.sh (stage qr, dossier REVIEW-R2); any REVISE goes to a final fix round; REJECT to controller disposition.`,
  verdicts,
  verified: [
    "each lane's fix-round commit count measured from its round-1 dossier commit",
    "every non-REJECT verdict's REVIEW-R2 dossier verified committed on the lane branch",
  ],
  notCovered: [
    "controller serialized merge gates (full suite per merge) — round-2 reviewers ran scoped tests",
  ],
};
