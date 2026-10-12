// RESIDUAL-CLOSURE 2026-10-05 — R4-P1 lane review workflow (parameter spellings).
// Reviews = GLM-5.3 (non-Flash), fresh context, reviewer never the author.
// Verdicts ACCEPT | REVISE | REJECT; dossiers at
// lode/critical-review/residual-closure-r4/<slug>/REVIEW.md (first content
// line `verdict: …`, merge-gate parseable). Run AFTER r4-p1-authoring settles;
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
/** The P1-gate-fix commit all five R4-P1 worktrees forked from. */
const FORK_BASE = "0412c7034673b1c1d9fa3e3fd0172cb743471b91";

const LANE_IDS: Array<{ id: string; slug: string; lang: string; wo: string; outcome: string }> = [
  { id: "R4P1C", slug: "r4p1c", lang: "cabol.md", wo: "WO-R4P1C.md", outcome: "shipped" },
  { id: "R4P1P", slug: "r4p1p", lang: "pascard.md", wo: "WO-R4P1P.md", outcome: "shipped" },
  { id: "R4P1A", slug: "r4p1a", lang: "adabasic.md", wo: "WO-R4P1A.md", outcome: "shipped" },
  { id: "R4P1K", slug: "r4p1k", lang: "karda.md", wo: "WO-R4P1K.md", outcome: "shipped" },
  { id: "R4P1L", slug: "r4p1l", lang: "cardalog.md", wo: "WO-R4P1L.md", outcome: "shipped" },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function reviewPrompt(lane: { id: string; slug: string; wo: string; lang: string; outcome: string }, anchor: string): string {
  const wt = worktreeOf(lane.slug);
  return [
    `You are the independent senior reviewer (GLM-5.3, fresh context) for lane ${lane.id} of the CABOL residual-closure campaign, stage R4-P1 (the parameter spellings). The author was a GLM-5.3-Flash worker in the same worktree; you have never seen its reasoning. Your verdict gates the controller's merge. The worker's report claims an outcome (shipped, or the recorded posture per the goal §0.3 law: per-purpose gating, FAM-2 identity from context only, fail-closed wrong-purpose) — verify THAT claim against the diff. Ask what would break, not whether it looks good.`,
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
    `A. Law compliance — diff touches ONLY the WO ACL paths plus the report (and your dossier). Pinned-test updates are sanctioned ONLY as capability flips: the pinned law was superseded by this wave (e.g. the fl-w2 installed-client API pins re-pinned to the extended compile facade - a sanctioned additive-convention flip), for refusal pins the flip keeps the still-refused posture with identical code/line/column; for additive-convention pins (digest/API re-pins to an extended surface) it keeps the pinned surface exactly — either way identical-or-stronger assertions, never delete or weaken. Any pinned-test change must be a capability flip disclosed in THIS lane's report with its before/after. Fixture pins byte-identical; five locked-fixture route exits 0 before/after. No attribution trailers; no push; corpus ledgers untouched (R4-P1 owns no corpus rows).`,
    `B. Outcome honesty — verify the claimed outcome is TRUE:`,
    `   - shipped: the parameter spelling genuinely exists with applied-instance value semantics. Re-run the lane's evidence yourself (its new suite; the sidecar value MUST flip the verdict through the reference evaluator); verify SUB-PARAM-1 end-to-end: hash-after-apply (applied vs unapplied fingerprints differ; same sidecar byte-identical), the audit form never accepts and warns BE-PARAM-AUDIT, DATA-only channel, FAM-2 untouched, the binder-order law, located BE-PARAM-* refusals through the CLI; additive-only: param-free programs byte-identical (spot-check the lane's claim). THE disclosed ACL excursions need EXPLICIT rulings in your dossier, each against its WO mission and the COMMON-LAWS Additive-only + Fixture-pin sections: R4P1C's src/common/ast.ml{i} carrier + src/batch_compile.ml one-liner (grounds: in-ACL carrier space documented exhausted) AND its src/cabol.ml + src/cli_args.ml{i} CLI trio (sanctioned by the controller's WO ACL extension at the fork commit 0412c7034 ' the WO text now names them; verify the diffs stay within mission scope); R4P1P's examples/pascard/ox_e10_parse_api_client.ml one-line pin (grounds: the in-ACL gate test compiles this client); R4P1L's root Makefile (mechanical golden targets, the COMMON-LAWS-mandated class) + test/golden/params/cardalog_min_total_25.{uplc,sidecar.json} committed goldens (its report line 30 claims all-inside-ACL while line 324 lists the Makefile ' rule on the discrepancy explicitly). Rule each accept-or-reject with reasons. ALSO run ps -axo pid,etime,command | grep -E '[t]est_driver' and confirm no orphaned processes from THIS lane's scratch runs remain. A shipped claim without value-level semantics is REJECT-grade.`,
    `   - the failure-set gate (REQUIRED for ALL five lanes — every R4-P1 lane has an executable diff): rerun the full serialized suite (DUNE_CACHE=enabled direnv exec . dune test -j 1) and compare the failing-signature set against ${CAMP}/base-test-failures.txt (17 signatures, 0 NEW; one rerun discriminates flakes — NOTE the known load-sensitive driver-d2/d3 route-timeout flake class recorded by lane CL: A/B at the base commit if you see one; reg-c07 is collision-sensitive).`,
    `C. Implementation correctness — read the full code diff: fail-closed on malformed data, exact-position diagnostics, no silent acceptances, existing tests extended never weakened (any pinned-test change must be a disclosed capability flip per dimension A). Watch any worker-disclosed incidents in THIS lane's report; verify the committed tree matches the incident story (overwrites left clean, fixes landed before measurement, guards additive-only, re-pinned tests keep assertion strength).`,
    `D. Test quality + report honesty — value-level tests real and green (run the lane's scoped suite yourself); report claims match the diff; admitted limitations acceptable when true and scoped; hidden ones REJECT-grade. REGISTER PROPOSAL present and correctly numbered against the register tail (current tails: CBL-40, PAS-25, ABA-34, KRD-28, CLG-27 — this wave drafts CBL-41/PAS-26/ABA-35/KRD-29/CLG-28, all verified free at the fork; confirm no collisions at controller HEAD).`,
    ``,
    `Then write your dossier at ${wt}/lode/critical-review/residual-closure-r4/${lane.slug}/REVIEW.md. First content line exactly \`verdict: ACCEPT\` / \`verdict: REVISE\` / \`verdict: REJECT\` (the merge gate parses it). Body: numbered findings with file:line evidence + severity, checks you ran with output tails, reviewer identity "reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)". Commit ONLY that file on the lane branch (plain message, no trailers).`,
    ``,
    `Return the typed ReviewVerdict (lane "${lane.id}", verdict, findings, evidence, dossierPath, summary). If the worktree or diff is missing/empty, verdict REJECT with the operational evidence.`,
  ].join("\n");
}

artifact.board("r4p1-review-board", {
  title: "R4-P1 review board",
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
      report({ lane: lane.id, verdict: "REJECT", summary: verdict.summary }, "r4p1-review-board");
      return verdict;
    }
    report({ lane: lane.id, verdict: "reviewing", summary: `reviewing ${laneCommits} commits (claimed ${lane.outcome})` }, "r4p1-review-board");
    const verdict = await agent(`${lane.id} lane reviewer`, {
      system:
        "You are a senior OCaml compiler and UPLC-lowering reviewer with Cardano expertise, reviewing one parameter-spelling lane with fresh eyes. " +
        "You verify every claim you rely on by running the real routes and tests, cite file:line for every finding, never edit implementation code, " +
        "and return ACCEPT | REVISE | REJECT honestly — REVISE for fixable findings, REJECT only for fundamental flaws or dishonest reporting. " +
        "A sidecar-valued applied instance — hash-after-apply, DATA-only channel, FAM-2 untouched — is the deliverable; a silently-true policy, identity-carrying sidecar, or weakened pin never is. " +
        "If your instructions are impossible to satisfy, escalate rather than soften the verdict.",
    }).ask<ReviewVerdict>(reviewPrompt(lane, anchor));
    report({ lane: lane.id, verdict: verdict.verdict, summary: verdict.summary, findings: verdict.findings.length }, "r4p1-review-board");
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
  "r4p1-review-summary",
  [
    `# R4-P1 lane reviews — ${accept} ACCEPT, ${revise} REVISE, ${reject} REJECT of ${LANE_IDS.length}`,
    "",
    ...verdicts.map((v) => `- **${v.lane}: ${v.verdict}** — ${v.summary}${v.findings.length ? ` (${v.findings.length} findings)` : ""}`),
    "",
    "Dossiers on each lane branch under `lode/critical-review/residual-closure-r4/<slug>/REVIEW.md`. " +
    "ACCEPT lanes await controller merge; REVISE lanes get Flash fix rounds with findings attached.",
  ].join("\n"),
  { title: "R4-P1 lane review summary", description: `Independent GLM-5.3 verdicts for the 5 R4-P1 lanes.`, primary: true },
);

return {
  conclusion:
    `R4-P1 reviews complete: ${accept} ACCEPT / ${revise} REVISE / ${reject} REJECT across ${LANE_IDS.length} lanes. ` +
    `Controller merges ACCEPT lanes serially, dispatches Flash revise rounds for REVISE lanes, dispositions REJECT lanes.`,
  verdicts,
  verified: [
    "each lane's diff anchored at its merge-base with the integration branch, pinned to the R4-P1 fork commit",
    "lanes with zero commits or foreign history are REJECTed operationally",
    "every non-REJECT verdict's dossier verified committed with a matching verdict line at HEAD",
  ],
  notCovered: [
    "the controller's serialized merge gates (full suite + 17-signature set per merge)",
    "the stage-exit boundary sweep (controller)",
  ],
};
