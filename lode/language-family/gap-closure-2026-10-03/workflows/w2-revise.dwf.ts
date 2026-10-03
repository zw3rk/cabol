// GAP-CLOSURE 2026-10-03 — W2 revise workflow (round-1 findings applied).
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
    id: "I-A", slug: "ia", verdict: "REVISE",
    rulings: "F1 (blocking, security): the own-input walk matches ScriptInfo's Spending TxOutRef against TxInfo.inputs by output INDEX ONLY — id_eq is bound but never branched on (Builder.if_ takes one condition), so a foreign script-locked input with the same index spoofed ahead of the true own input makes every new identity predicate adopt the attacker's script hash. Fix: branch on id_eq AND idx_eq (both must hold). F2: add the missing same-index/different-txid reject test (foreign input, same index, different txid, ahead of and replacing the true own input — both must reject). F3: correct the report's semantics table and the module header comment to the implemented (now fixed) both-components match.",
  },
  {
    id: "D-P", slug: "dp", verdict: "REVISE",
    rulings: "Report-accuracy round (no code changes demanded): F1 — DP-REPORT.md §3.4 falsely claims examples/corpus-idiomatic/ was absent from the worktree (it is git-tracked at your base, 1232 files); correct the section and record the controller-reviewer's 8-unit base-vs-HEAD corpus check (identical behavior) as the closing evidence. F2 — correct the threshold-v2 base failure set to {15,16,17,18}. Note CU-207's stale pascard baseline as controller-side (record only, do not touch corpus records); CU-057's stale baseline is D-L's finding (cardalog section) — not yours, do not mention it.",
  },
  {
    id: "D-K", slug: "dk", verdict: "REVISE",
    rulings: "F1 (blocking): your syntax.mli/typed.mli edits changed their digests (syntax 1a101bc6→ca0ce3ac, typed a1bb300b→d29c43be per the reviewer) without the manifest delta — test_fl_w2_installed_client fails at gate scale (the W1-vk precedent is commit cdafa229d). Reconcile BOTH digests in test/karda/installed_api_baseline.json and record a green `dune build @install` + `dune runtest -j 1 --force test/karda` tail. F2: the unknown-OutputDatum-wrapper-tag path sends tags>=3 to if_no while the comment/report claim TError — pick ONE (make the code TError, or correct comment+report); the chosen behavior gets a pin. F3: correct the audit_plan 3/6 attribution (direct-exec artifact, not a dune-gate failure). F4: delete the stray 'typescript' session log at the worktree root and note the transcript paste in the report.",
  },
  {
    id: "D-L", slug: "dl", verdict: "REVISE",
    rulings: "F1 (blocking, soundness): CLOG-E2632 'more datum rows than outputs for a party' counts each CONTIGUOUS per-party run, so interleaved fixtures [(aaa,0),(bbb,0),(aaa,1)] with aaa having 1 output are accepted. Fix: aggregate per-party datum-row totals across the whole fixture list (order-insensitive) and add an interleaved-shape test asserting the rejection. F2 (minor): extend validate_datum_read_goals to Query-statement goals so negative tag/index literals get the located diagnostic there too (execution already fails closed). F3 (minor): span fallback when only the read relations are declared — fix if cheap, else disclose.",
  },
  {
    id: "T-A", slug: "ta", verdict: "REVISE",
    rulings: "F1 (blocking, additive-only breach): the new route's recognition over-captures — is_leg_expression treats pre-existing Transaction_signed_by as a lane leg and datum_narrow_body accepts bare single-level WITH DATUM, so (a) a bare-datum signer-only program (NO new form) flips base-reject→accept, and (b) wrapped signer-only programs (FC07 port.abas) silently re-route with a different compiled artifact (82658→28637 bytes). Fix: require at least one Validity_ends_* fence leg in the recognition; pin tests for both probe shapes (bare WITH DATUM signer-only rejects as at base; FC07-style wrapped signer-only keeps its base route/artifact). F2: add the exact 16-field TxInfo shape check (exact_list ~expected:16) like the sibling routes.",
  },
  {
    id: "T-K", slug: "tk", verdict: "REVISE",
    rulings: 'F1 (blocking): your typed.mli edit changed its digest (a1bb300b→1dca9cdb) — reconcile test/karda/installed_api_baseline.json (W1-vk precedent cdafa229d) and record a green forced @test/karda/runtest tail with @install built. F2 (blocking, semantics): the NegInf-upper corner TErrors in compiled code while the report, typed.mli doc, value_view header, and the KRD-20 register proposal all claim FALSE — the WO fixes the semantics as FALSE. Fix the CODE: route neg_inf_tag to the infinite arm for the upper-bound view (one branch in ext_tag_test) so every fence over an infinite upper bound is FALSE; add the discriminating disjunction-reachability test (right leg true: NegInf must yield Success like PosInf, not Failure). F3 (minor): the `validity`-added-to-sanctioned-domains diagnostic text change is recorded, no action.',
  },
  {
    id: "T-L", slug: "tl", verdict: "REVISE",
    rulings: "F1 (blocking): three API-digest pins are stale at head (cardano_relations.mli 9ab3d030→1e20df8a, reference_runtime.ml a4f3e2bd→1d4c1f1f, reference_types.ml 77498543→096ea145) — re-pin through the OX-H11 pipeline (the V-L+R-L precedent) so the forced cardalog runtest is green at a clean state. F2 (blocking, fail-open): `not tx_validity_strict_before(D)` is vacuously TRUE (negative goals inspect the computed relation's always-empty rows). Fix fail-closed: a located refusal for negated computed-relation goals (the planner already refuses negation over out-arguments; extend the refusal to all-In computed relations), plus a test proving the negated fence rejects, plus a report disclosure. F3: fix the E2612 message misindentation.",
  },
  {
    id: "M-A", slug: "ma", verdict: "REVISE",
    rulings: "F1 (blocking, additive-only breach): parameterized_arithmetic_plan accepts bodies with ZERO COMPUTE binds and runs ahead of the legacy shapes, so existing no-new-form programs change compile behavior — worst case a parameterized accept-only validator loses its purpose guard (19052-byte guarded accept → 77-byte unconditional unit). Fix: require >=1 COMPUTE bind in the walk; pin tests for both reviewer probe shapes (P1 'PARAMETER A AS INT / PARAMETER B AS INT / REQUIRE A >= B / ACCEPT' stays ABAS-E2401-rejected; P2 'PARAMETER A AS INT / ACCEPT' keeps its base purpose-guarded artifact). F2: extend check-time literal-zero detection to negated literals ('A / -(0)') if cheap, else disclose the gap.",
  },
  {
    id: "M-K", slug: "mk", verdict: "REVISE",
    rulings: "F1 (blocking, additive-only breach): arith_of's Checked_integer_literal arm dropped the base `when Z.fits_int n` guard, so a view comparison against an out-of-host-domain literal flipped from base KARD-E2704 located rejection to compiling at full precision. The liberalization is NOT controller-authorized, including for constants folded out-of-domain by fold_arith (folded out-of-range constants must refuse too, not emit VInteger). Fix: restore the guard (out-of-domain literal → the located KARD-E2704 refusal, as at base); add the pin test (the reviewer's probe: bound 99999999999999999999999999999999 rejects). F2-F4 (alpha drift note, line-opening '*' symmetry, negative-divisor test): record only, no code change demanded.",
  },
  {
    id: "D-S", slug: "ds", verdict: "REVISE",
    rulings: "Apply the dossier's fixable findings: the unknown-module diagnostic implementation-vs-claim mismatch (read your round-1 dossier for the exact shape — make the diagnostic and its documented behavior agree, tested); plus any other findings the dossier lists, each either fixed with its demanded test or explicitly waived per the ruling with the waiver recorded in the report.",
  },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-gap01`;
}

function promptFor(lane: { id: string; slug: string; verdict: string; rulings: string }): string {
  return [
    `You are the round-2 fix worker for lane ${lane.id} (${lane.verdict} in round-1 review) of the CABOL family gap-closure campaign.`,
    ``,
    `Work exclusively in your lane's worktree ${worktreeOf(lane.slug)} on branch family/${lane.slug}-gap01 — this branch already carries the round-1 implementation, its report, and the round-1 review dossier at ${CAMP}/../../critical-review/gap-closure-w2/${lane.slug}/REVIEW.md (i.e. lode/critical-review/gap-closure-w2/${lane.slug}/REVIEW.md). The controller repo ${CTRL} remains READ-ONLY for you.`,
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
  title: "W2 revise-round board",
  key: "lane",
  status: "status",
  columns: ["fixing", "done", "partial", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "summary", label: "Summary" }],
});

phase("Dispatch the ten round-2 fix workers in parallel (I-A, D-P, D-K, D-L, T-A, T-K, T-L, M-A, M-K, D-S)");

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
  "w2-revise-summary",
  [
    `# W2 revise round — ${done}/${LANES.length} lanes fully fixed`,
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
    `W2 revise round complete: ${done}/${LANES.length} lanes report every finding fixed; ` +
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
