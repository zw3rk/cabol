verdict: ACCEPT
# Karda library resolution — narrow second review
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: grok-4.7

## Scope

Reviewed exactly `git diff 0d1b15059..HEAD` on `family/eq-karda`, HEAD `decc1170cfc5968de790b044c6d1dab0901c3b2e`. The diff contains `src/karda/locked_resolve.ml`, `src/karda/locked_check.ml`, `test/karda/dune`, and the new `test/karda/test_karda_lib_scope.ml`. It contains no library, fixture, example, emitter, other-language, or existing-test changes. `git diff --check 0d1b15059..HEAD` passed.

The round-1 medium finding is closed by a resolution rule. No required change remains within this review's scope. The round-1 accepted semantics and exclusions remain accepted; this is not another language-boundary audit.

Evidence roots used below:

```text
R = /Users/angerman/Projects/zw3rk/cabol-eq-karda
H = /Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
T = /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
B = T/bin3
A = T/eq/karda/r2
S = T/codex/eq/karda-probes/r2-review
```

All results below are independent reviewer runs unless explicitly described as author logs. Scripts, source programs, UPLC, compile/evaluator argument arrays and raw outputs are under S. Only this dossier was written in the worktree. No build, dune, lake, commit, push, or source edit was performed.

The installed Karda executable resolves to `R/_build/default/src/karda/karda_main.exe`. Executable SHA-256 identities:

| Compiler | SHA-256 |
|---|---|
| Reviewed compiler | `e89e6a71534b7b303f1b1289aab95743e534c42899177402a66f4e4de5aeadd5` |
| Saved round-1 compiler, `A/bin-r1/karda` | `b0ad1a41152de6e51e60336fea19527bf2f25094f6ddf84936134a1ff65cb115` |
| Original base, `B/karda` | `cfe656d33a6fca595a0703deef142ff9e16038f72efad28e70902aca04c5758b` |

The saved round-1 binary matches the digest recorded in REVIEW.md. `pluc --version` reports `pluc version 0.2.0`; the Nix store path happens to contain `pluc-0.1.0`. Both guard matrices use protocol-parameter SHA-256 `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

## The resolution rule

`locked_resolve.ml:135` implements `resolve_in_scope`. The current inlining stack frame determines the body's scope (`stack_name` at line 87; `in_library_body` at line 90). In a library body it filters the lambda list to `RoleLibrary`; it does not special-case primitive spellings. Outside a library body it retains program lambdas. `resolve_static` still checks the inlining table before that lambda list (`locked_ast.ml:461`).

Consequently a library's own parameters and static bindings resolve first, then its library lambdas, then expression primitives when resolution returns `SNone` (`locked_check.ml:546–559`). A program helper cannot capture a library-written primitive call. Library siblings remain available. `lambdas_for` preserves the complete lambda list, so program code remains available when the library explicitly applies a passed callback.

`check_call` resets the callee's environment/table, binds the explicitly supplied arguments, pushes that callee's role-marked frame, and restores the table on return (`locked_check.ml:882–921`). Entering a user callback therefore restores program-first lookup even underneath library frames. A callback is not discarded because its name resembles a primitive. The changed resolver is also used for name values, projections, static arguments, static return values and static bindings, not only direct ECall.

I read the shipped `src/karda/lib/PlutusV3.karda` lambda bodies and independently derived their primitive application heads, excluding lambda parameters, library siblings and `require` statements. The exact set is **cast, constrTag, constrFields, count, first**, matching the author's set. `S/library-calls.json` preserves the extracted names. In particular, `unwrapJust` calls `constrTag`, `constrFields`, `count`, `cast`, and `first`; the named purpose adapters call `cast`, `constrTag`, their Apply sibling, and explicit callback parameters. This is a scope rule rather than five name-specific branches.

Replayed the original round-1 probe script as `python3 S/replay.py`: 23 compile attempts, 19 successful programs, 342 evaluator runs. The four existing located refusals remain `alias-entry`, `rebinding-before-entry`, `inline-type` (`KARD-E2801`), and `any-explicit-cast` (`KARD-E2905`). No previously accepted conclusion was reopened.

For each unused helper below, the always-true spending policy compiles and gives:

| Unused program helper | Well-formed references | Malformed references |
|---|---:|---:|
| `cast:{[type;cell] cell}` | 4 accept | 14 error-term rejects |
| `constrTag:{[x] 0}` | 4 accept | 14 error-term rejects |
| `constrFields:{[x] x}` | 4 accept | 14 error-term rejects |
| `count:{[x] 0}` | 4 accept | 14 error-term rejects |
| `first:{[x] x}` | 4 accept | 14 error-term rejects |

The four good references cover empty bytes/zero, `c01tx`/negative index, 65-byte id/large positive integer, and empty id/large negative integer. The fourteen bad references cover nonconstructors, wrong tags, missing/extra fields, wrong field kinds, and nested wrong-kind cells. Every negative above is `reject`/`check`, with pluc's `Encountered error term`; none is an evaluator fault. Both imported `TxOutRef` collision orders, local/parameter/type-name controls, and user helpers named `unwrapJust`, `spendingValidator`, and `spendingValidatorApply` retain their expected results. Evidence: `probe-compiles.json`, `probe-results.jsonl`.

## Soundness probes

Used exactly five additional program files, run by `python3 S/soundness.py`. All five compile and each accepts four well-formed references, explicitly rejects the fourteen malformed references, and explicitly rejects a good-reference context whose datum deadline changes from 1000 to 1001: **95 evaluations, zero unexpected outcomes**.

| Program | Discriminating behavior |
|---|---|
| `callback-helper.karda` | The callback calls user `count`, whose body reads ``x`deadline``. It accepts only deadline 1000. Library `count` must still inspect the Just field list. |
| `callback-primitive-name.karda` | The explicitly supplied callback itself is named `constrTag`; it calls user helper `first`, which reads the deadline. The adapter's own `constrTag`/`first` remain primitives. |
| `nested-combinators.karda` | `anyValidator` applies user `outer`; `outer` creates and applies a `spendingValidator` projection to raw context Data in its redeemer; the inner adapter invokes user `inner`. Both user bodies call `count` returning 7, while the inner adapter requires primitive `count` returning 1. The outer body calls its helper again after the nested library call. |
| `returned-projection.karda` | A user helper returns an `eqDeadline` projection, the callback binds and applies it, and the projected user body calls user `count`. This exercises static return/binding resolution as well as a callback. |
| `nested-validator.karda` | The spending callback invokes library `validator`, which invokes a zero-argument user callback calling user `count`. On return the spending callback calls its own `count` again and reads the datum deadline. |

The nested spending context is actual serialized Data, not a reconstructed evaluator result. It is carried in the outer context's raw redeemer because a checked context itself is not a valid raw cast operand. Changing the inner datum deadline proves the inner callback runs. Original probes with false user `spendingValidatorApply` and bogus user `unwrapJust` also prove library-to-library calls still select the library sibling.

The first setup run used deadline 1500 while the named harness datum contains 1000, and attempted unsupported checked-context reuse/top-level helper-result binding. I corrected these probe inputs within the same five programs. Initial compile/results are retained as `initial-soundness-*`; they are not counted as product defects. Final sources, argument arrays, raw outputs and results are in `soundness-compiles.json` and `soundness-results.jsonl`.

## Unchanged programs

Ran `python3 S/unchanged.py` on **all 178** `*.karda` files recursively under `examples/` and `test/family/`, using the actual source paths and public `compile FILE -o OUTPUT` route with three compilers: B/karda, the saved round-1 compiler, and the reviewed compiler. Each invocation has a 60-second timeout and a separate fresh output path. Compared compilation exit status, emitted text-UPLC SHA-256, and round-1/new stdout/stderr. Per-source provenance, commands and results are in `unchanged-results.json`; the compact hash table is `unchanged-summary.json`.

**Round 1 → reviewed:** 140 successful compilations have identical UPLC hashes; 38 sources refuse in both compilers with identical exit status and diagnostics. All 178 also have identical round-1/new stdout/stderr. No emitted program changed. The author's phrase “UPLC sha256 of all 178” needs this evidence qualification: the 38 refusals emit no UPLC and cannot contribute a successful hash comparison.

The comparison includes every one of the 13 Karda family contracts under `examples/family/contracts/`: FC00 port; FC01 claim/port/refund; FC02 port; FC03 port; FC04 port; FC05 cancel/claim/port; FC06 port/refund; FC07 port. It also includes the locked fixture and all 155 corpus example sources, exceeding the requested 30-source sample.

**Original base → reviewed:** all 22 successfully compiled sources whose emitted programs were unchanged by round 1 are still byte-identical: the 13 family contracts plus `examples/karda/{shared_paid_to,shared_signer,shared_signer_count,shared_valid_from,vault_s3_cancel}.karda` and `examples/karda/legacy/{array_showcase,vault_fixture_residual,vault_s3_residual_sc,vector_paid_to}.karda`. The other 118 successful sources already changed in round 1 and retain exactly those round-1 hashes. The 38 base refusals remain refusals. This separates the authorized earlier library strictness change from this resolution fix.

Locked fixture UPLC SHA-256: original base `9fba8823d70af7f7600fa4564e424a19e255528c7b4512fee493c1d89d990a66`; round 1 = reviewed `8191e145eba9322466bd463606780a40605f556d9a929ab2b5a2574ee1cec306`. Its source SHA-256 remains `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`.

## Round-1 results preserved

Executed `python3 S/gates.py`. Its `*.argv.json` files contain expanded commands. In outline:

```sh
python3 H/guard.py matrix --bindir B --out S/matrix-base.json --work S/matrix-base-work [all 14 Karda --case IDs]
python3 H/guard.py matrix --bindir R/_build/install/default/bin --out S/matrix-new.json --work S/matrix-new-work [same IDs]
python3 H/guard.py compare S/matrix-base.json S/matrix-new.json --out S/compare.json
python3 H/measure.py --bindir R/_build/install/default/bin --case locked-fc01-karda --out S/cost-locked.json --work S/cost-locked-work
python3 scripts/test/family/route_sweep.py --langs karda --out S/sweep-r2.jsonl
```

Both matrices exited 0, each with 1,942 rows at mutation depth 8. Source digests match the actual snapshot source files and worktree counterparts; context names/digests, evaluator and parameters agree between matrices. The 13 nonlocked UPLC hashes are unchanged. All 18 assigned accepting rows remain accepting; I used their actual `accept.<name>` keys, independently avoiding the author's summarizer name mismatch.

The compare exits 1 as expected, reporting exactly nine flips, all on `locked-fc01-karda`, all **accept → reject/check**:

```text
malformed.reference_extra_field
malformed.reference_integer
malformed.reference_tag_1
mutate.vesting_claim.root.2.0.0:wrong_kind
mutate.vesting_claim.root.2.0.1:wrong_kind
mutate.vesting_claim.root.2.0:extra_field
mutate.vesting_claim.root.2.0:missing_field
mutate.vesting_claim.root.2.0:wrong_kind
mutate.vesting_claim.root.2.0:wrong_tag
```

No other verdict/rejection-kind change, reject-to-accept, or experiment error occurred. Totals are accept 1,262 → 1,253; explicit reject 351 → 360; evaluator reject 329 → 329. These are exactly the round-1 changes.

The accepting locked-fixture measurement reproduces **CPU 36,886,328; memory 137,775; witness 1,175 bytes** (flat encoding 1,169 bytes), using the same evaluator/parameters. These are on-chain execution units and double-CBOR witness bytes. Measurement exited 0. The route sweep exited 0: **155 rows, 155 HOLD, zero IMPROVE/REGRESS**. HOLD retains its existing parse/check-status meaning, including unchanged rejections.

## Tests

Independently ran the prebuilt executables, with sequential OUnit runners, no cache writes and logs redirected to S:

```sh
_build/default/test/karda/test_karda_lib_scope.exe -runner sequential -no-cache-filename -output-file S/ounit-scope.log
_build/default/test/karda/test_karda_txoutref_strict.exe -runner sequential -no-cache-filename -output-file S/ounit-strict.log
```

Both exited 0: **9/9 scope tests; 3/3 strictness tests**. The new suite has one AST-derived primitive-set assertion and eight value tests (five unused helpers, own-shadow-count, two imported-type orders). Each value test compiles through `Surface.compile_auto` and evaluates real artifacts on three good and five bad references: 64 evaluations. It asserts Unit success and the exact `Failure("error term")` outcome (`test_karda_lib_scope.ml:114–135`), not source-text matches or synthetic dictionaries.

Ran `python3 S/negative-control.py` through the saved round-1 compiler on the same five unused-helper source forms. `cast` and `first` refuse compilation (`KARD-E2827`, `KARD-E2905`), so the new tests' required compilation fails there. `constrTag` and `count` compile but explicitly reject all four good references; `constrFields` compiles but faults at `unListData` on all four good references. Thus the new positive assertions fail on the round-1 compiler. This is independent evaluator evidence, not an unperformed claim that I rebuilt the old OUnit executable. No old assertions or pins were weakened in this diff.

I inspected the author's forced-suite logs rather than rebuilding. In `A/test-karda-3.log`, the install-client test fails at lines 870–925 because `family_datums.cmxa` is absent; that archive is built at line 929. At lines 2072–2074, PasCard main fails because the `Cabol_pascard__Product_compile` alias target is missing; its bytecode interface/module compilation appears at line 2076, after the failure. The same ordering appears in repeated logs. The new nine scope tests pass at lines 2612–2616, and the three strictness tests pass at lines 2604–2609.

These logs support missing build/install ordering dependencies, not a Karda resolution/value regression. The author's separate `test-installed-client-direct.log` records all 10 tests passing after installation. `test-karda-5.log` instead skips eight of those ten tests; that run is not a substitute for the direct result. The PasCard failure persists in the broad runs, so I do not claim a green full `test/karda` gate or a repaired build graph. Its exact root cause was not independently established by a build; the ordering evidence is sufficient to treat it as outside this four-file semantic fix.

## Register text

Read `T/eq/karda/register-proposal.md`. On the requested **shipped PlutusV3 adapter** scope, its statements now hold: the reference cast precedes the datum; it requires constructor/tag 0/exactly two fields/bytes then integer; arbitrary byte lengths and integer signs are permitted; malformed references reach Error; unused primitive-named helpers cannot capture library calls; explicitly passed callbacks and program-owned primitive shadowing still work. The older `s: Spending` exclusion remains the round-1 accepted boundary, also covered by unchanged family-program hashes and the guard.

Independently reran its executable DO/DON'T via `python3 S/proposal_check.py`, adapting only output/matrix paths from the author's script. **70 rows, zero failures**, on always-accept, all five unused helpers, and the own-shadow-count program. Each accepts the ordinary reference, empty id, negative index and `c01tx`; each explicitly rejects tag 1, an extra field, an integer reference, a non-bytes id, a non-integer index and a one-field reference. Its acceptance-row check also independently reports `ACCEPT_ROWS 18 NOT_ACCEPT 0`. The five new soundness programs substantiate the callback/shadowing paragraph beyond these shape checks.

As recorded in round 1, the scope is the shipped adapter, which the proposal names in its resolution paragraph. “Every program” is a statement about programs using that adapter, not a new compiler seal over deliberately replaced sibling `PlutusV3.karda` text. Keep that existing qualification explicit when incorporating the entry; this review does not extend it to arbitrary replacement libraries. No register or policy file was changed.

## Findings

None within the narrow second-round scope. The sole required round-1 resolution finding is closed. No remaining implementation, regression-test, or preserved-result change is required for this verdict.

## What you did not check

- No source-to-binary reproducibility check, build, dune, lake, full-suite rerun, or build-graph repair. Supplied binaries were identified by digest.
- No reopening of accepted round-1 shape semantics, other-language differences, legacy-boundary design, or optimization questions.
- No exhaustive enumeration of arbitrary user programs, custom replacement adapters, or imported modules. The resolution code was read and five additional soundness programs were exercised.
- No live-chain deployment, alternative evaluator/cost model, proof qualification, or production-readiness claim.
- No changes outside this dossier in the worktree; scratch evidence is under S. No commit was made.
