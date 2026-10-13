// RESIDUAL-CLOSURE 2026-10-05 — R4 census-class lane review workflow.
// Six fresh-context GLM-5.3 reviewers on the RE-BASED lanes (each merged
// the landed head a0cb5da33). Reviews = GLM-5.3 (non-Flash), reviewer
// never the author. Verdicts ACCEPT | REVISE | REJECT; dossiers at
// lode/critical-review/residual-closure-r4/<slug>/REVIEW.md (first
// content line `verdict: …`, merge-gate parseable).

interface ReviewVerdict {
  lane: string;
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  findings: string[];
  evidence: string[];
  dossierPath: string;
  summary: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const LANDED_BASE = "a0cb5da33ee3d0fd0a000cdc2703ab4097e77bd9";

const LANE_IDS: Array<{ id: string; slug: string; wo: string }> = [
  { id: "R4CL", slug: "r4cl", wo: "WO-R4C-CL.md" },
  { id: "R4MV", slug: "r4mv", wo: "WO-R4C-MV.md" },
  { id: "R4MO", slug: "r4mo", wo: "WO-R4C-MO.md" },
  { id: "R4RI", slug: "r4ri", wo: "WO-R4C-RI.md" },
  { id: "R4PI", slug: "r4pi", wo: "WO-R4C-PI.md" },
  { id: "R4BS", slug: "r4bs", wo: "WO-R4C-BS.md" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string }): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL residual-closure campaign, stage R4 census-class wave. The authors were GLM-5.3-Flash workers; you have never seen their reasoning. Your verdict gates the controller's merge. Ask what would break, not whether it looks good.`,
    ``,
    `Worktree: ${wt} (branch family/${lane.slug}-res01). Review scope: the lane's own commits (landed-head..HEAD — the lane merged ${LANDED_BASE} in a two-parent merge; the landing side is upstream, already-landed content, NOT under review; the LANE side is your object). You are a reviewer: run read-only checks, routes and scoped tests; write EXACTLY ONE new file (the dossier). Do not edit code, do not push.`,
    ``,
    `Read first:`,
    `1. ${wt}/lode/language-family/residual-closure-2026-10-05/work-orders/COMMON-LAWS.md.`,
    `2. ${wt}/lode/language-family/residual-closure-2026-10-05/work-orders/${lane.wo} — census method, ship-or-record law, protection law, ACL, DoD.`,
    `3. The report ${wt}/lode/language-family/residual-closure-2026-10-05/lanes/${lane.id}-REPORT.md including its dated RE-BASE section (AFTER skimming the diff).`,
    ``,
    `Dimensions (all four, with evidence):`,
    `A. Law compliance — the lane-side diff touches ONLY the WO ACL paths (all five languages' src/test + cabol substrate + the derived rows' docs/artifacts/sidecars + report + dispositions); ACCEPTED-row artifact bytes frozen; the five locked fixtures keep the LANDED pins (cabol = 8d249a7e...) and route exits 0; no trailers; never pushed; corpus ledgers untouched. Pinned-test changes only as disclosed capability flips (refusal pins keep posture; digest/API re-pins keep surface).`,
    `B. Outcome honesty — re-derive a census sample (>=8 rows with the lane's stated subject test; check exclusions carry reasons); re-run the lane's key value-level tests yourself; probe at least one shipped surface per shipping language (accept + located refusal); verify recorded postures name the exact missing form + unblocking condition; dispositions JSON contract-valid (rare flips need route evidence; note refreshes need real blockers).`,
    `C. RE-BASE FIDELITY (this wave's special dimension) — read the lane's merge commit of ${LANDED_BASE}: verify conflict resolutions preserved BOTH sides (the landing's purpose-paragraph/ep_*/module-split migration AND the lane's ship — e.g. ports onto Locked_*/find_intrinsic keep diagnostics/messages/arities); verify the report's dated re-base section documents conflicts + gates re-run on the MERGED tree; re-run one gate yourself (build + one language sweep). The 18-signature base record's 4 upstream-fixed signatures (adabasic-installed-api 0/1/8 + pascard-pc03) are landing improvements — absence is a PASS; reg-c07:15 absence likewise (TMPDIR class). Driver-d2/d3 contention signatures need one-rerun discrimination (solo/quiet-window).`,
    `D. Report + register — report claims match the diff; admitted limitations true and scoped; hidden ones REJECT-grade; REGISTER PROPOSAL present with the lane's drafted number + content named (this wave RACES numbers across lanes — CBL-42/PAS-27/ABA-37/KRD-30/CLG-29 proposed by several lanes for different content; the controller assigns finals — your dossier names what THIS lane drafted).`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/residual-closure-r4/${lane.slug}/REVIEW.md — FIRST content line exactly \`verdict: ACCEPT\` / \`verdict: REVISE\` / \`verdict: REJECT\`. Body: numbered findings with file:line + severity, your runs with tails, identity "reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)". Commit ONLY that file (plain message, no trailers).`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary).`,
  ].join("\n");
}

artifact.board("r4classes-review-board", {
  title: "R4 census-class review board",
  key: "lane",
  status: "verdict",
  columns: ["reviewing", "ACCEPT", "REVISE", "REJECT"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Anchor each lane and dispatch the six fresh reviewers in parallel");

const settled = await Promise.allSettled(
  LANE_IDS.map(async (lane) => {
    const wt = worktreeOf(lane.slug);
    const base = await world.run("git", ["-C", wt, "merge-base", "HEAD", LANDED_BASE]);
    const ahead = await world.run("git", ["-C", wt, "rev-list", "--count", `${LANDED_BASE}..HEAD`]);
    const anchor = base.exitCode === 0 ? base.stdout.trim().slice(0, 12) : "";
    const laneCommits = ahead.exitCode === 0 ? parseInt(ahead.stdout.trim(), 10) || 0 : 0;
    if (anchor !== LANDED_BASE.slice(0, 12) || laneCommits === 0) {
      const verdict: ReviewVerdict = {
        lane: lane.id,
        verdict: "REJECT",
        findings: [`operational: no reviewable lane diff (anchor=${anchor || "unresolved"}, commits=${laneCommits})`],
        evidence: [`merge-base exit ${base.exitCode}: ${base.stderr.trim()}`, `rev-list exit ${ahead.exitCode}: ${ahead.stdout.trim()}`],
        dossierPath: "",
        summary: "Controller re-dispatches after correcting the branch.",
      };
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "r4classes-review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} lane commits (re-based)` }, "r4classes-review-board");
    const verdict = await agent(`${lane.id} census-class lane reviewer`, {
      system:
        "You are a senior OCaml compiler and Cardano-lowering reviewer with corpus-semantics expertise, reviewing one census-class lane (authored, then re-based onto a landed upstream head) with fresh eyes. " +
        "You verify every claim you rely on by running the real routes and tests, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "A named honest posture is finished work; a forced flip, a dropped upstream migration, or a weakened gate never is.",
    }).ask<ReviewVerdict>(reviewPrompt(lane));
    report({ lane: lane.id, verdict: verdict.verdict, summary: verdict.summary, findings: verdict.findings.length }, "r4classes-review-board");
    return { ...verdict, lane: lane.id };
  }),
);

phase("Collect verdicts and publish the review summary");

const verdicts = await Promise.all(
  settled.map(async (s, i) => {
    const lane = LANE_IDS[i];
    const base: ReviewVerdict =
      s.status === "fulfilled" ? s.value : {
      lane: lane.id, verdict: "REJECT" as const,
      findings: [`operational: the reviewer session failed — ${String(s.reason)}`],
      evidence: [], dossierPath: "",
      summary: "Reviewer session failed; re-dispatch.",
    };
    if (base.verdict !== "REJECT") {
      const canonical = `lode/critical-review/residual-closure-r4/${lane.slug}/REVIEW.md`;
      const shown = await world.run("git", ["-C", worktreeOf(lane.slug), "show", `HEAD:${canonical}`]);
      const m = shown.stdout.match(/^\s*(?:##+\s+)?\**verdict\**\s*[:\-]?\s*\**(ACCEPT|REVISE|REJECT)/im);
      const dv = m?.[1] ?? "";
      const ok = shown.exitCode === 0 && dv === base.verdict && base.dossierPath !== "";
      if (!ok) {
        return { ...base, verdict: "REJECT" as const,
          findings: [...base.findings, "operational: dossier missing or verdict-line mismatch"],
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
  "r4classes-review-summary",
  [
    `# R4 census-class reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers on each lane branch under `lode/critical-review/residual-closure-r4/<slug>/REVIEW.md`. ACCEPT lanes await controller merges; REVISE lanes get fix rounds.",
  ].join("\n"),
  { title: "R4 census-class review summary", description: `Independent GLM-5.3 verdicts for the six re-based census-class lanes.`, primary: true },
);

return {
  conclusion: `R4 census-class reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. Controller merges ACCEPT lanes serially, dispatches fix rounds for REVISE lanes.`,
  verdicts,
  verified: [
    "each lane anchored at its merge-base with the landed head before dispatch",
    "every non-REJECT verdict's dossier verified committed with a matching verdict line at HEAD",
  ],
  notCovered: ["the controller's serialized merge gates", "register numbering (controller, at apply)"],
};
