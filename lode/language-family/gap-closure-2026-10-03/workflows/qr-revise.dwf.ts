// GAP-CLOSURE 2026-10-03 — Q-R revise workflow (round-1 findings applied).
// Provider law: fix workers = GLM-5.3-Flash via subagent_model. Ten lanes
// (I-A/D-P/D-K/D-L/T-A/T-K/T-L/M-A/M-K/D-S); each worker continues on its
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
    id: "QR-karda", slug: "qr-karda", verdict: "REVISE",
    rulings: 'BLOCKING (the report\'s own semantics table contradiction): an integer-family datum field bound to a name loses its unIData decode — `d:datum`deadline; require["m";d>=100];` checks green but the emitted UPLC feeds raw Data into lessThanEqualsInteger (0x unIData vs the fixture\'s correct 2x), so the residual fails on EVERY context (an always-rejects validator silently accepted at check). Fix per the reviewer\'s direction: decode at bind time (or repr RData) in locked_surface.ml (preferred_repr LDatumField->RInt at :1058-1061 vs the raw-Data binding at :1934-1936/:2161-2176; emit_as_int\'s RName passthrough at :2040-2044 vs the correct direct path :2045-2047), plus a VALUE-LEVEL test proving the bound-field residual ACCEPTS a satisfying context (not just checks green).\nMINOR-1: Boolean/unrecorded datum field equality crashes unlocated (bare `locked_surface: emit_as_int on a non-integer operand`) — refuse located per the WO\'s diagnostic law or validate at runtime as the module\'s own comment promises.\nMINOR-2: doubly-aliased membership vector crashes unlocated (bare `unbound name b`) — fuse transitively or refuse the alias located.\nMINOR-3 (report accuracy): the semantics table\'s \'UnIData at integer uses\' claim must match the fixed reality; also fix the 69-vs-73 executable prose drift.\nINFORMATIONAL (record only): the textual owns gate could misroute a pre-lock program carrying the spelling inside a string literal — note in the report; output_file admission stands.',
  },
  {
    id: "QR-cardalog", slug: "qr-cardalog", verdict: "REVISE",
    rulings: "BLOCKING (the cache-masked new failing signature): locked_surface registered PUBLIC in src/cardalog/dune adds cabol_cardalog__Locked_surface.cmi to the installed inventory, breaking test_ox_h11_installed_client's pinned baseline_public_cmis (deterministic under --force/cold; the author's warm run masked it — and the report's 'no new failing signature' claim is therefore false as written; correct it). Fix per the reviewer's precedented direction: add the CMI to baseline_public_cmis exactly as R-L did for Constr_redeemer_head (test_ox_h11_installed_client.ml:251-253 pattern), then re-run `dune build @install` + `dune test -j 1 --force test/cardalog/` green and record the tail.\nMINOR-1: the bare-Atom purpose acceptance (`claim(script_context(T, R, minting))` checks Ok) is beyond the WO's per-form mandate AND contradicts the report's 'non-spending purposes still rejected' — either refuse non-spending purpose atoms located (preferred: matches the report) or correct the report; pick one, test it.\nMINOR-2 (record only): the recursion span-rewrite heuristic's line-1 mis-attribution note.\nReport corrections: the 'no new failing signature' claim and any sentence asserting non-spending rejection must match the fixed tree.",
  },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-gap01`;
}

function promptFor(lane: { id: string; slug: string; verdict: string; rulings: string }): string {
  return [
    `You are the round-2 fix worker for lane ${lane.id} (${lane.verdict} in round-1 review) of the CABOL family gap-closure campaign.`,
    ``,
    `Work exclusively in your lane's worktree ${worktreeOf(lane.slug)} on branch family/${lane.slug}-gap01 — this branch already carries the round-1 implementation, its report, and the round-1 review dossier at ${CAMP}/../../critical-review/gap-closure-qr/${lane.slug}/REVIEW.md (i.e. lode/critical-review/gap-closure-qr/${lane.slug}/REVIEW.md). The controller repo ${CTRL} remains READ-ONLY for you.`,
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
  title: "Q-R revise-round board",
  key: "lane",
  status: "status",
  columns: ["fixing", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Dispatch the two Q-R revise workers in parallel (QR-karda, QR-cardalog)");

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
  "qr-revise-summary",
  [
    `# Q-R revise round — ${done}/${LANES.length} lanes fully fixed`,
    "",
    ...outcomes.map((o) =>
      `- **${o.lane}** — ${o.status} (${o.commits} commits): ${o.summary}` +
      (o.findingsDisposition.length ? `\n  - ${o.findingsDisposition.join("\n  - ")}` : "")),
    "",
    "Round-2 reviews (GLM-5.3, fresh context, findings-aware) are dispatched by the controller next; merge gates follow ACCEPT verdicts.",
  ].join("\n"),
  {
    title: "W2 revise-round summary",
    description: "Round-1 findings applied per lane, with controller rulings and per-finding dispositions.",
    primary: true,
  },
);

return {
  conclusion:
    `Q-R revise round complete: ${done}/${LANES.length} lanes report every finding fixed; ` +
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
