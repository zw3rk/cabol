# GAP-CLOSURE W2 — LANE I-A ROUND-2 REVIEW (fix round)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)
date: 2026-10-04
worktree: /Users/angerman/Projects/zw3rk/cabol-ia-gap01 (branch family/ia-gap01)
lane range: ac04a625e..HEAD; fix round: 7de407ba8..0965734b1
  (3 commits: cf33587d1 F1+header, a73841f09 F2 tests, 0965734b1 report)
inputs: round-1 dossier `REVIEW.md` (this directory), controller rulings
`w2-revise.dwf.ts` LANES[0] (I-A), updated `lanes/IA-REPORT.md`,
`work-orders/COMMON-LAWS.md`, `work-orders/WO-I-A.md` (ACL §28-32).

## Verdict: ACCEPT

Every round-1 finding is correctly fixed or correctly disposed, each fix
ships its demanded test and I ran all of them myself, the fix-round diff
stays inside the WO-I-A ACL with pure-additive test changes, the five
locked-fixture pins and route rejections are unchanged, and the report's
corrected quantitative claims all re-derive true. The blocking soundness
bug (F1) is fixed exactly per the ruling and the new spoofer tests
provably catch it — I re-derived the wrong-accept on the pre-fix tree
independently.

## Per-finding dispositions

### F1 (blocking, security) — FIXED, verified in source, artifact, and behavior

The ruling demanded: branch on `id_eq` AND `idx_eq` (both must hold).
`src/adabasic/basic_value_residual.ml:676-692`: `id_eq_k`'s body is now
`Builder.if_ sp (v sp id_eq)` (line 680) descending into the `idx_eq`
chain only on txid match; a txid mismatch takes `(advance acc)` (line
687). Both components must now hold — exactly the ruled shape, nothing
more.

Three independent re-derivations, all run by me at HEAD:

1. **Dead-code triple gone.** `DUNE_CACHE=enabled direnv exec . dune exec
   adabasic -- compile` on both identity forms (sources and outputs in
   /tmp): the round-1 unused-binding warnings for `own_id_eq`/`own_in_id`/
   `own_id` are absent; the only remaining unused-binding warnings are the
   F4 cosmetics (`own_cred_pkh`, `own_presence_pkh`,
   `own_txout_value_data`) plus unused datum decodes — matching the
   report §3 "F1 artifact evidence" exactly.
2. **The txid compare survives and is read.** `grep -o` on the generated
   artifacts: `equalsByteString` count = 3 on the OWN_SCRIPT_CREDENTIAL_EQ
   artifact and 4 on OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT (round 1: 2 and
   3); `own_id_eq_*` appears twice (bound and used) in eq.out.
3. **Behavior.** The ruling probe — see F2 below.

### F2 (blocking, tied to F1) — FIXED, tests run by me, discriminating power independently re-derived

The ruling demanded: same-index/different-txid reject test, foreign
script-locked input, ahead of AND replacing the true own input — both
must reject.

`test/adabasic/test_ia_own_script_identity.ml:315-317` defines
`spoofer_input` = `d_txin ~tx_id:"spoof-tx" ~index:own_index` with a
script-locked output at `other_hash` (own input: txid `"ia-tx-id"`,
`own_index = 0`, `own_hash`; test file lines 39-41, 89-90, 121-123) —
genuinely same-index/different-txid. `test_own_input_spoof_same_index_rejected`
(lines 319-365) drives all three predicates × both placements (ahead:
line 356; replacing: line 360) through the reference CEK
(`assert_reject` → `Eval.is_failure`, lines 219-226), with an
attacker-flavored datum/output aimed at the spoofer's hash, plus the
positive counterpart that the honest own input still matches when the
spoofer precedes it (line 364). Wired as suite case 4 (lines 744-745).

- **Fixed tree (my run):** all six spoof rejections print, e.g.
  `OWN_SCRIPT_CREDENTIAL_EQ(Self): same-index/different-txid spoofer
  ahead: rejected with: error term` … `Ran: 13 tests in: 1.25 seconds.
  OK`.
- **Pre-fix discrimination (my independent re-derivation):** detached
  temp worktree at 7de407ba8 in /tmp with only HEAD's test file
  overlaid (`.envrc` verified byte-identical before `direnv allow`;
  lane worktree untouched, temp worktree removed after; lane `git
  status --porcelain` clean): the suite fails
  `FAILED: Cases: 13 Tried: 13 Errors: 0 Failures: 1` with
  `OWN_SCRIPT_CREDENTIAL_EQ(Self): same-index/different-txid spoofer
  ahead: expected reject, got success` — the exact wrong-accept F1
  predicted, and the exact failure text the report claims (§3 lines
  133-141). The test is genuinely discriminating, not vacuous.

### F3 (minor) — FIXED (report half + module-header half)

The ruling demanded: correct the report's semantics table and the module
header to the implemented both-components match.

- Report: `IA-REPORT.md:96` now reads "matching a candidate only when
  BOTH TxOutRef components hold — bytewise txid AND integer index (a
  partial match advances past the candidate; fixed in round 2, review
  F1)" and the failure-mode column adds "same-index/different-txid
  foreign input (never adopted — regression-tested in both
  placements)". The §7 register proposal gained the same precision.
- Module header: `basic_value_residual.ml:60-66` ("matches only when
  BOTH of its TxOutRef components hold — the bytewise transaction id
  AND the integer output index …") and the walk comment at lines
  669-675. Both now state what the code does; I verified wording
  against the artifact (F1 evidence above), as round 1 asked the next
  reviewer to do.

### F4 (minor) — no action demanded (dossier: cosmetic); correctly recorded

Round 1 demanded no action. Report §6 item 8 records it; my compiles
confirm the F4 cosmetics remain while the round-1 dead triple is gone.
Consistent, no waiver needed.

### F5 (minor, pre-existing, disclosed) — no action demanded; unchanged

Round 1 demanded no action for this lane. `test/adabasic/dune` still
wires only the three stanzas (test_va_value_predicates,
test_ia_own_script_identity, test_ra_select_case_binds); the lane diff
touches that file only additively (the I-A stanza). §6.5 disclosure
stands.

No silently-dropped findings: all five round-1 findings appear in report
§6 item 8 (`IA-REPORT.md:307-333`) with dispositions matching what I
verified.

## Fix-round diff audit (7de407ba8..0965734b1)

- **Paths**: exactly `src/adabasic/basic_value_residual.ml`,
  `test/adabasic/test_ia_own_script_identity.ml`, and
  `lode/language-family/gap-closure-2026-10-03/lanes/IA-REPORT.md` —
  all inside the WO-I-A ACL (src/adabasic/, test/adabasic/, the report
  file); no amendment needed, none claimed. Whole-lane diff
  (ac04a625e..HEAD) also stays in-ACL (plus the round-1 reviewer's own
  REVIEW.md, committed by the review process in 7de407ba8).
- **Module change is confined to the finding**: 19 insertions / 10
  deletions, all inside `ref_comparisons` plus the two comments — no
  refactor of round-1-verified work.
- **No weakened assertions**: `git diff --numstat ac04a625e..HEAD --
  test/` shows zero deleted lines in any test file; the I-A test diff
  is pure additions; the dune stanza is a new additive block.
- **No attribution trailers**: commit bodies of all three fix commits
  are plain (verified via `git log --format='%h|%an|%ae|%b'`).
- **Not pushed**: no remote `family/ia-gap01` (`git branch -r`).
- **No scope creep**: nothing in the fix round touches anything beyond
  F1/F2/F3.

## Report accuracy spot-checks (post-correction)

Three demanded; I re-derived five quantitative claims, all true:

1. Lane suite "Ran: 13 tests … OK" (§3 line 115) — my run: `Ran: 13
   tests in: 1.25 seconds. OK` (count matches; wall time differs, as
   expected).
2. equalsByteString counts 3 / 4 and the dead-code triple gone (§3
   lines 142-151) — re-derived exactly (see F1).
3. F2 regression-power failure text (§3 lines 133-141) — re-derived
   independently in a temp pre-fix worktree, identical failure line.
4. Fixture pins §4 table (lines 187-193) — my `shasum -a 256` at HEAD
   matches all five digests byte-for-byte.
5. Sibling suites 10 / 12 OK (§3 lines 152-153) — my runs: `Ran: 10
   tests … OK`, `Ran: 12 tests … OK`.

No second false claim found.

## Checks run (all by me, at HEAD, in the lane worktree unless noted)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Lane suite: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
  dune exec test/adabasic/test_ia_own_script_identity.exe` → all six
  spoof rejections print (quote above); `Ran: 13 tests in: 1.25
  seconds. OK` (exit 0). **This is the ruling-demanded I-A probe.**
- Siblings: `… dune exec test/adabasic/test_va_value_predicates.exe` →
  `Ran: 10 tests … OK`; `… test_ra_select_case_binds.exe` → `Ran: 12
  tests … OK`.
- Adabasic gate: `… dune test -j 1 test/adabasic` → exit 0; also the
  report's exact commands `… dune build -j 1 @test/adabasic/runtest
  --force` → `Ran: 13 tests … OK` and `… make test-adabasic` → `OK`
  (`uplc_text length: 34933 mode=residual stamp=[RESIDUAL-SC] ok`).
- **COMMON-LAWS pin check** — digests at HEAD:
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  (.cabol), `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`
  (.pascard), `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
  (.abas), `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
  (.karda), `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (.clog) — all five identical to the report's §4 pins and to round 1.
  Route commands: `cabol -- parse` → exit 1, `pascard -- parse` →
  exit 1, `adabasic -- parse` → exit 1 (diagnostic
  `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted
  target name`), `karda -- check` → exit 1, `cardalog -- check` →
  exit 1. Pre-lock rejection baseline unchanged.
- Artifact probes (outputs to /tmp): both identity-form compiles exit 0
  with the warning/count results quoted under F1.
- Pre-fix discrimination run in /tmp detached worktree at 7de407ba8
  (method under F2; lane worktree untouched and clean after).
- **Not run by me**: the report's full-workspace `dune test -j 1`
  five-suite pre-existing-failure table (§3 lines 158-175) — the full
  serialized suite is the controller's merge gate (same division as
  round 1); my scope was the build and the adabasic-language scope,
  both green.

## New findings

None blocking; none at all. One non-finding note for the record: the
worker's own §3 F2 demonstration momentarily checked out the pre-fix
module inside the lane worktree and restored it; I reproduced the same
result without touching the lane worktree, and the tree is clean, so no
process concern remains.
