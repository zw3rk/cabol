// GAP-CLOSURE 2026-10-03 — M-A round-3 micro-fix (single lane, one finding).
// The W2 round-2 reviewer's N1: the '>=1 COMPUTE bind' guard was implemented
// as '>=1 Let-kind Core.Bind', which legacy LET statements also elaborate to
// — so the pure-legacy probe P3 (LET X = A + 1 / REQUIRE X >= A / ACCEPT),
// ABAS-E2401-rejected at base, compiles at HEAD. Fix: make COMPUTE
// distinguishable at elaboration and require it; pin P3; correct the report.

interface FixResult {
  lane: string;
  status: "done" | "blocked";
  commits: number;
  summary: string;
}

const WT = "/Users/angerman/Projects/zw3rk/cabol-ma-gap01";

phase("Dispatch the M-A compute-kind fix worker");

const startHead = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);

const result = await agent("M-A compute-kind fix worker", {
  system:
    "You are an expert OCaml engineer applying one precisely-diagnosed fix on an existing lane branch. " +
    "Follow the reviewer's fix direction exactly, run the demanded gates, commit plainly, report honestly. " +
    "If the fix direction proves wrong, say so rather than improvising.",
}).ask<FixResult>(
  [
    "Fix one round-2 finding on lane M-A, worktree " + WT + " (branch family/ma-gap01; controller repo read-only).",
    "",
    "Finding N1 (round-2 dossier lode/critical-review/gap-closure-w2/ma/REVIEW-R2.md — read it first): parameterized_arithmetic_plan's saw_compute guard tests for a Let-kind Core.Bind, but legacy LET (e.g. 'LET X = A + 1') elaborates to exactly that node (basic_check.ml:727-729 -> bind_checked_declaration), so the pure-legacy program P3 'PARAMETER A AS INT / LET X = A + 1 / REQUIRE X >= A / ACCEPT' — ABAS-E2401-rejected at base ac04a625e — compiles at HEAD (415-byte plan artifact). Additive-only breach, same class the round-1 ruling blocked.",
    "",
    "Fix (the reviewer's direction): make COMPUTE distinguishable at elaboration — e.g. a Compute binding kind (or an explicit marker) set ONLY in the COMPUTE arm of basic_check.ml (around :1297-1327; basic_core.ml is in your ACL) — and require THAT in the walk's Bind arm (adabasic_canonical_cli.ml:775-779) instead of the generic Let kind. Legacy LET must no longer satisfy the plan.",
    "",
    "Then:",
    "1. Pin test P3 exactly (LET-arith body stays ABAS-E2401-rejected; probe both sides if you want the evidence in the report — the reviewer already recorded base behavior).",
    "2. Keep the round-2 pin tests green (P1 stays E2401; P2's purpose-guarded artifact byte-identical; the COMPUTE-positive cases still route).",
    "3. Gates, serialized: DUNE_CACHE=enabled direnv exec . dune build -j 1 green; dune runtest test/adabasic --force -j 1 green; dune runtest test/family --force -j 1 green.",
    "4. Correct MA-REPORT.md: the 'the plan lands only bodies that use the new COMPUTE form' claim must be true now (record the N1 finding, the fix, and the P3 pin).",
    "5. Commit(s) on family/ma-gap01, plain messages, no trailers, no push.",
    "",
    "ACL unchanged (src/adabasic/, test/adabasic/, the report). Return: lane 'M-A', status, commits, summary.",
  ].join("\n"),
);

phase("Verify the fix commit landed");

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`]);

return {
  conclusion: `M-A compute-kind fix: ${result.status} (${count.stdout.trim() || "0"} commits). ${result.summary}`,
  lane: result,
  commitsAdded: count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0,
  verified: ["fix commit count measured from the pre-fix HEAD"],
  notCovered: ["independent re-review of the fix (controller dispatches a focused reviewer before merge)"],
};
