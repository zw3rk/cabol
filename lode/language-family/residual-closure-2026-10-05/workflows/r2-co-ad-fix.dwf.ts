// RESIDUAL-CLOSURE 2026-10-05 — R2 fix rounds for lanes CO and AD (after
// round-1 REVISE). Two GLM-5.3-Flash workers in parallel, each applying
// its dossier's findings in its own worktree. subagent_model = Flash.

interface FixResult {
  lane: string;
  status: "done" | "blocked";
  commits: number;
  summary: string;
  blockers: string;
}

const CTRL = "/Users/angerman/Projects/zw3rk/cabol";
const CAMP = "lode/language-family/residual-closure-2026-10-05";

const ROUNDS: Array<{ id: string; slug: string; dossier: string; anchor: string; findings: string }> = [
  {
    id: "CO", slug: "co",
    dossier: "lode/critical-review/residual-closure-r2/co/REVIEW.md",
    anchor: "93545a41f",
    findings: [
      `F1 (HIGH, correctness — demonstrated by the reviewer through the full pipeline into the reference CEK): transform_omitted_probe's root-depth branch (src/cps/transform_expr.ml:2496-2516) probes the bound var of the exploded roots, but two root kinds are ALWAYS PRESENT and not Maybe-wrapped at that point: the SPENDING payload root (the S-02A preamble at src/cps/transform.ml:5446-5466 already consumed the Maybe and bound the UNWRAPPED payload) and REDEEMER (arbitrary user Data). Consequences measured by the reviewer: a TAG 1 payload root makes 'IF X IS NOT OMITTED ... ELSE REJECT' take the REJECT branch on a PRESENT datum (silently wrong); 'IF REDEEMER IS NOT OMITTED' with Constr 1 [I 7] wrongly reports omitted; an integer redeemer errors at runtime ('unConstrData: expected Constr Data'). All these shapes were compile-refused pre-lane. FIX (two-tier, per the dossier): REDEEMER and TX-INFO roots REFUSE OUTRIGHT via the existing 'always present' refusal class (transform_expr.ml:2517-2524) — never a constant answer for these (no preamble enforces their shape; a constant-true omission test is the silently-true class the campaign bar forbids). For the SPENDING payload root ONLY, choose either that same refusal or the constant 'not omitted' answer (its presence IS preamble-enforced by S-02A) — justify the choice in the report, and add value-level edge tests: TAG≠0 payload root both spellings, Constr-1 redeemer, integer redeemer (each either the located refusal or the correct constant answer, matching your chosen fix), plus keep the existing nested-optional truth table green.`,
      `F2 (MEDIUM, honesty): the report's semantics table (CO-REPORT.md:69-75) and the CBL-33 register proposal (:277-288) describe a Maybe wrapper-tag mechanism ('Just = Constr 0 [payload] present') that the top-level lowering does not implement; the sanctioned-field clause admits REDEEMER and TAG≠0 payload roots — exactly the unsound shapes; the fail-closed table (:84-90) omits them; uncertainty 3 never states the wrong-answer/runtime-error consequence. FIX: correct the table and the proposal text to describe what actually executes after your F1 fix (including the always-present-roots law), and state the F1 consequence honestly in the report's corrections section with the mechanism (like the L2A precedent: name the cause, not just the numbers).`,
      `F3 (LOW): the flipped qr file's qr_omission_eval maps evaluator Unsupported→Qr_reject, so an evaluator gap could pass a reject-cell without a real rejection. Mitigated by paired accept-cells and test_call_cps's xr_expect_reject (fails on Unsupported). Optional hardening; at minimum record it as disclosed.`,
      `F4 (NOTE): the integer-redeemer runtime-error case belongs to the same compile-refused→runtime-error conversion class as the admitted OCCURS DYNAMIC invisibility — record it in the register DON'T list alongside.`,
    ].join("\n"),
  },
  {
    id: "AD", slug: "ad",
    dossier: "lode/critical-review/residual-closure-r2/ad/REVIEW.md",
    anchor: "facfd5c8d",
    findings: [
      `F1 (HIGH, report honesty — must fix before merge): the report claims CU-133 'compiles end-to-end' (AD-REPORT.md:19-21, :164-166, and REGISTER PROPOSAL 1's DO at :287), but CU-133 only passes the plain check route (parse+Basic_check.check); every compile route refuses it at the PRE-EXISTING ABAS-CTX-CORE boundary (basic_context_residual.ml:100-101 — the decoded REJECT-only body is owned by no residual; the reviewer proved the boundary AD-independent: the plain WITH DATUM spelling of the same shape refuses identically). FIX (report-only): relabel CU-133 as checks-clean with the CTX-CORE compile boundary recorded as an admitted scoped limitation; correct the Proposal 1 DO clause; keep the TRUE claim (the capability compiles end-to-end for residual-owned bodies — the 67115-byte UPLC + map evidence stands).`,
      `F2 (LOW, code): merge_injections (basic_datum_module.ml:492) compares span-carrying synthesized records structurally, so two validators DIMming the SAME spelling to the SAME mined shape refuse ABAS-E2213 with a false 'different mined shapes' message — an over-refusal contradicting the proposed ABA-30 DON'T (AD-REPORT.md:330-332 implies only different-shape second DIMs refuse). FIX: either compare shape-relevant fields only (names+types+tags, ignoring spans) with a test (same-shape same-spelling second DIM accepted; different-shape still refuses E2213), or amend the ABA-30 proposal text to record the over-refusal. Pick one and justify.`,
      `F3 (INFO): dead match arm at basic_datum_module.ml:465 (unreachable after the irrefutable Dim_init binding at :412) — remove if trivially safe, else record.`,
      `F4 (INFO): rewrite_scope rewrites DimName.field across the body without shadowing tracking — add one DON'T line to ABA-30 (local rebinding of the DIM name followed by a qualified read is unsupported).`,
      `F5 (INFO, already disclosed): lazy USES validation — no action beyond keeping the disclosure.`,
    ].join("\n"),
  },
];

function worktreeOf(slug: string): string {
  return `/Users/angerman/Projects/zw3rk/cabol-${slug}-res01`;
}

function promptFor(r: { id: string; slug: string; dossier: string; anchor: string; findings: string }): string {
  const wt = worktreeOf(r.slug);
  return [
    `You are the fix-round worker for lane ${r.id} of the CABOL residual-closure campaign, stage R2.`,
    `Worktree: ${wt} (branch family/${r.slug}-res01; HEAD ${r.anchor} = the round-1 REVISE dossier commit; tree clean).`,
    ``,
    `Read first: ${CAMP}/work-orders/COMMON-LAWS.md and your work order ${CAMP}/work-orders/WO-R2-${r.id}.md (binding laws and your exact ACL), then your round-1 dossier at ${r.dossier} (on this branch) — your findings are its list, restated below with the reviewer's evidence:`,
    ``,
    r.findings,
    ``,
    `Laws unchanged: your WO's ACL${r.id === "CO" ? " (plus the recorded ruling dwfq-1805e798-1 amendment scope: test/test_qr_route_landing.ml and its test/dune stanza)" : ""}; additive-only; fixture pins byte-identical with the five locked-fixture route exits 0 before/after; serialized builds (DUNE_CACHE=enabled direnv exec . dune build -j 1); the full-suite failure-set gate vs ${CAMP}/base-test-failures.txt (17 signatures, 0 NEW, --force to defeat cached-green masking, one rerun discriminates flakes — the driver route-timeout flake class is known and host-level, A/B at the base commit if you see one); the language route sweep (0 REGRESS); small plain commits (no trailers, never push); update the lane REPORT with an honest corrections section (name mechanisms, the L2A precedent) — do NOT silently rewrite history in the report; append the corrected REGISTER PROPOSAL text where the findings touch it.`,
    ``,
    `Return the FixResult: lane "${r.id}", status, commits, summary (what changed per finding + gate results), blockers.`,
  ].join("\n");
}

phase("Apply the round-1 dossier fixes for CO and AD in parallel");

const settled = await Promise.allSettled(
  ROUNDS.map(async (r) => {
    const result = await agent(`${r.id} fix worker`, {
      system:
        "You are an expert OCaml compiler engineer applying a senior reviewer's fix findings in an isolated worktree. " +
        "You fix exactly what the dossier names — no scope creep — run the real gates yourself (forced where caching masks results), " +
        "commit plainly, and report honestly; a gate you cannot pass is escalated, never worked around.",
    }).ask<FixResult>(promptFor(r));
    const count = await world.run("git", ["-C", worktreeOf(r.slug), "rev-list", "--count", `${r.anchor}..HEAD`]);
    const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;
    return { ...result, lane: r.id, commits: measured };
  }),
);

const outcomes = settled.map((s, i) =>
  s.status === "fulfilled" ? s.value : {
    lane: ROUNDS[i].id, status: "blocked" as const, commits: 0,
    summary: "the fix worker session failed before returning", blockers: String(s.reason),
  });

return {
  conclusion:
    `R2 fix rounds complete: ${outcomes.map((o) => `${o.lane}=${o.status} (${o.commits} commits)`).join(", ")}. ` +
    `Next: focused round-2 GLM-5.3 re-reviews (write REVIEW-R2.md), then lane-merge.sh per lane.`,
  fixes: outcomes,
  verified: ["commit counts measured by git rev-list --count <dossier>..HEAD on each lane branch"],
  notCovered: ["independent round-2 re-reviews (dispatched separately)", "merge gates (controller, serial)"],
};
