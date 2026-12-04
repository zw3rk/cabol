// GAP-CLOSURE 2026-10-03 — V-P × R-P integration micro-fix (one Flash lane).
// The controller merge of family/rp-gap01 onto HEAD-with-V-P exposed a
// type-level conflict no text merge could see: R-P added operand variants
// (Int_redeemer_field / Int_redeemer_tag / Bytes_redeemer_field) that make
// V-P's operand-term matches in src/pascard/value_predicates.ml
// non-exhaustive (warning 8 at three+ sites). The lanes' documented
// composition posture is refuse-with-located-diagnostic (RP-REPORT §5/§6:
// mixed value-predicate × redeemer-operand combos refuse PASC-P5-E022).
// The fix lands ON family/vp-gap01 as a merge of family/rp-gap01 + the
// arms, so the controller merges one green branch.

interface FixResult {
  /** Always "V-P×R-P". */
  lane: string;
  status: "done" | "blocked";
  commits: number;
  summary: string;
  /** Every warning-8 site fixed, one line each (file:line — arm added). */
  sites: string[];
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-vp-gap01";
const CTRL = "/Users/angerman/Projects/zw3rk/cabol";

phase("Dispatch the V-P x R-P integration fix worker");

const startHead = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);

const result = await agent("V-P x R-P integration fix worker", {
  system:
    "You are an expert OCaml engineer resolving a cross-lane type-level merge conflict on an existing lane branch. " +
    "You follow the documented composition semantics exactly, run the real gates, commit plainly, and report every site you touched. " +
    "If the semantics are ambiguous for a site, escalate rather than invent.",
}).ask<FixResult>(
  [
    "Integration fix in worktree " + WT + " (branch family/vp-gap01; controller repo " + CTRL + " read-only).",
    "",
    "Step 1 — merge the sibling lane into this branch: git -C " + WT + " merge --no-ff family/rp-gap01 (expect a clean text merge; R-P's diff touches pascard files additively). If it text-conflicts, resolve by union following each lane's own regions, and say so in the report.",
    "",
    "Step 2 — build: DUNE_CACHE=enabled direnv exec . dune build -j 1. The build will fail with warning 8 (partial-match) in src/pascard/value_predicates.ml at sites like bytes_operand_term (around line 407) and int_operand_term-style builders: R-P added Int_redeemer_field / Int_redeemer_tag variants to P.int_operand and Bytes_redeemer_field to P.bytes_operand (see src/pascard/pascore.ml), and V-P's operand-term matches do not cover them.",
    "",
    "Step 3 — fix EVERY such site the build surfaces (there were three at controller-merge time; there may be more in this worktree): add an arm for each new variant returning the documented refusal — the lanes' recorded composition posture is that a value predicate consuming a redeemer-field operand is not yet supported and refuses with the located unsupported-lowering diagnostic (R-P's probe evidence: PASC-P5-E022 'unsupported teaching lowering', surfaced at check; the code lives in the shared teaching-core lowering). Reuse the exact diagnostic channel these builders' existing Error paths feed (the Error string of the operand builders already reaches the located diagnostic surface — match the existing message style, e.g. Error (Printf.sprintf ...) naming the redeemer operand as unsupported in this position). Do NOT attempt to implement actual mixed lowering — refuse is the sanctioned semantics (substrate composition is W2's S-C lane).",
    "",
    "Step 4 — gates, serialized:",
    "  DUNE_CACHE=enabled direnv exec . dune build -j 1  (must be green)",
    "  DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/ --force 2>&1 | tail -3  (the three recorded pre-existing failures — flagship-envelope:5, threshold-v2:15, pascard-pc03-installed-api:0 — are tolerated; NOTHING else may fail; note: the pc03 suite may fail harder solely from the expected digest mismatch after R-P's mli changes — record it and continue, and DO NOT edit the pc03 pin; re-pinning PC-03 is the controller's job at merge)",
    "  dune exec -j 1 test/pascard/test_vp_value_predicates.exe and test_rp_redeemer_fields.exe (both must be green)",
    "Step 5 — extend lode/language-family/gap-closure-2026-10-03/lanes/VP-REPORT.md with an 'integration (V-P x R-P)' section: the merge commit, each fixed site, the refusal semantics, gate evidence.",
    "Step 6 — commits on family/vp-gap01, plain messages, no trailers, no push.",
    "",
    "ACL unchanged (src/pascard/, test/pascard/, the report). Return: lane 'V-P×R-P', status, commits, summary, sites.",
  ].join("\n"),
);

phase("Verify the integration commits landed");

const count = await world.run("git", [
  "-C", WT, "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`,
]);
const mergedRp = await world.run("git", [
  "-C", WT, "merge-base", "--is-ancestor", "family/rp-gap01", "HEAD",
]);

return {
  conclusion:
    `V-P x R-P integration: ${result.status} (${count.stdout.trim() || "0"} commits; rp-gap01 ancestor of HEAD: ${mergedRp.exitCode === 0 ? "yes" : "NO — merge missing"}). ${result.summary}`,
  lane: result,
  verified: [
    "commit count measured from the pre-fix HEAD",
    "family/rp-gap01 verified an ancestor of the fixed branch",
  ],
  notCovered: ["independent review of the integration delta (controller dispatches one before merge)"],
};
