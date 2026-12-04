// GAP-CLOSURE 2026-10-03 — W1 revise workflow (round-1 findings applied).
// Provider law: fix workers = GLM-5.3-Flash via subagent_model. Six lanes
// (V-C REJECT, V-P/V-K/V-L/R-L/R-P REVISE); each worker continues on its
// OWN lane branch in its existing worktree, applying its round-1 review
// dossier's findings verbatim plus the controller rulings below. Round-2
// reviews (GLM-5.3) run in a separate workflow after this one settles.

interface FixResult {
  /** Lane id as dispatched, e.g. "V-C". */
  lane: string;
  /** done = every blocking finding fixed and gates re-run; partial = some; blocked = could not. */
  status: "done" | "partial" | "blocked";
  /** Number of new commits added by this fix round. */
  commits: number;
  /** One line per dossier finding: "F1: fixed by <commit/one-line>" or "F1: NOT fixed because <reason>". */
  findingsDisposition: string[];
  /** 2-3 sentences. */
  summary: string;
}

const CAMP = "lode/language-family/gap-closure-2026-10-03";
const CTRL = "/Users/angerman/Projects/zw3rk/cabol";

const LANES: Array<{ id: string; slug: string; verdict: string; rulings: string }> = [
  {
    id: "V-C", slug: "vc", verdict: "REJECT",
    rulings: "F1: bind inner_one (never bound at all) and hoist outer_zero/zero_v (bound too late) so every constant is bound BEFORE the fix terms that reference them, following the pre-existing idiom at count_outputs_at_script_lookup in src/cps/transform_v3_helpers.ml. F2 (mandatory): add a compile-level test per new CALL name — end-to-end dune exec cabol -- compile on a minimal program per spelling, unbounded AND bounded configurations; the round-1 tests were transform-shape-only and blind to F1. F4: extend the located-diagnostic tests to pin col_start. Disclose F1 and its fix in the report (the round-1 omission was the REJECT trigger — the disclosure must now be explicit, with the failing-command evidence recorded as history). F3 (corpus record drift CU-045) is controller-side: only note it in the report, do not touch corpus records.",
  },
  {
    id: "V-P", slug: "vp", verdict: "REVISE",
    rulings: "F-1 (blocking): honor the declared purpose on the value route under the source-wins convention — a declared non-Spending purpose plus a value predicate must refuse with a located diagnostic (mirror the canonical route's PASC-P5-E013 posture at canonical_v2.ml), never silently compile a Spending-gated residual; add the missing located-diagnostic test. F-2: align the walk or the documented claim — either reject a second cs-identical Value-map entry (matching the backend law the report cites) or correct the report/comment to first-match-wins; pick ONE, test it. F-3: extend guard_non_negative to the two existence legs OR document the asymmetry in the report and semantics table; pick ONE, test it. F-4: controller ruling — shells 3/4 (menhir/era route) support is route-landing (Q-R) scope; record it as a disclosed limitation in the report's findings section, no code change. Correct the report's semantics-table line that F-1 contradicted.",
  },
  {
    id: "V-K", slug: "vk", verdict: "REVISE",
    rulings: "Blocking (tests only): add the missing assert_refusal cases for a malformed use through `asset` on BOTH arity arms — the outputs arm and the mint arm are distinct match branches (src/karda/typed.ml:259 and :265) — plus the mint-domain unknown-key branch (typed.ml:271), and one inputs-side spelling; behavior is probe-verified correct; these pin it. Minor: pin one exact column per new form in the diagnostic assertions (replace the line-level substrings for at least the new forms). BE-UPLC-STRUCT-W warning note needs no action (flagged to optimization lanes).",
  },
  {
    id: "V-L", slug: "vl", verdict: "REVISE",
    rulings: "F1: add the missing malformed-use test for tx_output_lovelace/2 (any of CLOG-E2556..E2560) and add span assertions to the tx_mint and tx_input_value malformed-use cases. F2: controller ruling — the WO's 'usable as sum/3 inputs' clause is RECORDED AS DEFERRED (both readings need aggregate-layer substrate changes; backlog to the S-C/backlog lane); back the register DON'T example's sum-rejection with a test if it is a one-liner, else note it untested in the report. F3: give the unreachable tx_mint backstop arm a fresh code from the open E2586-E2588 block instead of reusing E2619. No implementation-semantics changes.",
  },
  {
    id: "R-L", slug: "rl", verdict: "REVISE",
    rulings: "F1 (blocking): the lane breaks test/cardalog/test_ox_h11_installed_client.ml in any fully-built tree (42 installed CMIs vs the pinned baseline_public_cmis of 41) — land the new public interface in that suite's sanctioned baseline/approved-delta tables (the same mechanism the V-L lane used for its four digest updates) or privatize behind a test seam, so a forced run against a current @install tree passes; also correct the report's false §3 zero-failures-in-test/cardalog claim and record the stale-_build/install masking that hid it. F2 (blocking): make the located CLOG-E29xx refusals reach the user through the product CLI — extend the is_family_fe whitelist in src/cardalog/cardalog_tooling.ml to admit the E29xx family (or renumber into the admitted range, whichever is the smaller additive change), and add one CLI-level test proving `cardalog compile` on a marked-but-malformed program surfaces the located E29xx diagnostic instead of the stale bounded-auth envelope. F3: correct the report's mechanism mis-attribution (variable-tag refusal comes from the route, not the checked In discipline — probe evidence is in the dossier). F4: fix the backwards projection-nesting comment, and either reverse post_legs to source order or document the reverse-order execution in the report (semantics unchanged — pick document, one sentence). F5: give the two inventory refusals the offending declaration's span if cheap, else disclose. Findings 6-8 (duplicate-tag locate, REGISTER paste block, generic bytes-field diagnostic): fix them in the same round if cheap — they are explicitly waived to controller-at-merge otherwise; record which in the report.",
  },
  {
    id: "R-P", slug: "rp", verdict: "REVISE",
    rulings: "F1 (blocking, report accuracy only): correct RP-REPORT.md §3.6 — the PC-03 suite exits 1 from the repo root on this tree AND at base, and the lane's .mli growth DID move the Cabol_pascard__Pascard CMI CRC (pin already red at base; red-to-red, no verdict change). State that PC-03 re-pinning is surfaced to the controller for deliberate re-pin at merge (the controller will re-pin after round 2). F2: add the Tag arity-0 pinning sentence to the semantics table and the register proposal. F3: add the one mixed-combo assert test (PASC-P5-E022) the report claims. No substrate or lowering changes — the implementation is judged sound.",
  },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-gap01`;
}

function promptFor(lane: { id: string; slug: string; verdict: string; rulings: string }): string {
  return [
    `You are the round-2 fix worker for lane ${lane.id} (${lane.verdict} in round-1 review) of the CABOL family gap-closure campaign.`,
    ``,
    `Work exclusively in your lane's worktree ${worktreeOf(lane.slug)} on branch family/${lane.slug}-gap01 — this branch already carries the round-1 implementation, its report, and the round-1 review dossier at ${CAMP}/../../critical-review/gap-closure-w1/${lane.slug}/REVIEW.md (i.e. lode/critical-review/gap-closure-w1/${lane.slug}/REVIEW.md). The controller repo ${CTRL} remains READ-ONLY for you.`,
    ``,
    `Read first: (1) the round-1 dossier — every finding, its evidence, and its minimal fix; (2) your lane report ${CAMP}/lanes/${lane.id.replace("-", "")}-REPORT.md; (3) ${CAMP}/work-orders/COMMON-LAWS.md (still binding: ACL, additive-only, build discipline, fixture pins, no trailers, no push).`,
    ``,
    `CONTROLLER RULINGS for this round (binding; they refine the dossier's findings):`,
    lane.rulings,
    ``,
    `Then: apply every finding per its ruling; keep all round-1 work that the dossier verified sound (do not refactor beyond the findings); update the lane report so it is accurate against the fixed tree (honesty corrections are part of the deliverable); re-run your lane's gates exactly as COMMON-LAWS requires (serialized build -j 1, your language-scoped tests green, fixture pin check, plus the specific tests the rulings demand) and record the tail output; commit on the same branch in small well-described commits.`,
    ``,
    `Honesty law unchanged: a finding you cannot fix inside the ACL is reported as such (findingsDisposition entry "NOT fixed because …") — never faked, never silently dropped. The amended-ACL rules from round 1 still apply (R-P: src/backend/residual_sc_fragment.ml/.mli remains in your ACL only for additive combinator work, though no substrate change is expected this round).`,
    ``,
    `Return FixResult: lane "${lane.id}", status, commits, findingsDisposition (one line per finding), summary.`,
  ].join("\n");
}

artifact.board("revise-board", {
  title: "W1 revise-round board",
  key: "lane",
  status: "status",
  columns: ["fixing", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Dispatch the six round-2 fix workers in parallel (V-C, V-P, V-K, V-L, R-L, R-P)");

const startHeads: Record<string, string> = {};
for (const lane of LANES) {
  const head = await world.run("git", ["-C", worktreeOf(lane.slug), "rev-parse", "HEAD"]);
  if (head.exitCode !== 0) {
    return {
      conclusion: `Aborted before dispatch: worktree for lane ${lane.id} is missing or unreadable.`,
      lanes: [],
      verified: [],
      notCovered: ["no fix workers were dispatched"],
    };
  }
  startHeads[lane.id] = head.stdout.trim();
}
const ctrlStatusBefore = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);

const settled = await Promise.allSettled(
  LANES.map(async (lane) => {
    report({ lane: lane.id, status: "fixing", summary: `${lane.verdict} findings round` }, "revise-board");
    const result = await agent(`${lane.id} fix worker`, {
      system:
        "You are an expert OCaml compiler engineer applying an independent reviewer's findings on your lane's branch. " +
        "You fix exactly what the findings and rulings demand, keep the verified-sound round-1 work intact, run the real gates yourself, " +
        "commit in small steps, and report every finding's disposition honestly — escalated blockers are acceptable, faked fixes never are.",
    }).ask<FixResult>(promptFor(lane));
    const count = await world.run("git", [
      "-C", worktreeOf(lane.slug), "rev-list", "--count", `${startHeads[lane.id]}..HEAD`,
    ]);
    const fixCommits = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    report(
      { lane: lane.id, status: result.status, summary: result.summary, commits: fixCommits },
      "revise-board",
    );
    return { result, fixCommits };
  }),
);

phase("Verify controller-repo integrity and fix commits, then publish the revise summary");

const ctrlStatusAfter = await world.run("git", ["-C", CTRL, "status", "--porcelain"]);
const ctrlUntouched =
  ctrlStatusBefore.exitCode === 0 &&
  ctrlStatusAfter.exitCode === 0 &&
  ctrlStatusBefore.stdout === ctrlStatusAfter.stdout;

const outcomes = settled.map((s, i) => {
  const spec = LANES[i];
  if (s.status === "fulfilled") {
    return { ...s.value.result, lane: spec.id, commits: s.value.fixCommits };
  }
  return {
    lane: spec.id,
    status: "blocked" as const,
    commits: 0,
    findingsDisposition: [`operational: the fix-worker session failed — ${String(s.reason)}`],
    summary: "Fix-worker session failed before returning; re-dispatch this lane's fix round.",
  };
});
const done = outcomes.filter((o) => o.status === "done").length;

await artifact.markdown(
  "w1-revise-summary",
  [
    `# W1 revise round — ${done}/${LANES.length} lanes fully fixed`,
    "",
    ...outcomes.map((o) =>
      `- **${o.lane}** — ${o.status} (${o.commits} commits): ${o.summary}` +
      (o.findingsDisposition.length ? `\n  - ${o.findingsDisposition.join("\n  - ")}` : "")),
    "",
    "Round-2 reviews (GLM-5.3, fresh context, findings-aware) are dispatched by the controller next; merge gates follow ACCEPT verdicts.",
  ].join("\n"),
  {
    title: "W1 revise-round summary",
    description: "Round-1 findings applied per lane, with controller rulings and per-finding dispositions.",
    primary: true,
  },
);

return {
  conclusion:
    `W1 revise round complete: ${done}/${LANES.length} lanes report every finding fixed; ` +
    `controller repo ${ctrlUntouched ? "untouched (porcelain identical)" : "STATUS CHANGED — inspect before round-2 reviews"}. ` +
    `Round-2 reviews are the next dispatch (separate GLM-5.3 workflow).`,
  lanes: outcomes,
  verified: [
    "each fix worker's commit count measured by git rev-list --count from its round-start HEAD",
    "controller-repo porcelain status compared before and after",
  ],
  notCovered: [
    "round-2 independent review of the fixes (next GLM-5.3 workflow)",
    "merge gates for the fixed lanes (controller, serial, after round-2 ACCEPT)",
  ],
};
