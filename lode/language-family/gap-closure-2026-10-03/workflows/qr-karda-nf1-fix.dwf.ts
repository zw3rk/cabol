// GAP-CLOSURE — QR-karda NF1 micro-fix (round-2 new finding, controller-ruled).
// The round-2 ACCEPT carries NF1: a bound `tx`signatories` view used as
// membership's right side (or +/ operand) double-untags — emit_as_list's
// LName branch applies PUnListData unconditionally while the bound view
// already emits the untagged list, so the residual CEK-fails every context
// (check-green, always-rejects). Same disease class as the fixed F1; the
// controller rules it FIXED now (one-line class), not shipped-and-followed.

interface FixResult { lane: string; status: "done" | "blocked"; commits: number; summary: string; }

const WT = "/Users/angerman/Projects/zw3rk/cabol-qr-karda-gap01";

phase("Dispatch the NF1 fix worker");

const startHead = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);

const result = await agent("QR-karda NF1 fix worker", {
  system:
    "You are an expert OCaml engineer applying one precisely-diagnosed fix on an existing lane branch. " +
    "Reproduce first, fix minimally per the direction, prove at the value level, commit plainly. " +
    "If the direction proves wrong, report rather than improvise.",
}).ask<FixResult>(
  [
    "Fix round-2 finding NF1 on lane QR-karda, worktree " + WT + " (branch family/qr-karda-gap01; controller repo read-only).",
    "",
    "Finding (round-2 dossier lode/critical-review/gap-closure-qr/qr-karda/REVIEW-R2.md NF1; also the lane's own report uncertainty 9): a bound tx`signatories` view used as membership's right side (or +/ operand) double-untags — emit_as_list's LName branch applies PUnListData unconditionally (src/karda/locked_surface.ml:~2084) while the bound view already emits the untagged list. Reproduction: s:tx`signatories; (datum`beneficiary) in s → checks ok: but pretty UPLC has two nested unListData, residual CEK-fails every context.",
    "",
    "Fix direction (controller ruling): make emit_as_list's LName branch consult the bound name's repr like emit_as_int's RData-name branch does (the F1 precedent in the same file) — skip the PUnListData when the bound view already emitted a list cell — OR, if that is not structurally reachable, refuse bound-view list operands located (KARD-E28xx, message naming the shape). Pick the reachable one; do not restructure.",
    "",
    "Then: (1) a VALUE-LEVEL test (the NF1 reviewer's exact probe: s:tx`signatories; (datum`beneficiary) in s with the beneficiary in a 2-signer list → ACCEPT; wrong-party → REJECT) plus one +/ operand case if you fixed that path too; (2) gates serialized: DUNE_CACHE=enabled direnv exec . dune build -j 1; dune test -j 1 test/karda/ green (37+2 or 37+3); route_sweep --langs karda unchanged (154/53/101/0); five fixture pins byte-identical; (3) report §7: uncertainty 9 updated to fixed-with-commit; (4) commits plain, no trailers, no push. ACL unchanged (src/karda/, test/karda/, the report).",
    "Return: lane 'QR-karda', status, commits, summary.",
  ].join("\n"),
);

phase("Verify the fix commit landed");

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`]);

return {
  conclusion: `QR-karda NF1 fix: ${result.status} (${count.stdout.trim() || "0"} commits). ${result.summary}`,
  lane: result,
  commitsAdded: count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0,
  verified: ["fix commit count measured from the pre-fix HEAD"],
  notCovered: ["focused re-review of the NF1 delta (controller dispatches before merge)"],
};
