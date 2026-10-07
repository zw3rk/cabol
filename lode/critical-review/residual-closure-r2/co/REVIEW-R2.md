verdict: ACCEPT

# R2 lane CO round-2 focused re-review — F1–F4 fix verification

reviewer: GLM-5.3 (residual-closure r2 CO round-2 focused re-review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-co-res01`, branch `family/co-res01`.
Range `93545a41f..HEAD` (2 commits: `68eec5598` F1+F3 code+tests,
`665e36931` F2+F4 report+register). This reviewer is neither the round-1
reviewer nor the author; every check below was run by me at fix HEAD.

## Re-verdict per finding

### F1 (HIGH) — FIXED, exactly per the round-1 prescription

The round-1 prescription: refuse REDEEMER/TX-INFO outright via the
existing located "always present" class; for the SPENDING payload root
either refuse or answer the constant "not omitted". The fix implements
the two-tier dispatch verbatim (`src/cps/transform_expr.ml:2536-2562`):

- `is_root pieces.txinfo` → located refusal ("…is the script context's
  tx-info argument, which is always present and carries no optional
  wrapper");
- `is_root pieces.redeemer` → same class for the redeemer;
- `is_root pieces.datum` → `mk_value (VBool false)` — the is-omitted
  probe answers the constant false; the parser's NOT spelling negates at
  the existing `CondNot` arm.

The payload-root constant choice's justification verified against the
code, not the prose:

- the S-02A Just gate is real: `src/cps/transform.ml:5460-5461`
  (`~tag:P.Maybe.just_tag`, `~tag_error:"S-02A: Spending datum is not
  Just"`) and `:5464` (`~fields:[(0, datum_var)]`) — the preamble
  validates the Maybe wrapper and binds **field 0 of the Just**, the
  unwrapped payload, to the datum root before any body statement. A
  Nothing datum fails the script in the preamble (still covered by
  `test_co_lock_form_omission_gate_semantics`, re-run by me: OK), so the
  constant is a true answer at every body point, never a guess.
- the "refusing would retract the CBL-33 LOCK form" premise is real: the
  locked fixture itself spells the payload-root LOCK form at
  `test/family/locked_fc01/family_vesting_claim.cabol:47`
  (`IF VESTING-DATUM IS NOT OMITTED`); a refusal there would break the
  pinned locked surface.
- the non-Spending claim verified: `datum_var` is bound **only** in the
  Spending branch (`grep` → transform.ml:5427/5464 only); Minting/
  Certifying/Rewarding/Voting/Proposing bind literal names
  (CURRENT-POLICY-ID :5487, CURRENT-CERTIFICATE :5503, CURRENT-STAKE-CRED
  :5528, CURRENT-VOTER :5541, CURRENT-PROPOSAL :5557 — report cites
  :5556, one line off; mechanism true). Round 1's `TVar param_name` on a
  non-Spending payload root was a latent unbound-var probe; the constant
  never dereferences the root. Strict improvement, as claimed.

The five reviewer probe cases are mirrored as value-level tests and I
drove each individually (`-only-test`, Skip counts confirm exactly the
targeted case ran):

```
$ test_call_cps.exe -only-test "CALL Statement CPS Tests:196"   # TAG-1 payload, both spellings + TAG-0 inverted
Ran: 198 tests in: 0.11 seconds. OK: Cases: 198 Skip: 197
$ test_call_cps.exe -only-test "CALL Statement CPS Tests:197"   # Constr-1 + integer redeemer compile-refusals
Ran: 198 tests in: 0.12 seconds. OK: Cases: 198 Skip: 197
$ test_features.exe -only-test "CABOL Tests:24"                 # TX-INFO root located refusal (line 27 + needle)
Ran: 42 tests in: 0.11 seconds. OK: Cases: 42 Skip: 41
$ test_features.exe -only-test "CABOL Tests:25"                 # REDEEMER root located refusal
Ran: 42 tests in: 0.11 seconds. OK: Cases: 42 Skip: 41
$ test_qr_route_landing.exe -only-test "qr-route-landing:7"     # probe-count + payload-root zero-probe pin
Ran: 26 tests in: 0.11 seconds. OK: Cases: 26 Skip: 25
```

Case-by-case against the round-1 probes (assertion directions verified
by reading the test source, outcomes by running): TAG-1 present payload
`IS NOT OMITTED` now ACCEPTs (round 1 REJECTed this exact present
datum); TAG-1 present payload `IS OMITTED` REJECTs; TAG-0 present
payload `IS OMITTED` REJECTs (inverted control); `Constr 1 [I 7]` and
`I 5` redeemers are compile-refused with the located always-present
message before the evaluator runs (asserted `compile_failed`, not a
runtime verdict — neither the wrong answer nor the `unConstrData`
runtime error is reachable); TX-INFO root compile-refused, located at
the exact IF line. The round-1 four CEK tests re-run at fix HEAD
(indices 192–195), all OK — the shipped core is not regressed.

### F2 (MEDIUM) — FIXED, honest corrections record

Commit `665e36931` is additions-only (275 insertions, 0 deletions): the
round-1 report text stands as written with pointer annotations marking
what the R2 FIX ROUND section supersedes — history rewritten nowhere.
The corrected semantics table row-by-row matches what executes (I
cross-checked each row against the dispatch code): nested optionals /
deeper Data chains lower to the presence probe; the payload root emits
**no probe** and answers the constant NOT-omitted (tag-independent);
REDEEMER, TX-INFO, and the argument-record roots are located compile
refusals with the exact diagnostics the code emits; unknown names keep
`UndefinedCondition`. The corrected REGISTER PROPOSAL describes the
executed mechanism (probe for nested, constant for the payload root,
refusals for the always-present roots) — the round-1 "wrapper-tag read
at the top level" overstatement is gone. F1's narrative names the
mechanism and the consequences (L2A precedent followed).

### F3 (LOW) — FIXED

`qr_omission_eval` now maps `Unsupported msg` to its own `Qr_unsupported`
outcome that fails both `qr_expect_accept` and `qr_expect_reject` (the
xr convention; diff verified). All 26 qr cells still pass, confirming no
verdict depended on the folded mapping.

### F4 (NOTE) — recorded, DON'T extended

The corrected DON'T names `IF REDEEMER IS [NOT] OMITTED` /
`IF TX-INFO IS [NOT] OMITTED` as compile refusals and ties them to the
compile-refused→runtime-error conversion class; the OCCURS DYNAMIC
corner is honestly kept open with its scope reason (needs a `src/common`
ADT carrier, outside the lane ACL). Present and accurate.

## The qr linkage correction is genuine, not a dodge

Round 1's qr probe-count test declared VESTING-DATUM as the sole 02
child of SCRIPT-CONTEXT — positionally the TX-INFO slot
(`src/common/linkage_role.ml`: `txinfo = at 0`), an unsound shape for
the very test that pinned the probe count. The fix's linkage correction
declares the real spending shape (TX-INFO/REDEEMER/SPENDING-INFO >
VESTING-DATUM > CLAIM-WINDOW) and was in fact structurally forced: the
old shape's root probe would now (correctly) refuse. The replacement
counts on the nested CLAIM-WINDOW (the fully-evaluated class), pins the
payload root's IF adding **zero** probes (the constant's structural
signature), and the malformed-shapes test now asserts both root
refusals. Strengthening, no round-1 assertion weakened; the truth-table
test (qr:8) is untouched and green.

## Gates I ran (all at fix HEAD)

1. Scoped suites:
   `test_call_cps.exe` — "Ran: 198 tests in: 0.22 seconds. OK";
   `test_features.exe` — "Ran: 42 tests in: 0.12 seconds. OK";
   `test_qr_route_landing.exe` — "Ran: 26 tests in: 0.12 seconds. OK".
2. Failure-set gate, serialized
   `DUNE_CACHE=enabled direnv exec . dune test -j 1` (exit 1 as the base
   set demands). Extracted failing signatures vs
   `base-test-failures.txt`: **SETS-IDENTICAL-17/17** (`diff` empty;
   17 run = 17 base, 0 NEW, 0 missing). No extras appeared in my run —
   no rerun discrimination needed (the fix report's run-1 Equivalence
   Tests:3 / reg-c07 extras did not reproduce, consistent with the
   recorded host flake classes). The GENERATED-PROPERTY-FAILED line is
   the r1-close-recorded benign backlog output, not a failing signature.
3. Fixture pins (`shasum -a 256` ×5): e04afa5e…, 3a8ae2ce…, 964b9604…,
   ad279f33…, a806be07… — byte-identical to the round-1 report table;
   `git diff fc599bb93..HEAD -- test/family/locked_fc01/` empty.
4. Five locked routes at HEAD: cabol/pascard/adabasic `parse`,
   karda/cardalog `check` — exit 0 ×5.
5. Sweep `route_sweep.py --langs cabol`: "sweep: 154 rows  HOLD 154
   IMPROVE 0 REGRESS 0".
6. Process: fix range touches exactly
   `src/cps/transform_expr.ml`, `test/test_call_cps.ml`,
   `test/test_features.ml`, `test/test_qr_route_landing.ml` (amendment
   scope; its `test/dune` stanza untouched), `CO-REPORT.md`; parser
   untouched (empty diff); no trailers in either commit message; no
   remote configured (nothing pushed); ledgers/register/corpus files
   untouched.

## Residual notes (non-blocking, for the record)

- One citation off by one line in the report (CURRENT-PROPOSAL :5556 vs
  actual :5557); the mechanism it cites is verified true.
- The corrected proposal's DO example now spells the nested CLAIM-WINDOW
  optional rather than the payload root — the more conservative example,
  consistent with the corrected semantics; the payload-root LOCK form
  remains shipped and tested.

## Verdict rationale

ACCEPT. The round-1 HIGH defect is fixed exactly as prescribed — the
two-tier dispatch eliminates every silently-wrong and runtime-error
shape the round-1 review demonstrated, with the payload-root constant
independently justified by the preamble code (and keeping the locked
surface compiling); the wrong-answer class is now compile-refused or
truly answered. The honesty gaps (F2/F4) are corrected additively
without rewriting history, the F3 fold is hardened, and every gate
re-runs clean under my own hand: 198/42/26 scoped, 17/17 failure-set
identity, 0 REGRESS sweep, byte-identical pins, five routes exit 0.
Nothing remains that a further revise round would change.
