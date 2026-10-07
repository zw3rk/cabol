// RESIDUAL-CLOSURE 2026-10-05 — R3 wave-1 lane review workflow (MINTING).
// Reviews = GLM-5.3 (non-Flash), fresh context, reviewer never the author.
// Verdicts ACCEPT | REVISE | REJECT; dossiers at
// lode/critical-review/residual-closure-r3/<slug>/REVIEW.md (first content
// line `verdict: …`, merge-gate parseable). Run AFTER r2-authoring settles;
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
/** The controller commit (R3 WO gate fixes) all five R3 worktrees forked from. */
const FORK_BASE = "b23ed93149f14182d88a97927e39a15eeb683f2f";

const LANE_IDS: Array<{ id: string; slug: string; lang: string; wo: string; outcome: string }> = [
  { id: "MC", slug: "mc", lang: "cabol.md", wo: "WO-R3-MC.md", outcome: "shipped" },
  { id: "MP", slug: "mp", lang: "pascard.md", wo: "WO-R3-MP.md", outcome: "shipped" },
  { id: "MA", slug: "ma", lang: "adabasic.md", wo: "WO-R3-MA.md", outcome: "shipped" },
  { id: "MK", slug: "mk", lang: "karda.md", wo: "WO-R3-MK.md", outcome: "shipped" },
  { id: "ML", slug: "ml", lang: "cardalog.md", wo: "WO-R3-ML.md", outcome: "shipped" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string; lang: string; outcome: string }, anchor: string): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL residual-closure campaign, stage R3 wave 1 (the minting purpose). The author was a GLM-5.3-Flash worker in the same worktree; you have never seen its reasoning. Your verdict gates the controller's merge. The worker claims outcome "${lane.outcome}" (per the goal §0.3 law: per-purpose gating, FAM-2 identity from context only, fail-closed wrong-purpose). Ask what would break, not whether it looks good.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-res01). Diff range: ${anchor}..HEAD (the lane's commits only). You are a reviewer: run read-only checks, routes and scoped tests in the worktree; write EXACTLY ONE new file (the dossier). Do not edit code, do not fix anything, do not push.`,
    ``,
    `Read first:`,
    `1. ${wt}/${CAMP}/work-orders/COMMON-LAWS.md — binding lane laws.`,
    `2. ${wt}/${CAMP}/work-orders/${lane.wo} — the mission (retire-or-record-with-design per the R10 lesson — never patched-around), method constraints, ACL, definition of done.`,
    `3. The report ${wt}/${CAMP}/lanes/${lane.id}-REPORT.md (read AFTER skimming the diff, so it cannot anchor you).`,
    `4. Register rows the WO/report cite: ${wt}/lode/language-family/corpus-translation-2026-09-17/sections/${lane.lang}.md.`,
    ``,
    `Review dimensions (all four, with evidence):`,
    `A. Law compliance — diff touches ONLY the WO ACL paths plus the report (and your dossier). Pinned-test updates are sanctioned ONLY as capability flips: the pinned law was superseded by this wave (e.g. MINTING CONTEXT now sanctioned where ABAS-E2280 pinned its refusal), and the flip must move the pin to the still-refused posture with identical code/line/column/assertion strength — never delete or weaken it (MA's two CERTIFYING pin moves, ML's and MP's digest re-pins, MK's wording assertion update are the disclosed instances; each must appear in the report's disclosures with its before/after). Fixture pins byte-identical; five locked-fixture route exits 0 before/after. No attribution trailers; no push; corpus ledgers untouched (R3 owns no corpus rows).`,
    `B. Outcome honesty — verify the claimed outcome is TRUE:`,
    `   - shipped: the minting boundary genuinely exists with value-level semantics. Run the lane's accept/reject evidence yourself (its new suite; individually green cases where claimed); probe WRONG-PURPOSE fail-closed on your own shape (a spending-purpose program against the minting surface rejects located; malformed ScriptInfo shapes reject); verify FAM-2 — note MK's datum-declared policy id is the SANCTIONED context-derived shape (the minting ScriptInfo Constr 0 payload read through the declared record's field 0), not a literal violation. Lane-specific: MK — verify the TWO-STEP order as two separately-gated commits in git history (policy-leg commit green and committed BEFORE the combinator commit, per the WO's NEVER-both-at-once law) and K1's no-export postures still refuse E2832; MP — verify the Menhir grammar-conflict census claim (states/conflicts counts at base vs change) and the FC04 Canonical_v2 control still exits 0; ML — verify ZERO grammar/lexer changes and compile still CLOG-LOCKED-ROUTE (CLG-25 posture untouched); MC — verify the wrong-purpose CURRENT-* refusals are located and the additive-only compile-exit matrix claim; MA — verify the DIM-under-minting refusal pin and the GEN-10 empty-CONTEXT guards. A shipped claim without value-level semantics is REJECT-grade.`,
    `   - the failure-set gate (REQUIRED for ALL five lanes — every R3 lane has an executable diff): rerun the full serialized suite (DUNE_CACHE=enabled direnv exec . dune test -j 1) and compare the failing-signature set against ${CAMP}/base-test-failures.txt (17 signatures, 0 NEW; one rerun discriminates flakes — NOTE the known load-sensitive driver-d2/d3 route-timeout flake class recorded by lane CL: A/B at the base commit if you see one; reg-c07 is collision-sensitive).`,
    `C. Implementation correctness — read the full code diff: fail-closed on malformed data, exact-position diagnostics, no silent acceptances, existing tests extended never weakened (any pinned-test change must be a disclosed capability flip per dimension A). Watch the worker-disclosed incidents: MC's transient golden-fixture overwrite (verify the tree is clean and the incident story is honest), MP's eager-purpose reset fix (verify the fixed tree is what was measured), MA's claiming shape-narrowness (verify the additive-only guards), MK's wording drift (verify the updated XR pin keeps assertion strength), ML's E2512 message widening (code/span/verdicts unchanged).`,
    `D. Test quality + report honesty — value-level tests real and green (run the lane's scoped suite yourself); report claims match the diff; admitted limitations acceptable when true and scoped; hidden ones REJECT-grade. REGISTER PROPOSAL present and correctly numbered against the register tail (current tails: KRD-26, CBL-38, CLG-25, ABA-30, PAS-24 — MC drafts CBL-39, MA drafts ABA-31, MK drafts KRD-27, ML drafts CLG-26 (and amends CLG-15): verify each is free and non-colliding at the controller HEAD; MP amends the EXISTING PAS-11 row — no new PAS number is expected).`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/residual-closure-r3/${lane.slug}/REVIEW.md. First content line exactly \`verdict: ACCEPT\` / \`verdict: REVISE\` / \`verdict: REJECT\` (the merge gate parses it). Body: numbered findings with file:line evidence + severity, checks you ran with output tails, reviewer identity "reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)". Commit ONLY that file on the lane branch (plain message, no trailers).`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary). If the worktree or diff is missing/empty, verdict REJECT with the operational evidence.`,
  ].join("\n");
}

artifact.board("r3-review-board", {
  title: "R3 minting review board",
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
          ? `operational: lane branch carries foreign history (merge-base ${anchor.slice(0, 12)} != fork commit ${FORK_BASE.slice(0, 12)}; commits=${laneCommits})`
          : `operational: no reviewable diff (anchor=${anchor || "unresolved"}, commits=${laneCommits})`],
        evidence: [`merge-base exit ${base.exitCode}: ${base.stderr.trim()}`, `rev-list exit ${count.exitCode}: ${count.stdout.trim()}`],
        dossierPath: "",
        summary: "Nothing to review at a well-formed diff range — controller re-dispatches after correcting the branch.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "r3-review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} commits (claimed ${lane.outcome})` }, "r3-review-board");
    const verdict = await agent(`${lane.id} lane reviewer`, {
      system:
        "You are a senior OCaml compiler and UPLC-lowering reviewer with Cardano expertise, reviewing one purpose-boundary lane with fresh eyes. " +
        "You verify every claim you rely on by running the real routes and tests, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "A per-purpose fail-closed boundary with FAM-2 identity is the deliverable; a silently-true policy, wrong-purpose acceptance, or weakened pin never is. " +
        "If your instructions are impossible to satisfy, escalate rather than soften the verdict.",
    }).ask<ReviewVerdict>(reviewPrompt(lane, anchor));
    report({ lane: lane.id, verdict: verdict.verdict, summary: verdict.summary, findings: verdict.findings.length }, "r3-review-board");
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
      const canonical = `lode/critical-review/residual-closure-r3/${lane.slug}/REVIEW.md`;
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
  "r3-review-summary",
  [
    `# R3 minting lane reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers on each lane branch under `lode/critical-review/residual-closure-r3/<slug>/REVIEW.md`. " +
    "ACCEPT lanes await controller merge; REVISE lanes get Flash fix rounds with findings attached.",
  ].join("\n"),
  { title: "R3 minting lane review summary", description: `Independent GLM-5.3 verdicts for the 5 R3 minting lanes.`, primary: true },
);

return {
  conclusion:
    `R3 minting reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. ` +
    `Controller merges ACCEPT lanes serially, dispatches Flash revise rounds for REVISE lanes, dispositions REJECT lanes.`,
  verdicts,
  verified: [
    "each lane's diff anchored at its merge-base with the integration branch, pinned to the R3 fork commit",
    "lanes with zero commits or foreign history are REJECTed operationally",
    "every non-REJECT verdict's dossier verified committed with a matching verdict line at HEAD",
  ],
  notCovered: [
    "the controller's serialized merge gates (full suite + 17-signature set per merge)",
    "the stage-exit boundary sweep (controller)",
  ],
};
