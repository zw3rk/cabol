// RESIDUAL-CLOSURE 2026-10-05 — R1 lane review workflow.
// Provider law (goal §1): reviews = GLM-5.3 (non-Flash), fresh context,
// reviewer never the author (authors were GLM-5.3-Flash workers). Verdicts
// ACCEPT | REVISE | REJECT with evidence; dossiers committed on each lane
// branch at lode/critical-review/residual-closure-r1/<slug>/REVIEW.md and
// merged by the controller with the lane. Run AFTER the R1 authoring
// workflow settles; subagent_model must be account:zai-individual-coding-plan/GLM-5.3.

interface ReviewVerdict {
  /** Lane id as dispatched, e.g. "K1". */
  lane: string;
  /** ACCEPT = merge as-is; REVISE = fixable findings attached; REJECT = fundamental flaw or dishonest reporting. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** Numbered findings; empty for a clean ACCEPT. */
  findings: string[];
  /** One sentence per check actually run (commands + what they showed). */
  evidence: string[];
  /** Absolute path of the committed dossier inside the lane worktree. */
  dossierPath: string;
  /** 2-3 sentence overall judgement. */
  summary: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";
const INTEGRATION = "integration/corpus-idiomatic-translation-20260917";
/** The R0 baseline commit all 12 lane worktrees forked from. A lane whose
 *  merge-base with the integration branch is NOT this commit has merged
 *  foreign history into its branch — its diff range is not reviewable as
 *  "the lane's commits only" and the review is operational-REJECTed. */
const FORK_BASE = "c28eeb4ee044e34706779015c5a73eda0e7ca6da";

const LANE_IDS: Array<{ id: string; slug: string; lang: string; wo: string }> = [
  { id: "K1", slug: "k1", lang: "karda.md", wo: "WO-K1.md" },
  { id: "K2", slug: "k2", lang: "karda.md", wo: "WO-K2.md" },
  { id: "K3", slug: "k3", lang: "karda.md", wo: "WO-K3.md" },
  { id: "K4", slug: "k4", lang: "karda.md", wo: "WO-K4.md" },
  { id: "L1", slug: "l1", lang: "cardalog.md", wo: "WO-L1.md" },
  { id: "L2A", slug: "l2a", lang: "cardalog.md", wo: "WO-L2a.md" },
  { id: "L2B", slug: "l2b", lang: "cardalog.md", wo: "WO-L2b.md" },
  { id: "C1", slug: "c1", lang: "cabol.md", wo: "WO-C1.md" },
  { id: "C2", slug: "c2", lang: "cabol.md", wo: "WO-C2.md" },
  { id: "CD", slug: "cd", lang: "cabol.md", wo: "WO-CD.md" },
  { id: "A1", slug: "a1", lang: "adabasic.md", wo: "WO-A1.md" },
  { id: "P1", slug: "p1", lang: "pascard.md", wo: "WO-P1.md" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string; lang: string }, anchor: string): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL family residual-closure campaign. The author was a GLM-5.3-Flash worker in the same worktree; you have never seen its reasoning. Your verdict gates the controller's merge. Be rigorous — a wrong ACCEPT bakes a forced flip or a hidden capability gap into the corpus ledger; a wrong REVISE wastes a round. Ask what would break, not whether it looks good.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-res01). Diff range to review: ${anchor}..HEAD (the lane's commits only). You are a reviewer: you may run read-only checks, routes and scoped tests in the worktree, and you write EXACTLY ONE new file (the dossier, below). Do not edit code, do not fix anything, do not push.`,
    ``,
    `Read first:`,
    `1. ${wt}/${CAMP}/work-orders/COMMON-LAWS.md — the binding lane laws (terminal-state success law, amended protection law, ACL, build discipline, fixture pins, report + dispositions contract).`,
    `2. ${wt}/${CAMP}/work-orders/${lane.wo} — the lane's rows, class guidance, exact ACL, definition of done.`,
    `3. The author's report at ${wt}/${CAMP}/lanes/${lane.id}-REPORT.md and dispositions at ${wt}/${CAMP}/lanes/${lane.id}-dispositions.json (read them AFTER skimming the diff, so they cannot anchor you).`,
    `4. Style-guide register for context: ${wt}/lode/language-family/corpus-translation-2026-09-17/sections/${lane.lang}.md, and the class cards for your rows: ${wt}/lode/language-family/gap-closure-2026-10-03/residuals-report.html.`,
    ``,
    `Review dimensions (all four, with evidence):`,
    `A. Law compliance — the diff touches ONLY the WO's ACL paths plus the report, the dispositions file, and your dossier. The AMENDED protection law governs: the lane's OWN row artifacts under examples/corpus-idiomatic/cardano-2026-08-29/ are rewritable (each touched unit gets a provenance note under a lane-keyed heading \`## R1 ${lane.id} provenance\` in its VERIFICATION.md); anything else under examples/ or corpus-idiomatic/ touched by the diff is REJECT-grade. The five locked fixtures keep bytes AND route exits (all five PASS their routes at this campaign's base — run the COMMON-LAWS fixture check yourself and quote digests/exits). No attribution trailers (git log); no push; the 516 accepted rows untouched (diff an artifact you do not own = REJECT).`,
    `B. Terminal-state correctness — for EVERY row in the dispositions file:`,
    `   - disposition accepted: run the route on the artifact yourself (cabol/pascard/adabasic \`parse\`, karda/cardalog \`check\` — DUNE_CACHE=enabled direnv exec . dune exec <lang> -- <verb> <artifact> in the worktree); exit 0 required, and the rewrite must PRESERVE the contract's semantic intent — compare against the original (git -C ${wt} show ${anchor}:<repo-relative-artifact-path>; some ledger rows carry ABSOLUTE artifact paths — strip the worktree prefix so git show resolves); a rewrite that parses by DELETING the failing validation logic is a forced flip (REJECT-grade); a faithful re-expression in the sanctioned spelling is the deliverable. Provenance note present under the lane-keyed heading.`,
    `   - disposition recorded-gap: the artifact still refuses (route exit 1, located diagnostic) and the note names the EXACT blocking form (a class/construct + the register row or campaign stage that owns it) — a diagnostic dump, a bare "honest residual", or a vague "unsupported" is NOT terminal and is a finding.`,
    `   - the dispositions file matches the report and the diff (no row claimed accepted that the diff doesn't re-express; no touched row left out of the file).`,
    `C. Implementation correctness (lanes that shipped surface — e.g. aggregate relations, the int_of_string defect fix): read the full code diff. Fail-closed on malformed data, exact-position diagnostics, no silent acceptances, existing tests extended never weakened (git diff on test files must show additions, not reductions). For the defect lane: the compiler must never crash on source text — test the exact literal, the boundaries, and the located refusal/Z-parse semantics.`,
    `D. Test quality + honesty — value-level tests for new surface (concrete-case semantics, not structural smoke), the language-scoped test dir green (RUN it: DUNE_CACHE=enabled direnv exec . dune test -j 1 <language scope> in the worktree; record the tail). The report and dispositions are MANDATORY deliverables — missing = REJECT-grade. Admitted limitations are acceptable when genuinely true and scoped; hidden ones (found in the diff but not reported) are REJECT-grade. A plainly recorded correct posture PASSES review; a forced flip NEVER does.`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/residual-closure-r1/${lane.slug}/REVIEW.md. The dossier's FIRST content line must be exactly \`verdict: ACCEPT\` / \`verdict: REVISE\` / \`verdict: REJECT\` (the controller's merge gate parses that line mechanically — a prose-only verdict fails the gate). Below it: numbered findings each with file:line evidence and severity (blocking / minor), the checks you ran with output tails, and the reviewer identity line "reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)". Commit ONLY that file on the lane branch (plain commit message, no attribution trailers): git -C ${wt} add lode/critical-review/residual-closure-r1/${lane.slug}/REVIEW.md && git -C ${wt} commit -m "residual-closure(r1): ${lane.id} lane review — <verdict>".`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary). If the worktree or diff is missing/empty, verdict REJECT with the operational evidence.`,
  ].join("\n");
}

artifact.board("r1-review-board", {
  title: "R1 lane review board",
  key: "lane",
  status: "verdict",
  columns: ["reviewing", "ACCEPT", "REVISE", "REJECT"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Anchor each lane's diff and dispatch the twelve fresh reviewers in parallel");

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
          ? `operational: lane branch carries foreign history (merge-base ${anchor.slice(0, 12)} != fork commit ${FORK_BASE.slice(0, 12)}; commits=${laneCommits}) — the diff range is not "the lane's commits only"`
          : `operational: no reviewable diff (anchor=${anchor || "unresolved"}, commits=${laneCommits})`],
        evidence: [`merge-base exit ${base.exitCode}: ${base.stderr.trim()}`, `rev-list exit ${count.exitCode}: ${count.stdout.trim()}`],
        dossierPath: "",
        summary: "Nothing to review at a well-formed diff range — controller re-dispatches after correcting the branch.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "r1-review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} commits` }, "r1-review-board");
    const verdict = await agent(`${lane.id} lane reviewer`, {
      system:
        "You are a senior OCaml compiler and contract-semantics reviewer with Cardano UPLC expertise, reviewing one residual lane with fresh eyes. " +
        "You verify every claim you rely on by running the real routes and tests, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "A correct refusal recorded with its law is good work; a forced acceptance is never acceptable. If your instructions are impossible to satisfy, escalate rather than soften the verdict.",
    }).ask<ReviewVerdict>(reviewPrompt(lane, anchor));
    report(
      {
        lane: lane.id,
        verdict: verdict.verdict,
        summary: verdict.summary,
        findings: verdict.findings.length,
      },
      "r1-review-board",
    );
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
    // Deterministic dossier check: an ACCEPT/REVISE without a dossier
    // committed at the canonical path is not a verdict the controller can
    // act on — and the dossier AT HEAD must carry the same verdict line the
    // reviewer returned (guards against a stale round-1 dossier satisfying
    // an existence-only check on a re-run).
    if (base.verdict !== "REJECT") {
      const canonical = `lode/critical-review/residual-closure-r1/${lane.slug}/REVIEW.md`;
      const landed = await world.run("git", [
        "-C", worktreeOf(lane.slug), "log", "--oneline", "-1", "--", canonical,
      ]);
      const shown = await world.run("git", [
        "-C", worktreeOf(lane.slug), "show", `HEAD:${canonical}`,
      ]);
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
                : `operational: dossier-at-HEAD verdict line (${dossierVerdict || "none parsed"}) does not match the returned verdict (${base.verdict}) — stale dossier or uncommitted round`],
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
  "r1-review-summary",
  [
    `# R1 lane reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers are committed on each lane branch under `lode/critical-review/residual-closure-r1/<slug>/REVIEW.md`. " +
    "ACCEPT lanes await controller merge (lane-merge.sh serial gates); REVISE lanes get a fresh Flash fix round with the findings attached; " +
    "REJECT lanes return to the controller for disposition.",
  ].join("\n"),
  {
    title: "R1 lane review summary",
    description: `Independent GLM-5.3 verdicts for the 12 R1 residual lanes (102 rows).`,
    primary: true,
  },
);

return {
  conclusion:
    `R1 reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. ` +
    `Controller merges ACCEPT lanes serially (lane-merge.sh: build + failure-set suite + fixture pins + language sweep each), dispatches Flash revise rounds for REVISE lanes, and dispositions REJECT lanes. ` +
    `Ledger flips apply scripted from dispositions at stage exit.`,
  verdicts,
  verified: [
    "the script anchored each lane's diff at its merge-base with the integration branch before dispatch",
    "lanes with zero commits are REJECTed operationally without wasting a reviewer",
    "every non-REJECT verdict's dossier was verified committed on the lane branch via git log",
  ],
  notCovered: [
    "the controller's serialized merge gates (full dune test -j 1 + 17-signature failure set per merge) — reviewers ran language-scoped tests only",
    "the cross-lane full 770-row boundary sweep at stage exit (controller)",
  ],
};
