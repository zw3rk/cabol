// RESIDUAL-CLOSURE R3 — XA fix round (after wave-2 round-1 REVISE).
// One GLM-5.3-Flash worker; subagent_model = Flash per the provider law.

interface FixResult {
  status: "done" | "blocked";
  commits: number;
  summary: string;
  blockers: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-xa-res01";

phase("Apply the XA round-1 dossier fixes in the lane worktree");

const headBefore = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);
const anchor = headBefore.exitCode === 0 ? headBefore.stdout.trim() : "";

const result = await agent("XA fix worker", {
  system:
    "You are an expert OCaml engineer applying a senior reviewer's fix findings in an isolated worktree. " +
    "You fix exactly what the dossier names, run the real gates yourself, commit plainly (no trailers, never push), " +
    "and report honestly; a gate you cannot pass is escalated, never worked around.",
}).ask<FixResult>([
  `You are the fix-round worker for lane XA (adabasic governance purposes, residual-closure R3 wave 2).`,
  `Worktree: ${WT} (branch family/xa-res01; HEAD = the round-1 REVISE dossier commit — run git log -1 to anchor; tree clean).`,
  ``,
  `Read first: lode/critical-review/residual-closure-r3/xa/REVIEW.md (on this branch) — your findings are its list. The merge-blocking one:`,
  ``,
  `F1 (HIGH): CERT_CREDENTIAL_IS's cert-kind classification in src/adabasic/basic_governance_residual.ml:349-355,383-434 is INVERTED vs the authoritative Conway TxCert encoding. The reviewer verified against PlutusLedgerApi/V3/Data/Contexts.hs at tags 1.30.0.0, 1.40.0.0 and master (all identical) — credential-carrying kinds: RegStaking(0), UnRegStaking(1), DelegStaking(2), RegDeleg(3), RegDRep(4), UpdateDRep(5), UnRegDRep(6), AuthHotCommittee(9), ResignColdCommittee(10); pool kinds: PoolRegister(7), PoolRetire(8). The lane treats 0/1 as pool and 2-9 as credential-carrying. Runtime-confirmed: a REAL RegStaking cert with matching credential REJECTS (mislabeled pool registration); real PoolRegister machine-faults on the PubKeyHash; ResignColdCommittee rejects as unknown.`,
  `FIX: correct the tag table; fix the fixtures (test_xa_governance.ml:121-126 bake in the same wrong table with invented constructor names like TxCertStakeRegister — replace with REAL Conway kinds); fix doc comments, the report rows, and the ABA-32 register-proposal text (the false table is asserted as fact there); re-run the certifying CEK matrix on corrected real-Conway kinds (accept on real RegStaking+matching credential; pool kinds named well-formed 'no'; ResignColdCommittee classified).`,
  ``,
  `F2 (MEDIUM, folds into F1): the report and ABA-32 proposal state the false table with constructor names that do not exist in Conway — correct with the code fix; the controller applies ABA-32 only after this.`,
  `F3 (LOW): the ABAS-E2280 parser branch is now unreachable dead code (validator_purpose_word and purpose_context_purpose recognize the same six words, syntax_parser.ml:1304-1321) while the report calls it live 'defense in depth' — either delete the dead branch or restate its status honestly in the report.`,
  ``,
  `Gates (serialized, DUNE_CACHE=enabled, --force where caching masks): build; test_xa_governance suite green on the CORRECTED fixtures; full failure-set gate vs lode/language-family/residual-closure-2026-10-05/base-test-failures.txt (17 signatures, 0 NEW, one rerun discriminates the known flake classes); sweep --langs adabasic 0 REGRESS; fixture pins + five route exits unchanged. Report corrections section per the L2A/MP precedent (name the mechanism; keep round-1 text as history).`,
  ``,
  `Return the FixResult (status, commits, summary with gate tails, blockers).`,
].join("\n"));

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${anchor}..HEAD`]);
const measured = count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0;

return {
  conclusion:
    `XA fix round ${result.status}: ${result.summary} Branch HEAD ${anchor}. ` +
    `Next: focused round-2 GLM-5.3 re-review (writes REVIEW-R2.md), then lane-merge.sh xa r3.`,
  fix: { ...result, commits: measured },
  verified: ["commit count measured by git rev-list --count <dispatch-HEAD>..HEAD on the lane branch"],
  notCovered: ["round-2 re-review (dispatched separately)", "merge gates (controller)"],
};
