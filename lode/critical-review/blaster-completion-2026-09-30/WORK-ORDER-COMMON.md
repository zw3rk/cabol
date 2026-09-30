# WORK-ORDER-COMMON — binding terms for every campaign work order

This file is incorporated by reference into each `WO-*.md`. Violations are
cause for REJECT at supervisor review.

1. **Objective boundary.** Implement exactly your work order. No scope
   expansion, no drive-by fixes, no refactors outside the assigned files.
   If you believe adjacent work is needed, STOP and report it as a finding.
2. **ACL.** Write only inside the allowed write paths named by your WO.
   Never edit, stage, or commit anything else — including files another lane
   owns. Read access is unrestricted within your worktree.
3. **Frozen CABOL surface.** Do not change the CABOL lexer, parser, grammar,
   public syntax, migrated corpus syntax, or frozen language-family sources.
   Fixes land in Blaster validation/lowering/generated Lean/runner/tooling.
   New regression fixtures use existing frozen syntax only.
4. **TDD.** Demonstrate the failing case first (red), then the correct case
   (green) with your implementation. Never weaken or edit an existing correct
   test to make broken behavior pass. Every fix gets negative + positive
   coverage at the available test seam.
5. **Bounded commands.** Every command you run that could exceed ~120 s gets
   an explicit `timeout`/wrapper bound. Never run `lake`, `nix build`, or
   `nix develop` heavyweight targets unless your WO explicitly names them
   (none in Wave B do). Prefer `bash -n`, `python3 -m py_compile`, targeted
   script harnesses, `make <script-only-target>`.
6. **Git.** One or more clean semantic commits on your task branch, authored
   with the configured identity only. Never push. Never create
   `Co-authored-by:`/`Generated-by:`/`Assisted-by:`-style trailers. Commit
   messages state what and why.
7. **Self-review before handoff.** Inspect your complete `git diff
   <base>..HEAD`; verify ACL compliance; confirm each required test ran and
   its exact command + exit code.
8. **Handoff format.** Finish with a report containing: commits (full SHAs);
   base commit; every verification command with exit code; red→green evidence
   for each change; complete diff stat; remaining risks / open questions;
   explicit statement that the ACL and frozen-surface rules were obeyed.
9. **A worker never approves its own work.** Your report is a claim; the
   supervisor verifies the diff and reproduces checks before ACCEPT.
10. **Unrelated dirt.** If you find pre-existing untracked/modified files in
    your worktree that predate you, leave them untouched and report them.
