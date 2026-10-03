// GAP-CLOSURE 2026-10-03 — V-K merge-gate micro-fix (single lane, single task).
// The W1 merge gate caught a defect the reviews missed: V-K added the
// `Value_view` variant to Surface.canonical_route (src/karda/surface.mli)
// but never added the arm to test/karda/clients/ox_fl_w2_api_compat_client.ml,
// whose exhaustive match now fails warning 8 in the fl-w2 api-compat compile
// (fl-w2-installed-client:1 and :8 on the merged tree). One Flash worker,
// one fix, then the controller re-gates and merges.

interface FixResult {
  /** Always "V-K". */
  lane: string;
  status: "done" | "blocked";
  /** Commits added by this fix. */
  commits: number;
  /** What was done, one sentence. */
  summary: string;
}

phase("Dispatch the V-K api-compat client fix worker");

const startHead = await world.run("git", [
  "-C", "/Users/angerman/Projects/zw3rk/cabol-vk-gap01", "rev-parse", "HEAD",
]);

const result = await agent("V-K api-compat client fix worker", {
  system:
    "You are an expert OCaml engineer applying one precise fix on an existing lane branch. " +
    "You make exactly the change asked, run the demanded tests, commit once or twice with plain messages, " +
    "and report honestly. If the fix is impossible as described, say so instead of improvising.",
}).ask<FixResult>(
  [
    "Fix one merge-gate finding on lane V-K, worktree /Users/angerman/Projects/zw3rk/cabol-vk-gap01 (branch family/vk-gap01; controller repo read-only).",
    "",
    "Finding: src/karda/surface.mli's canonical_route now includes `Value_view (your lane's addition), but test/karda/clients/ox_fl_w2_api_compat_client.ml's exhaustive route match (around lines 211-212, the `Fc01 | `Fc03 | `Fc05 | `Array_live | `Unsupported identity arm) lacks the arm, so the fl-w2 api-compat compile fails with warning 8 (partial-match) — fl-w2-installed-client cases 1 and 8 fail on the merged controller tree.",
    "",
    "Fix BOTH findings (both inside your test/karda/ ACL):",
    "  (a) add `Value_view to that match arm (the only canonical_route match in the client — grep to confirm);",
    "  (b) case 8 'public API delta': test/karda/installed_api_baseline.json lacks src/karda/value_view.mli entirely — add value_view.mli to installed_filenames AND a digests entry (compute the digest with the same mechanism the manifest's existing entries use — mirroring how the file's other entries were produced; the suite's digest_of hard-fails on a missing entry).",
    "Do not touch other clients or src/. Then:",
    "1. DUNE_CACHE=enabled direnv exec . dune build -j 1",
    "2. DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/ --force 2>&1 | tail -3 (must be green — fl-w2-installed-client included)",
    "3. Extend the lane report lode/language-family/gap-closure-2026-10-03/lanes/VK-REPORT.md with a short 'merge-gate fix' section: the finding, the fix commit, the green suite evidence.",
    "4. Commit(s) on family/vk-gap01, plain messages (suggest: 'gap-closure(vk): add Value_view arm to fl-w2 api-compat client — merge-gate finding').",
    "",
    "ACL unchanged (src/karda/, test/karda/, the report). No attribution trailers; never push.",
    "Return: lane 'V-K', status, commits, summary.",
  ].join("\n"),
);

phase("Verify the fix commit landed");

const count = await world.run("git", [
  "-C", "/Users/angerman/Projects/zw3rk/cabol-vk-gap01",
  "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`,
]);

return {
  conclusion: `V-K api-compat client fix: ${result.status} (${count.stdout.trim() || "0"} commits). ${result.summary}`,
  lane: result,
  commitsAdded: count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0,
  verified: ["fix commit count measured from the pre-fix HEAD"],
  notCovered: ["re-review of the fix delta (controller dispatches a focused reviewer before merge)"],
};
