// GAP-CLOSURE 2026-10-03 — W3 lane review workflow (P3: X-R rewarding + G-B bitwise).
// Provider law (goal §1): reviews = GLM-5.3 (non-Flash), fresh context,
// reviewer never the author (authors were GLM-5.3-Flash workers). Verdicts
// ACCEPT | REVISE | REJECT with evidence; dossiers committed on each lane
// branch at lode/critical-review/gap-closure-w3/<lane>/REVIEW.md and merged
// by the controller with the lane. Run AFTER the W1 authoring workflow
// settles; subagent_model must be account:zai-individual-coding-plan/GLM-5.3.

interface ReviewVerdict {
  /** Lane id as dispatched, e.g. "V-C". */
  lane: string;
  /** ACCEPT = merge as-is; REVISE = fixable findings attached; REJECT = fundamental flaw. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** Numbered findings; empty for a clean ACCEPT. */
  findings: string[];
  /** One sentence per check actually run (commands + what they showed). */
  evidence: string[];
  /** Absolute path of the committed dossier inside the lane worktree. */
  dossierPath: string;
  /** 2-3 sentence overall judgement in the controller's language (English). */
  summary: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/gap-closure-2026-10-03";
const INTEGRATION = "integration/corpus-idiomatic-translation-20260917";

const LANE_IDS: Array<{ id: string; slug: string; lang: string; wo: string }> = [
  { id: "XR-cabol", slug: "xr-cabol", lang: "cabol.md", wo: "WO-XR-cabol.md" },
  { id: "XR-pascard", slug: "xr-pascard", lang: "pascard.md", wo: "WO-XR-pascard.md" },
  { id: "XR-adabasic", slug: "xr-adabasic", lang: "adabasic.md", wo: "WO-XR-adabasic.md" },
  { id: "XR-karda", slug: "xr-karda", lang: "karda.md", wo: "WO-XR-karda.md" },
  { id: "XR-cardalog", slug: "xr-cardalog", lang: "cardalog.md", wo: "WO-XR-cardalog.md" },
  { id: "GB-cabol", slug: "gb-cabol", lang: "cabol.md", wo: "WO-GB-cabol.md" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-gap01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string; lang: string }, anchor: string, reportFile: string): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL family gap-closure campaign. The author was a GLM-5.3-Flash worker in the same worktree; you have never seen its reasoning. Your verdict gates the controller's merge. Be rigorous — a wrong ACCEPT lands broken surface in five languages; a wrong REVISE wastes a round. Ask what would break, not whether it looks good.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-gap01). Diff range to review: ${anchor}..HEAD (the lane's commits only). You are a reviewer: you may run read-only checks and tests in the worktree, and you write EXACTLY ONE new file (the dossier, below). Do not edit code, do not fix anything, do not push.`,
    ``,
    `Read first:`,
    `1. ${wt}/${CAMP}/work-orders/COMMON-LAWS.md — the binding lane laws (ACL, additive-only, build discipline, fixture pins, report contract).`,
    `2. ${wt}/${CAMP}/work-orders/${lane.wo} — the lane's mission, design constraints, ACL, definition of done.`,
    `3. ${wt}/${CAMP}/lanes/${lane.id.replace("-", "")}-REPORT.md — the author's self-report (read it AFTER you have skimmed the diff, so it cannot anchor you).`,
    `4. The style-guide register for context: ${wt}/lode/language-family/corpus-translation-2026-09-17/sections/${lane.lang}.md.`,
    ``,
    `Review dimensions (all four, with evidence):`,
    `A. Law compliance — the diff touches ONLY the ACL paths (plus the report file and your dossier). ACL amendments: the controller may authorize a scoped out-of-WO path mid-lane via an escalation ruling; the lane's report must carry a clearly marked ACL-amendments entry (section or callout) citing the controller ruling id — verify every such path is listed there, confirm the cited ruling against the controller-side record (the amended work order on the integration branch, readable as git -C <worktree> show integration/corpus-idiomatic-translation-20260917:lode/language-family/gap-closure-2026-10-03/work-orders/WO-<id>.md style paths — note the worktree's own WO copy predates mid-lane amendments), and check the diff stays within WO-ACL ∪ documented amendments; anything outside both, or an amendment whose ruling cannot be located controller-side, is a REJECT-grade finding. The five locked fixtures keep their bytes and their recorded route rejections (run the COMMON-LAWS fixture pin check yourself and quote the digests/exits); no attribution trailers in the lane's commits (git log); no push (branch is local); campaign ledgers and corpus paths untouched.`,
    `B. Standard additive-only law for these P3 lanes (rewarding/bitwise are ADDITIONS; the sweep must HOLD everything incl. the banked Q-R flips; XR-cardalog's IMPROVE->HOLD label shift is the re-banked ledger, not regression). Also verify: purpose-boundary gating is per-purpose (rewarding accepts, wrong-purpose rejects BOTH directions), identity stays context-only (FAM-2), and GB's legacy AND/OR/XOR-BYTESTRING spellings keep byte-exact lowering (the blaster theorem corpus pins them).
   Additive-only — inspect the grammar/parser changes:: the locked fixture parses/checks exit 0 and IMPROVE sweep verdicts are the expected direction. What must NOT change: the five fixture BYTES (pins), the FC00–FC07 canonical sets' outcomes, currently-clean corpus rows (spot-check), and every pinned test. Verify the acceptance is PER-FORM gated (no blanket mode flag), non-locked-surface rejections still reject located (spot-check three malformed programs), and — for cabol — the substrate ACL amendment dwfq-2d399863-1 is honored (src/parser + minimal cps; the report carries the amendment record).
   Additive-only (grammar): inspect the grammar/parser changes: a program that was rejected before is still rejected unless it uses the new forms; existing forms keep their exact meaning; no positional renumbering. Spot-check by parsing 3-5 pre-existing ${lane.lang} corpus artifacts from ${CTRL}/examples/corpus-idiomatic/cardano-2026-08-29/ (read-only; pick units whose language is ${lane.lang}) and confirming exits match the recorded baseline, which is recorded per unit in that unit's VERIFICATION.md (route behavior unchanged).`,
    `C. Implementation correctness — read the full diff. For each new form: does the lowering do what the report's semantics table claims? Fail-closed on malformed data? Exact-position diagnostics on the error paths the WO demands? Look for silent fallbacks, swallowed errors, weakened existing tests (git diff on test files must show extensions, never reductions).`,
    `D. Test quality — the WO's value-level test requirement: concrete-case semantic assertions (not structural smoke), located-diagnostic tests, goldens where the WO demands them. RUN the lane's language-scoped tests yourself (DUNE_CACHE=enabled direnv exec . dune test -j 1 <scope> in the worktree — find the right scope target from the test files touched) and record the tail output. The controller separately runs the full serialized suite at merge; do not run the whole repo suite.`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/gap-closure-w3/${lane.slug}/REVIEW.md containing: verdict, numbered findings each with file:line evidence and severity (blocking / minor), the checks you ran with output tails, and the reviewer identity line "reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)". Commit ONLY that file on the lane branch (plain commit message, no attribution trailers): e.g. git -C ${wt} add lode/critical-review/gap-closure-w3/${lane.slug}/REVIEW.md && git -C ${wt} commit -m "gap-closure(w3): ${lane.id} lane review — <verdict>".`,
    ``,
    `Read the author's report at ${reportFile} and judge its honesty: the report is a mandatory deliverable — if it is MISSING, that is itself a REJECT-grade violation of the return contract (a missing report hides everything). Admitted limitations are acceptable when genuinely true and scoped; hidden ones (found in the diff but not reported) are REJECT-grade.`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary). If the worktree or diff is missing/empty, verdict REJECT with the operational evidence.`,
  ].join("\n");
}

artifact.board("review-board", {
  title: "W3 lane review board",
  key: "lane",
  status: "verdict",
  columns: ["reviewing", "ACCEPT", "REVISE", "REJECT"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Anchor each lane's diff and dispatch the six W3 fresh reviewers in parallel");

const settled = await Promise.allSettled(
  LANE_IDS.map(async (lane) => {
    const wt = worktreeOf(lane.slug);
    const base = await world.run("git", ["-C", wt, "merge-base", "HEAD", INTEGRATION]);
    const count = await world.run("git", ["-C", wt, "rev-list", "--count", `${INTEGRATION}..HEAD`]);
    const anchor = base.exitCode === 0 ? base.stdout.trim() : "";
    const laneCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    if (anchor === "" || laneCommits === 0) {
      const verdict: ReviewVerdict = {
        lane: lane.id,
        verdict: "REJECT",
        findings: [`operational: no reviewable diff (anchor=${anchor || "unresolved"}, commits=${laneCommits})`],
        evidence: [`merge-base exit ${base.exitCode}: ${base.stderr.trim()}`, `rev-list exit ${count.exitCode}: ${count.stdout.trim()}`],
        dossierPath: "",
        summary: "Nothing to review — the lane left no commits on its branch.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} commits` }, "review-board");
    const verdict = await agent(`${lane.id} lane reviewer`, {
      system:
        "You are a senior OCaml compiler reviewer with Cardano UPLC expertise, reviewing one implementation lane with fresh eyes. " +
        "You verify every claim you rely on by running the real commands, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "If your instructions are impossible to satisfy, escalate rather than soften the verdict.",
    }).ask<ReviewVerdict>(reviewPrompt(lane, anchor, `${wt}/${CAMP}/lanes/${lane.id.replace("-", "")}-REPORT.md`));
    report(
      {
        lane: lane.id,
        verdict: verdict.verdict,
        summary: verdict.summary,
        findings: verdict.findings.length,
      },
      "review-board",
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
    // Deterministic dossier check: the reviewer claims dossierPath — verify the
    // file really landed on the lane branch (an ACCEPT without a dossier is not
    // an ACCEPT the controller can merge).
    if (base.verdict !== "REJECT") {
      const canonical = `lode/critical-review/gap-closure-w3/${lane.slug}/REVIEW.md`;
      const landed = await world.run("git", [
        "-C", worktreeOf(lane.slug), "log", "--oneline", "-1", "--", canonical,
      ]);
      const ok = landed.exitCode === 0 && landed.stdout.trim() !== "";
      if (!ok || base.dossierPath === "") {
        return { ...base, verdict: "REJECT" as const,
          findings: [...base.findings, base.dossierPath === ""
            ? "operational: verdict returned without a dossierPath"
            : "operational: dossier not committed at the canonical path on the lane branch"],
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
  "w3-review-summary",
  [
    `# Q-R lane reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers are committed on each lane branch under `lode/critical-review/gap-closure-w3/<lane>/REVIEW.md`. " +
      "ACCEPT lanes await controller merge; REVISE lanes get a fresh Flash fix round with the findings attached; " +
      "REJECT lanes return to the controller for disposition.",
  ].join("\n"),
  {
    title: "W3 lane review summary",
    description: `Independent GLM-5.3 verdicts for the ${LANE_IDS.length} W2 implementation lanes.`,
    primary: true,
  },
);

return {
  conclusion:
    `Q-R reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. ` +
    `Controller merges ACCEPT lanes serially (full build + suite + fixture pins + sweep delta each), dispatches Flash revise rounds for REVISE lanes, and dispositions REJECT lanes.`,
  verdicts,
  verified: [
    "the script anchored each lane's diff at its merge-base with the integration branch before dispatch",
    "lanes with zero commits are REJECTed operationally without wasting a reviewer",
    "every non-REJECT verdict's dossier was verified committed on the lane branch via git log",
  ],
  notCovered: [
    "the controller's serialized merge gates (full dune test -j 1 per merge) — reviewers ran language-scoped tests only",
  ],
};
