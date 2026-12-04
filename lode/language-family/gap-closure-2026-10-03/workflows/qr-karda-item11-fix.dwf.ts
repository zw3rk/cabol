// GAP-CLOSURE — QR-karda item-11 micro-fix (needle-site sibling, controller-ruled after focused NF1 review).
// The round-2 ACCEPT carries ITEM11: a bound `tx`signatories` view used as
// membership's right side (or +/ operand) double-untags — emit_as_list's
// LName branch applies PUnListData unconditionally while the bound view
// already emits the untagged list, so the residual CEK-fails every context
// (check-green, always-rejects). Same disease class as the fixed F1; the
// controller rules it FIXED now (one-line class), not shipped-and-followed.

interface FixResult { lane: string; status: "done" | "blocked"; commits: number; summary: string; }

const WT = "/Users/angerman/Projects/zw3rk/cabol-qr-karda-gap01";

phase("Dispatch the ITEM11 fix worker");

const startHead = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);

const result = await agent("QR-karda ITEM11 fix worker", {
  system:
    "You are an expert OCaml engineer applying one precisely-diagnosed fix on an existing lane branch. " +
    "Reproduce first, fix minimally per the direction, prove at the value level, commit plainly. " +
    "If the direction proves wrong, report rather than improvise.",
}).ask<FixResult>(
  [
    "Fix round-2 finding ITEM11 on lane QR-karda, worktree " + WT + " (branch family/qr-karda-gap01; controller repo read-only).",
    "",
    "Finding (controller ruling on report §7 item 11 + the focused NF1 reviewer's reproduction): a bound view as the NEEDLE of a list-left membership double-untags through a different arm — emit_as_data's repr-blind LName pass-through (locked_surface.ml:~2078-2080) feeds the already-untagged list into vector_membership_fold's unconditional needle untag (~1882-1887). Reproduction: s:tx`signatories; m:s in (datum`signatories); count:+/m; → check ok: but pretty UPLC has THREE unListData (the third is the illegitimate needle re-untag); residual CEK-fails every context. Direct require of the shape is already refused located KARD-E2822 — only the fused-reduction path is affected.",
    "",
    "Fix direction (controller ruling): extend the proven repr consult to the needle path — either emit_as_data's LName branch emits the raw Data for RList-bound names so vector_membership_fold's needle untag consumes the untagged list correctly (adjust the fold's needle handling consistently with the repr), OR make vector_membership_fold consult the needle's repr and skip its untag for RList, OR refuse the bound-view-needle shape located (KARD-E28xx). Pick the smallest reachable one consistent with the two proven fixes; do not restructure.",
    "",
    "Then: (1) a VALUE-LEVEL test (the exact probe: s:tx`signatories; m:s in (datum`signatories); count:+/m; with the needle present → ACCEPT; absent → REJECT) — assert_accept demands Eval.is_unit_success so the accept arm genuinely discriminates; (2) gates serialized: DUNE_CACHE=enabled direnv exec . dune build -j 1; dune test -j 1 test/karda/ green (39+1 minimum — the NF1 round took it to 39); route_sweep --langs karda unchanged (154/53/101/0); five fixture pins byte-identical; (3) report §7: uncertainty 11 / §7 item 11 updated to fixed-with-commit; (4) commits plain, no trailers, no push. ACL unchanged (src/karda/, test/karda/, the report).",
    "Return: lane 'QR-karda', status, commits, summary.",
  ].join("\n"),
);

phase("Verify the fix commit landed");

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`]);

return {
  conclusion: `QR-karda ITEM11 fix: ${result.status} (${count.stdout.trim() || "0"} commits). ${result.summary}`,
  lane: result,
  commitsAdded: count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0,
  verified: ["fix commit count measured from the pre-fix HEAD"],
  notCovered: ["focused re-review of the ITEM11 delta (controller dispatches before merge)"],
};
