Reviewer: Claude Fable (subagent), lane 67 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-txinfoenv, branch
family/txinfo-envelope-20261110, base main 218d230e1, HEAD bae85605f
(7d473166a, ce9d57896, b4531feef, bae85605f). MAIN comparisons use the
author's detached worktree T/txinfoenv/r1/main-wt at 218d230e1 (its
_build), the lane's own _build (dune build @install -j 1 re-run, nothing
to rebuild), and the fixed evaluator
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Scratch: T/txinfoenv/review-r1/ (survey/, adv/, locked/, corpus/, pubprof/).

# Verdict: REVISE

The gap closure itself is correct and complete (Q1, Q2 hold on my own
survey run and on adversarial rows the survey lacks). The lane is
blocked on Q3: the CardaLog locked route can no longer produce a flat
/ CBOR / blueprint artifact at -O0 and -O1 for programs that bind the
transaction, including the locked FC01 vesting fixture, and the cause
is a structural duplication the lane exposes, not an unavoidable cost.

# BLOCKING

## B1. `cardalog compile -O 1 --blueprint` (and -O 0) fails on the locked vesting fixture; MAIN succeeds

Probe (from the lane worktree, `direnv exec`):

    cardalog compile test/family/locked_fc01/family_vesting_claim.clog \
      -o out.uplc -O 1 --blueprint out.bp.json

| level | MAIN text / depth / flat / blueprint | HEAD text / depth / flat / blueprint |
|---|---|---|
| default (O3) | 30321 B / 231 / 827 B / yes | 38143 B / 231 / 986 B / yes |
| -O 0 | 524841 B / 817 / 4613 B / yes | 713512 B / 982 / **none / rc=1** |
| -O 1 | 185749 B / 631 / 2545 B / yes | 671894 B / 960 / **none / rc=1** |
| -O 2 | 77607 B / 405 / 2180 B / yes | 262864 B / 634 / 4259 B / yes |
| -O 3 | 30321 B / 231 / 827 B / yes | 38143 B / 231 / 986 B / yes |

(depth = max paren+bracket nesting of the UPLC text; flat = bytes from
`pluc --echo --output-format flat`.) HEAD stderr at -O 0 and -O 1:
`cardalog compile: blueprint tool phase failed: pluc flat encode exited 2`;
pluc itself says `Parse error: Term nesting too deep in flat encode`.
The compiler's blueprint path is `pluc_flat_encode`
(src/cardalog/cardalog_main.ml:375-399), so no artifact path can emit
CBOR for this program at -O0/-O1 on HEAD. The UPLC text still
evaluates (survey o1 rows all have verdicts; valid accepts), so the
failure is confined to flat/CBOR/blueprint. Scratch:
T/txinfoenv/review-r1/locked/summary.txt and the .log files beside it.

The same program at -O 1 under `--unchecked=ledger-context` is
byte-identical to MAIN (63116 B), so the regression is the checked
default path only.

Root cause (three facts, all verified on the artifacts):

1. The gate already duplicates its body. `expect_maybe_datum`
   (src/cardalog/purpose_shape_gate.ml:314-327) calls `k ()` in both the
   Just and the Nothing branch, and `k` ends in `(fun () -> body)`
   (line 453), so the whole locked program body is emitted twice.
   Pre-existing (lane 61/63): MAIN -O 0 already carries two copies
   (`addInteger` count 2, 524 KB).
2. At -O1/-O2 the CPS continuation sweep used to absorb the second
   copy: MAIN -O1 has exactly one `k_shared_k_76` binder and the body
   appears once (`addInteger` 1). The sweep runs under
   `sweep_depth_cap = 427` CPS levels (src/cps/optimize.ml:1355-1362,
   1419-1424; budget = cap - cps_max_depth, zero shares when the tree
   is already deeper, transform_perform.ml:1885-1894).
3. The lane's TxInfo walk (`check_tx_info`, purpose_shape_gate.ml:
   409-417; strict `take_fields` over 16 fields at -O1 = 16 x
   (nullList/if/headList/tailList) binds) sits on the path above the
   body and pushes CPS depth past the cap. Budget goes to 0, no share
   runs, both copies of the body are emitted (HEAD -O1: 0 `k_shared`
   binders, `addInteger` 2, every body builtin exactly doubled:
   unIData 2->4, unBData 2->4, unListData 1->2, equalsInteger 34->64),
   and the resulting nesting (960) exceeds pluc's flat-encode ceiling.
   The 486 KB growth is therefore NOT "the gate walk duplicated inside
   each locked clause" (the gate wraps the assembled body once,
   locked_lower.ml:956-967); it is the pre-existing Just/Nothing body
   duplication no longer being shared.

Programs without a body to duplicate are not affected: all six
cardalog-unused-* at -O 0/1/2 encode on HEAD (e.g. spending -O1 82703 ->
152455 B text, flat 1498 -> 1909 B, depth 317 -> 482).

Locked program sweep (every `export_validator` .clog outside lib/,
184 modules; 85 compile on both sides at both levels, 99 fail on both
sides identically; T/txinfoenv/review-r1/corpus/summary.txt):
- default: 39 byte-identical, 46 grow by exactly +159 flat bytes
  (+6996 lovelace each at 44/B before cpu/mem), none lose encodability.
- -O 1: 39 byte-identical; 39 grow (+410/+411 B; CU-125-hydra-on-chain
  -scripts +4282 B, its duplicated body still fits); **7 programs that
  flat-encode on MAIN no longer encode on HEAD**: the vesting-shaped
  test/cardalog/boundary_id/{owner_wins, shadow_tx_info_before,
  shadow_tx_info_after, shadow_tx_out_ref_before,
  shadow_tx_out_ref_after, shadow_validity_range_before,
  shadow_validity_range_after}.clog (185.7 KB / 2545 B -> 671.9 KB /
  none), plus the FC01 fixture above = 8 locked programs with no -O1
  artifact.

Fix direction (inside the single lowering path, no new route):
(a) In `Purpose_shape_gate.gate_term`, bind the continuation once
    (a `letcont` join point entered by `TContApp` from both Maybe
    branches, and likewise for `expect_tag_in`) instead of calling
    `k ()` twice. This removes the structural duplication at every
    level, independent of the sweep budget; the -O0 size then also
    drops below MAIN's.
(b) For the locked route, skip the gate's TxInfo walk when the lowered
    clauses already decoded `tx_info` (the body's own ledger-shape walk,
    locked_lower_common.ml:727-760 `constr_skips`/`ledger_shape_name`,
    proves tag 0 + exactly 16 under ledger-context with named checks:
    MAIN survey locked-cardalog default txinfo:tag1/15/17/0 = reject/
    check). Keep the walk for heads that bind the transaction to `_`
    (cardalog-unused-*), which is exactly what the removed
    `~skip_txinfo_envelope:true` comment said. This also recovers the
    +159 B default collateral on vesting and rewarding.clog (Q4) and the
    two default check->evaluator moves on their short-TxInfo rows.
Either (a) or (b) alone unblocks the -O0/-O1 artifact; (a)+(b) is the
clean result. Re-run the survey afterwards: verdicts must stay as on
HEAD.

# Nonblocking notes

N1. FC06 dispatch under `--unchecked=ledger-context` is not MAIN's
    behaviour: default-unchecked and o1-unchecked outputs grow
    717 -> 878 and 1477 -> 1887 flat bytes (+8395 / +22088 lovelace
    on the valid claim), and the six TxInfo rows move evaluator ->
    check. The route ignores the flag (gate under `all_on`,
    fc06_dispatch_family.ml:675-679, pre-existing), so "equal to MAIN
    wherever the route supports the flag" is arguably vacuous, but the
    author's report says "unchecked unchanged" for FC06 only in verdict
    terms. Record it as a disclosed cost; the real fix is threading the
    policy into this route (out of scope).
N2. The -O1 fee rises are missing from the author's table. From my
    survey (valid accept row, fee = 44*flat + 0.0577*mem +
    0.0000721*cpu): cardalog-unused-* o1 +22132.41 each
    (flat +411), port-cardalog-fc06 o1 +22088.41 (+410), port-karda/
    adabasic-fc04 o1 +25909.80 (+482); locked-cardalog o1 not
    computable (B1). Default-level rises match the author's numbers
    exactly (+8457.66 / +8552.58 / +8545.66 unused, +9745.88 fc04,
    +8395.03 fc06, +8457.66 locked vesting).
N3. The default-level D2-direction kind moves (check -> evaluator) on
    locked-fc01-cardalog and rewarding-cardalog `root.0:missing_field`
    (guard compare) and locked-cardalog txinfo:15 / txinfo:0 (survey)
    are allowed by D2 but are a diagnostics regression on programs
    outside the gap set, caused by the redundant gate walk running
    ahead of the body's own named check. Fix (b) above removes them.
    rewarding.clog (scripts/cost/programs/rewarding.clog) is a second
    collateral program the author's fee table does not list.
N4. `expect_tag_in` (purpose_shape_gate.ml:252-258) has the same
    `k ()`-per-alternative duplication as `expect_maybe_datum`; it
    only touches the Credential payload (2 tags) today but the same
    join-point fix applies.
N5. Tests: the new cells assert verdicts only (Accept/Reject) for the
    cardalog-unused, karda-fc04 and adabasic-fc04 suites; the -O1
    "named check" claim is pinned only in the FC06 suite
    (`assert_check`). A reject-kind assertion at -O1 in the other
    three suites would pin D2's -O1 half; the survey covers it today.
N6. Fail-on-MAIN for the new cells is established indirectly: the
    survey's MAIN rows for the same contexts accept (G1) or fault
    (G2a/G2b), and the committed test contexts are those rows; the
    author did not run the HEAD test binaries against MAIN
    compilers. Acceptable.
N7. Code quality: the four source edits are minimal and in the right
    seams (one flag drop per CardaLog route, one `~payload:true` on the
    Karda array-live finalizer, one extra disjunct in the AdaBasic
    `payload_gate`). Comments are accurate except
    fc06_dispatch_family.ml:665-667 ("the arms never read TxInfo"):
    on MAIN the six TxInfo rows faulted via unConstrData, so something
    on the route did unwrap it raw; the sentence is harmless but
    imprecise. The single lowering path is preserved (no new route,
    no per-language fork); the Karda/AdaBasic fixes reuse the lane-63
    fused backend guard (`Residual_sc_fragment.term ~payload:true`).

# Verified

Q1 Gap closure (own survey run, scripts/test/family/ledgershape_survey.py,
HEAD bindir vs --main-bindir main-wt, 212 records, 40 compile failures =
the unchecked refusals, identical on both sides;
T/txinfoenv/review-r1/survey/results.json):
- G1 cardalog-unused-{spending,minting,rewarding,certifying,voting,
  proposing}: all 8 TxInfo rows accept on MAIN at default and o1;
  on HEAD o1 all 8 reject/check; default: tag1 and 17 reject/check,
  kind_{int,bytes,list,map}, 15 and 0 reject/evaluator (D2: unConstrData
  / headList fault on the same input). 96 rows.
- G2a port-cardalog-fc06: txinfo kind x4, 15, 0 evaluator -> check at
  default, o1 and both unchecked configs (24 rows). txinfo:tag1 and 17
  were already check on MAIN.
- G2b port-karda-fc04 and port-adabasic-fc04: ctx:tag1, ctx:arity4,
  txinfo:tag1/15/17 accept -> reject/check; payload.root.2.0 wrong_kind
  x4, txinfo kind x4, txinfo:0 evaluator -> check; default and o1
  (56 rows). Both ports now byte-match port-pascard-fc04's flat size
  (540 / 1127 B).
- Total 178 row changes = exactly the author's count; 2 of them are the
  N3 locked-cardalog default moves. No other row differs.
- Unchecked: locked-cardalog, cardalog-unused-spending/minting,
  locked-pascard, locked-cabol default-unchecked and o1-unchecked
  outputs are byte-identical MAIN vs HEAD (cmp); karda/adabasic/pascard
  fc04 refuse the flag on both sides; FC06 see N1.
- The lane's suites run directly on HEAD (-j 1 build, OUNIT_RUNNER=
  sequential, dune env vars reproduced): test/cardalog/
  test_ledgershape_payload 17/17, test_fc06_datum_envelope 4/4,
  test/karda/test_ledgershape_payload 46/46, test/adabasic/
  test_ledgershape_payload 48/48, test_eq_total_decode 7/7.

Q2 No collateral:
- All 172 valid controls accept (survey). Every non-gap row has the same
  verdict and kind on both sides.
- Adversarial rows the survey lacks (T/txinfoenv/review-r1/adv/probe.py,
  probe-results.json; MAIN and HEAD artifacts compiled by me at default,
  -O 1 and unchecked for locked-cardalog, cardalog-unused-spending/
  minting, port-cardalog-fc06, port-karda/adabasic/pascard-fc04,
  locked-pascard, locked-cabol): inputs = List [I 0, I 1]; inputs,
  outputs, redeemers, signatories, mint, validity range swapped
  List<->Map / Constr; fee as bytes; txid as int; all 16 fields I 0;
  all 16 fields List []; a huge TxInfo (3000 inputs, 1000 datums, 300
  extra signatories); 300-deep nested inputs; a Constr tag 2^40
  TxInfo; a 17-field Constr inside field 15. Result: MAIN == HEAD on
  every row of every program except txinfo_tag_huge on the gap
  programs (accept -> reject/check, the closed hole). Per-field kind
  swaps accept on every route that does not read the field, on all
  five languages alike: the family law is envelope-only (tag 0 +
  exactly 16), and the shared backend gate states the same
  (src/backend/purpose_gate.ml:348-359); the order's "correct kinds"
  is met for the TxInfo node itself. The huge TxInfo accepts where
  the body allows it, with the gate adding about +5.5M cpu on locked
  vesting (381.0M -> 386.6M).
- Guard manifest (author's guard-main/head.json re-diffed by me):
  20 flips, 18 on gap rows, 2 = N3.

Q3: see B1. Shipped tests: no dune test compiles the locked CardaLog
fixture at -O1 and flat-encodes it (test_locked_fixture.ml compiles
only the PasCard fixture at O1), which is why the author's gates passed;
the public CLI path fails. The five-output public profile
(`--source ... --family-diagnostic`) rejects locked modules with
CLOG-RESIDUAL-SC on both sides (not a regression).

Q4: default-level deltas confirmed (N2). The duplicated walk is
avoidable: see fix (b). The body's own decode under ledger-context is
the lane-63 fused walk for this route and already proves the envelope
whenever a clause binds the transaction.

Q5 Re-pins:
- FC06 F1 counts: the only change in the shared decode is one
  unConstrData site and the 16 field heads of the TxInfo walk
  (+1/0/+16 at O0 and O1/O2, +1/0/+15 at O3 where one head floats);
  pinned alongside value cells (valid accept + 8 TxInfo rejects at
  default and o1, test_txinfo_envelope) in a suite that passes. F2
  reverse duals evaluator -> check are the G2a rows. Value-backed.
- adabasic dune registration: recomputed with the test's own `digest`
  over the HEAD stanza = 3811fb56...d6198 (MAIN stanza = 50b38960...
  b3306); make test-adabasic-registration-inventory 33/33 OK;
  make test-register-numbers OK.

Q6: see N7. Source diff is 4 files / 36 lines; no change to the
backend, the CPS pipeline or any public contract; the only new
dependency edges are test-side (dune deps on the FC04 ports and the
cardalog-unused fixtures).

Not run (per rules): full dune test, heavy.sh, lake/Lean. Not re-run
(reused author evidence after independent re-diff): guard.py compare,
cost-fixture/unchecked matrices, family portfolio, golden-uplc,
example-sourcemaps.
