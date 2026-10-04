// GAP-CLOSURE — XR-adabasic round-2 fix (the REJECT's small, in-ACL fixes).
// Round-1 F1: test_adabasic.ml's shape walkers miss the four new expr_node
// constructors → the main suite does not build. F2: the report claimed those
// gates green while the author's own logs carried the error — return-contract
// breach. F3-F5: report wording + two defense-in-depth nits. Fix all five.

interface FixResult { lane: string; status: "done" | "blocked"; commits: number; findingsDisposition: string[]; summary: string; }

const WT = "/Users/angerman/Projects/zw3rk/cabol-xr-adabasic-gap01";

phase("Dispatch the XR-adabasic fix worker");

const startHead = await world.run("git", ["-C", WT, "rev-parse", "HEAD"]);

const result = await agent("XR-adabasic fix worker", {
  system:
    "You are an expert OCaml engineer applying an independent reviewer's findings on your lane branch. " +
    "You fix exactly what the findings demand, run the demanded gates, commit plainly, and report honestly. " +
    "If a fix direction proves wrong, report rather than improvise.",
}).ask<FixResult>(
  [
    "Fix the round-1 REJECT on lane XR-adabasic, worktree " + WT + " (branch family/xr-adabasic-gap01; controller repo read-only).",
    "Read the dossier first: lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW.md (verdict REJECT, five findings). Then:",
    "F1 (blocking): test/adabasic/test_adabasic.ml:7073-7142 (a3a_core_expr_shape) and any other non-exhaustive site — add the four new expr_node constructors' arms in the file's own rendering idiom (the same arms the QR-cabol resolution added for its constructors: faithful shape strings, no assert false). `direnv exec . dune build -j 1` (plain, full repo) MUST be green.",
    "F2 (return contract): rewrite report §3/§6.8 to the truth — the suite did not build; the fix commit and its own captured tails are now the evidence (re-run test_adabasic.exe and quote the tail; the FC00–FC07 canonical adabasic examples' parse outcomes too). Withdraw the false claims explicitly.",
    "F3: correct the 'no pre-lane program can have' sentence (the reviewer's VALIDATOR V REWARDING + CONTEXT-prefix probe shows the pair was reachable and rejected ABAS-E2402 at base; your boundary changes the diagnostic to ABAS-XR-CORE at the same span — record that as the honest statement).",
    "F4: tighten basic_rewarding_residual.ml:343's tag check to exact-tag-or-unreachable form if it is a two-line change (PLt [raw_tag;1] → exact 0/1 membership) with the negative-tag test case; else disclose why unreachable and record it — your choice, documented either way.",
    "F5: fix resolve_bound's mislabeling message (basic_rewarding_residual.ml:708-711) to name the actual condition (literal beyond host-int range) and add the 2^70 check-side probe result to the report (whichever way it goes, honestly).",
    "Gates, serialized: DUNE_CACHE=enabled direnv exec . dune build -j 1 GREEN (full repo, plain); dune test -j 1 test/adabasic/ green incl. test_adabasic.exe and test_xr_rewarding.exe; dune test -j 1 failure-set check vs lode/language-family/gap-closure-2026-10-03/base-test-failures.txt (one rerun for flakes); route_sweep --langs adabasic unchanged (154 HOLD vs sweep-qr-final-reverification.jsonl); five fixture pins.",
    "Commits: plain messages, no trailers, no push. ACL unchanged (src/adabasic/, test/adabasic/, the report).",
    "Return: lane 'XR-adabasic', status, commits, findingsDisposition (one line per F1-F5), summary.",
  ].join("\n"),
);

phase("Verify the fix commits landed");

const count = await world.run("git", ["-C", WT, "rev-list", "--count", `${startHead.stdout.trim()}..HEAD`]);

return {
  conclusion: `XR-adabasic fix: ${result.status} (${count.stdout.trim() || "0"} commits). ${result.summary}`,
  lane: result,
  commitsAdded: count.exitCode === 0 ? parseInt(count.stdout.trim(), 10) || 0 : 0,
  verified: ["fix commit count measured from the pre-fix HEAD"],
  notCovered: ["focused re-review of the fix delta (controller dispatches before merge)"],
};
