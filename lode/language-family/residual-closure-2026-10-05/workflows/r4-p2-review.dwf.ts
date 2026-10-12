// RESIDUAL-CLOSURE 2026-10-05 — R4-P2 lane review workflow (parameterization
// re-expression: the derived corpus rows consume the landed spellings +
// sidecars). Reviews = GLM-5.3 (non-Flash), fresh context, reviewer never the
// author. Verdicts ACCEPT | REVISE | REJECT; dossiers at
// lode/critical-review/residual-closure-r4/<slug>/REVIEW.md (first content
// line `verdict: …`, merge-gate parseable; the lane-merge.sh slug map covers
// r4p2c/p/a/k/l at stage r4). Run AFTER r4-p2-authoring settles;
// subagent_model must be account:zai-individual-coding-plan/GLM-5.3.

interface ReviewVerdict {
  lane: string;
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  findings: string[];
  evidence: string[];
  dossierPath: string;
  summary: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";
const INTEGRATION = "integration/corpus-idiomatic-translation-20260917";
/** The P2 dispatch base (controller HEAD at dispatch — the apply-dispositions.py
 * R4-P2 adaptation commit) all five R4-P2 worktrees forked from. Verified at
 * workflow creation: merge-base = this sha for r4p2{c,p,a,k,l} (3/2/2/3/3 lane
 * commits at that point). */
const FORK_BASE = "483e2800d7fd9c230b04492e3bd47b70754b3b8c";

const LANE_IDS: Array<{ id: string; slug: string; lang: string; wo: string; outcome: string }> = [
  { id: "R4P2C", slug: "r4p2c", lang: "cabol.md", wo: "WO-R4P2C.md", outcome: "shipped" },
  { id: "R4P2P", slug: "r4p2p", lang: "pascard.md", wo: "WO-R4P2P.md", outcome: "shipped" },
  { id: "R4P2A", slug: "r4p2a", lang: "adabasic.md", wo: "WO-R4P2A.md", outcome: "shipped" },
  { id: "R4P2K", slug: "r4p2k", lang: "karda.md", wo: "WO-R4P2K.md", outcome: "shipped" },
  { id: "R4P2L", slug: "r4p2l", lang: "cardalog.md", wo: "WO-R4P2L.md", outcome: "shipped" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string; lang: string; outcome: string }, anchor: string): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL residual-closure campaign, stage R4-P2 (the parameterization re-expression). The author was a GLM-5.3-Flash worker in the same worktree; you have never seen its reasoning. Your verdict gates the controller's merge. The worker's report claims an outcome (shipped = every derived row terminal — flip or refreshed gap — with route evidence; for the zero-recorded-gap languages shipped = the completed WO item-3 sharpening) — verify THAT claim against the diff. Ask what would break, not whether it looks good.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-res01). Diff range: ${anchor}..HEAD (the lane's commits only). You are a reviewer: run read-only checks, routes and scoped tests in the worktree; write EXACTLY ONE new file (the dossier). Do not edit code, do not fix anything, do not push.`,
    ``,
    `Read first:`,
    `1. ${wt}/${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws.`,
    `2. ${wt}/${CAMP}/work-orders/${lane.wo} — the mission (the SS1 derivation done BEFORE editing; per the R1 protection law only recorded-gap rows are re-expressible and accepted rows get LIMITATIONS-sharpening only; the dispositions contract), method constraints, ACL, definition of done.`,
    `3. ${wt}/${CAMP}/R4-parameterization-design/DESIGN-REVIEW.md — the binding SS1 taxonomy method and the SS4 R4-P2 mandate the WO cites.`,
    `4. The report ${wt}/${CAMP}/lanes/${lane.id}-REPORT.md (read AFTER skimming the diff, so it cannot anchor you).`,
    `5. Register rows the WO/report cite: ${wt}/lode/language-family/corpus-translation-2026-09-17/sections/${lane.lang}.`,
    ``,
    `Review dimensions (all four, with evidence):`,
    `A. Law compliance — diff touches ONLY the WO ACL: per-language src/test, the derived rows' artifacts + deployment sidecars + their units' LIMITATIONS/VERIFICATION sections, the report, the dispositions JSON (and your dossier). ACCEPTED-row artifact bytes are FROZEN (goal SS0.7: their disclosed deviations stand as history) — verify per lane by diffing every non-derived artifact path in each touched unit against the base; any byte change to an accepted row's artifact is REJECT-grade. Fixture pins byte-identical; five locked-fixture route exits 0 before/after. Pinned-test updates are sanctioned ONLY as disclosed capability flips in THIS lane's report with before/after — split the two classes and check each: refusal pins keep the still-refused posture with identical code/line/column; additive-convention pins (digest/API re-pins to an extended surface) keep the pinned surface exactly; either way identical-or-stronger assertions, never delete or weaken. No attribution trailers; no push; corpus ledgers untouched — coverage.jsonl is controller-only (the controller flips it scripted from the dispositions; verify it is absent from the diff).`,
    `B. Outcome honesty — verify the claimed outcome is TRUE:`,
    `   - the SS1 derivation: re-derive a sample of at least 10 of the lane's rows yourself with the dossier's SS1 method (the parameter-subject regex families + sub-shape precedence (b) > (c) > (a) + the WO home gate: placeholder/instantiation/parametric-hash homes — NOT datum-relocated, NOT identity-literal-blocked, NOT (b)/(c)) and check the report's list agrees; every exclusion in the lane's mesh must carry its reason.`,
    `   - per-row terminal outcomes with YOUR OWN route runs (the HARNESS.md route table: cabol/pascard/adabasic parse, karda/cardalog check):`,
    `     - claimed flips: the applied instance compiles with the sidecar (route exit 0) AND the sidecar value flows — re-run the route, then mutate the sidecar value in place and observe the applied instance change, restore it and observe byte-identity again (an identity sidecar — a value the artifact ignores — is REJECT-grade; FAM-2 identity values in a sidecar violate SUB-PARAM-1);`,
    `     - refreshed gaps: re-run the route on the rewritten artifact and verify it still refuses, and that the note's named blocker is the ACTUAL first error (quote it), not a plausible one;`,
    `     - LIMITATIONS-only rows (the accepted 717-class): the sharpened bullets now name the landed form (the R4-P1 spelling this lane consumes) or a named residual, and the artifact bytes are identical at base;`,
    `   - R4P2A and R4P2C are zero-recorded-gap languages — their whole lane is WO item-3 sharpening and that IS a successful outcome: verify a sample of sharpened bullets against the artifacts' actual parameterization shapes (does each bullet's claimed carrier or named residual match what the artifact really spells?).`,
    `   - the failure-set gate (REQUIRED for ALL five lanes): rerun the full serialized suite FORCED (DUNE_CACHE=enabled direnv exec . dune test -j 1 --force — cached green runs mask breaks) and compare the failing-signature set against ${CAMP}/base-test-failures.txt (17 signatures, 0 NEW; one rerun discriminates flakes — NOTE the known load-sensitive driver-d2/d3 route-timeout flake class, recorded by lane R4P2L at 24→20→10 with disjoint varying identities under external load; A/B at the base commit if a genuinely new class appears). NOTE reg-c07-lexer-columns:15 — flagged by R4P2L's report §5 as deterministic-at-base-since-R4P1C (introduced by the R4P1C merge ed6874f3f, present at the P2 dispatch base 483e2800d): read that §5 three-point proof, spot-verify the byte-identity argument for YOUR lane (diff outside the lane ACL empty ⇒ suite binaries identical to base), and rule it a CONTROLLER finding for the base-set refresh — never the lane's, but never silently dropped from your dossier.`,
    `   - ALSO run ps -axo pid,etime,command | grep -E '[t]est_driver' and confirm no orphaned processes from THIS lane's scratch runs remain.`,
    `C. Dispositions contract + honesty — the dispositions JSON at ${CAMP}/lanes/${lane.id}-dispositions.json validates against apply-dispositions.py's contract (dry-run its validation read-only or replicate the checks): every entry carries unit_id, artifact, disposition, note, provenance; disposition is terminal (accepted | recorded-gap); the note is not a bare honest-residual marker; artifact + unit_id match the coverage ledger row (corpus-idiomatic/cardano-2026-08-29/coverage.jsonl, 53 recorded-gap rows corpus-wide); rows are in the flippable recorded-gap state; no duplicate unit_ids. Zero-recorded-gap reality: R4P2C's file is an empty array and R4P2A's carries one accepted-entry audit record the script's state gate rightly refuses — by design (the controller's F7 gate-fix records this); verify the report says exactly that and no ledger file was touched. Disposition notes are honest — spot-check 5 entries (all, when fewer) against actual route behavior per dimension B. Report claims match the diff; admitted limitations acceptable when true and scoped; hidden ones REJECT-grade.`,
    `D. Register proposal — present and correctly numbered: this wave drafts C: a CBL-41 DON'T amendment; P: a PAS-26 amendment; A: ABA-36 NEW; K: a KRD-29 amendment; L: CLG-28 amendments. Verify numbering freedom at controller HEAD (your worktree's sections/<lang>.md sits at the fork = controller HEAD): the tails are CBL-41, PAS-26, ABA-35, KRD-29, CLG-28; ABA-36 is free; every amendment targets an EXISTING row (CBL-41/PAS-26/KRD-29/CLG-28 landed R4-P1); no id collisions. An amendment that invents its target row, or a new id that collides, is a finding.`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/residual-closure-r4/${lane.slug}/REVIEW.md. First content line exactly \`verdict: ACCEPT\` / \`verdict: REVISE\` / \`verdict: REJECT\` (the merge gate parses it). Body: numbered findings with file:line evidence + severity, checks you ran with output tails, reviewer identity "reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)". Commit ONLY that file on the lane branch (plain message, no trailers).`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary). If the worktree or diff is missing/empty, verdict REJECT with the operational evidence.`,
  ].join("\n");
}

artifact.board("r4p2-review-board", {
  title: "R4-P2 review board",
  key: "lane",
  status: "verdict",
  columns: ["reviewing", "ACCEPT", "REVISE", "REJECT"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Anchor each lane's diff and dispatch the five fresh reviewers in parallel");

const settled = await Promise.allSettled(
  LANE_IDS.map(async (lane) => {
    const wt = worktreeOf(lane.slug);
    const base = await world.run("git", ["-C", wt, "merge-base", "HEAD", INTEGRATION]);
    const count = await world.run("git", ["-C", wt, "rev-list", "--count", `${INTEGRATION}..HEAD`]);
    const anchor = base.exitCode === 0 ? base.stdout.trim() : "";
    const laneCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    if (anchor === "" || laneCommits === 0 || anchor !== FORK_BASE) {
      const verdict: ReviewVerdict = {
        lane: lane.id,
        verdict: "REJECT",
        findings: [anchor !== FORK_BASE && anchor !== ""
          ? `operational: lane branch carries foreign history (merge-base ${anchor.slice(0, 12)} != dispatch base ${FORK_BASE.slice(0, 12)}; commits=${laneCommits})`
          : `operational: no reviewable diff (anchor=${anchor || "unresolved"}, commits=${laneCommits})`],
        evidence: [`merge-base exit ${base.exitCode}: ${base.stderr.trim()}`, `rev-list exit ${count.exitCode}: ${count.stdout.trim()}`],
        dossierPath: "",
        summary: "Nothing to review at a well-formed diff range — controller re-dispatches after correcting the branch.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "r4p2-review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} commits (claimed ${lane.outcome})` }, "r4p2-review-board");
    const verdict = await agent(`${lane.id} re-expression lane reviewer`, {
      system:
        "You are a senior OCaml compiler and UPLC-lowering reviewer with Cardano expertise, reviewing one corpus re-expression lane with fresh eyes. " +
        "You verify every claim you rely on by running the real routes and tests, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "The deliverable is every derived row terminal with honest evidence — a REFRESHED gap note naming the real blocker is finished work; " +
        "a forced flip, an identity sidecar, a byte change to an accepted artifact, or a weakened gate never is. " +
        "If your instructions are impossible to satisfy, escalate rather than soften the verdict.",
    }).ask<ReviewVerdict>(reviewPrompt(lane, anchor));
    report({ lane: lane.id, verdict: verdict.verdict, summary: verdict.summary, findings: verdict.findings.length }, "r4p2-review-board");
    return { ...verdict, lane: lane.id };
  }),
);

phase("Collect verdicts and publish the review summary");

const verdicts = await Promise.all(
  settled.map(async (s, i) => {
    const lane = LANE_IDS[i];
    const base: ReviewVerdict =
      s.status === "fulfilled" ? { ...s.value, lane: lane.id } : {
      lane: lane.id,
      verdict: "REJECT" as const,
      findings: [`operational: the reviewer session failed — ${String(s.reason)}`],
      evidence: [],
      dossierPath: "",
      summary: "Reviewer session failed before returning a verdict; re-dispatch this lane's review.",
    };
    if (base.verdict !== "REJECT") {
      const canonical = `lode/critical-review/residual-closure-r4/${lane.slug}/REVIEW.md`;
      const landed = await world.run("git", ["-C", worktreeOf(lane.slug), "log", "--oneline", "-1", "--", canonical]);
      const shown = await world.run("git", ["-C", worktreeOf(lane.slug), "show", `HEAD:${canonical}`]);
      const m = shown.stdout.match(/^\s*(?:##+\s+)?\**verdict\**\s*[:\-]?\s*\**(ACCEPT|REVISE|REJECT)/im);
      const dossierVerdict = m?.[1] ?? "";
      const ok = landed.exitCode === 0 && landed.stdout.trim() !== "" && shown.exitCode === 0;
      if (!ok || base.dossierPath === "" || dossierVerdict !== base.verdict) {
        return { ...base, verdict: "REJECT" as const,
          findings: [...base.findings,
            base.dossierPath === ""
              ? "operational: verdict returned without a dossierPath"
              : !ok
                ? "operational: dossier not committed at the canonical path on the lane branch"
                : `operational: dossier-at-HEAD verdict line (${dossierVerdict || "none parsed"}) does not match the returned verdict (${base.verdict})`],
          summary: `${base.summary} [downgraded: dossier gate]` };
      }
    }
    return base;
  }),
);
const accept = verdicts.filter((v) => v.verdict === "ACCEPT").length;
const revise = verdicts.filter((v) => v.verdict === "REVISE").length;
const reject = verdicts.filter((v) => v.verdict === "REJECT").length;

await artifact.markdown(
  "r4p2-review-summary",
  [
    `# R4-P2 lane reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers on each lane branch under `lode/critical-review/residual-closure-r4/<slug>/REVIEW.md`. " +
    "ACCEPT lanes await controller merge (then the scripted ledger flip from their dispositions); REVISE lanes get Flash fix rounds with findings attached.",
  ].join("\n"),
  { title: "R4-P2 lane review summary", description: `Independent GLM-5.3 verdicts for the 5 R4-P2 re-expression lanes.`, primary: true },
);

return {
  conclusion:
    `R4-P2 reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. ` +
    `Controller merges ACCEPT lanes serially (the ledger flip runs scripted from their dispositions), dispatches Flash revise rounds for REVISE lanes, dispositions REJECT lanes.`,
  verdicts,
  verified: [
    "each lane's diff anchored at its merge-base with the integration branch, pinned to the R4-P2 dispatch base 483e2800d",
    "lanes with zero commits or foreign history are REJECTed operationally",
    "every non-REJECT verdict's dossier verified committed with a matching verdict line at HEAD",
  ],
  notCovered: [
    "the controller's serialized merge gates (full suite + 17-signature set per merge)",
    "the scripted ledger flip via apply-dispositions.py from the ACCEPT lanes' dispositions files (controller)",
    "the base-set refresh for reg-c07-lexer-columns:15 (the controller finding R4P2L's report §5 records — deterministic at base since the R4P1C merge)",
    "the stage-exit boundary sweep (controller)",
  ],
};
