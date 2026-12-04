# AdaBasic B05 R2 review

## Dispatch snapshot

- Verdict: IN PROGRESS.
- Authorized attempt: one corrected-environment GLM dispatch only.
- Lane cwd: `/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1`.
- Expected clean base: `ff09115d6d23a48f84f0f627f14dd8d8d4f85af2`.
- ACL: `src/adabasic/**`, `test/adabasic/**`.
- Work order: `/private/tmp/cabol-completion-20260908/adabasic/WO-ADABASIC-B05-SOURCE-COORDINATES-R1.md` (used in place; not copied or rewritten).
- GLM lane/logdir: `adabasic-b05-r2`, `/private/tmp/cabol-completion-20260908/adabasic/glm-r2`.
- Bound: 900 seconds using the unmodified `glm-bounded-sync.sh` and its actual `ps` checks.
- Pre-dispatch state: clean branch `family/adabasic-cps-spans-r1` at exact expected base.

## Dispatch result

- The unmodified bounded wrapper started successfully with actual `ps` checks and an isolated process group (`PGID=60649`).
- The same shell called `glm_bounded_wait` immediately after `glm_bounded_start`.
- The dispatch reached the 900-second bound and returned `124`. The process group was reaped. No retry was made.
- GLM log: `/private/tmp/cabol-completion-20260908/adabasic/glm-r2/adabasic-b05-r2.log` (75 bytes): `Error: Turn was cancelled. (traceId: 747478cc-80d1-4fc6-ae74-16eacb5409f7)`.
- Metadata: `/private/tmp/cabol-completion-20260908/adabasic/glm-r2/adabasic-b05-r2.meta.env`. It records `BASE_TIP=ff09115d6`; timeout cancellation prevented the dispatch script from appending `EXIT` and `END_TIP`.
- Bounded wrapper log: `/private/tmp/cabol-completion-20260908/adabasic/glm-r2-bounded.log` (empty because the dispatch wrapper captured GLM output in its lane log and was killed before its summary).

## Commit and ACL review

- Exact final head: `97c119c40c7d0358bf3e7c7df771645799a5340e`.
- New commit: `97c119c40 test(adabasic): RED truthful public parameter coordinates`.
- Changed paths: `test/adabasic/dune`, `test/adabasic/test_b05_source_coordinates.ml` only. ACL: PASS.
- `git diff --check ff09115d6..97c119c40`: PASS.
- Worktree after commit: clean.
- Commit attribution: no `Co-authored-by`, `Generated-by`, or similar trailer.
- Public API: unchanged. The commit changes tests only.

## Test review

- New tests call the shipped public `Cabol_adabasic.Adabasic.Adabasic_canonical_cli.compile_source_for_output` route and decode its shipped `Source_map_v3`; they do not reimplement lowering.
- The tests independently pin canonical FC05 Claim declaration and repeated-use coordinates, a shifted-line/column control with the same semantics, Cancel and Refund routes, filenames, and byte-identical pretty/compact UPLC.
- Focused command:
  `ADABASIC_B05_CLAIM=examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas ADABASIC_B05_CANCEL=examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas ADABASIC_B05_REFUND=examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas OUNIT_RUNNER=sequential timeout --kill-after=10s 120 dune exec test/adabasic/test_b05_source_coordinates.exe`
- Focused result: exit `1`; 5 cases, 4 expected RED failures, 1 pass. Claim, moved-coordinate control, Cancel, and Refund expose false declaration/use coordinates. The Claim UPLC identity case passes.
- No full suite was rerun. The GLM attempt timed out without a repair, and the controller explicitly required reuse of the same-head results for a failed attempt. Prior evidence remains: OX-B05 10/10 PASS; installed API 10/11 FAIL only on the obsolete raw `Basic_ir.cmi` hash; full `make test-adabasic` exit 2 with that same reported failure; goldens 86/86 and example maps 83/83 unchanged.

## Acceptance and verdict

- PASS: a real public-route RED regression now demonstrates the blocker, including repeated uses, shifted coordinates, additional routes, and UPLC identity.
- FAIL: GLM committed no production source-coordinate repair.
- FAIL: GLM committed none of the approved AB07 installed-boundary replacement.
- FAIL: the new focused test remains red (4/5 failures), so the lane cannot pass or merge.
- No manager/frontend edits, reset, merge, push, golden refresh, or second dispatch occurred.

`FAIL`: keep the unmerged RED commit as recoverable evidence. Residual work is the production declaration/use attribution repair, then the exact approved AB07 test-boundary update and green focused/full gates.
