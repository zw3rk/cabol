# Bank-09 B-T0-R3 source verification of the Fable5 design

**Date:** 2026-08-10

**Review mode:** cleared-context Sol-xhigh, read-only

**Controller branch:** `audit/2026-06-17-findings`

**Rejected T0-R2 base:**
`33c54e84b5a72a0fcd6998fb2d5d56b9fe227276`

**Pinned preparation patch SHA-256:**
`f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97`
(the controller copy is byte-identical to the rejected-lane base)

This packet verifies the facts marked **[verify]** in
`lode/FABLE5-BANK09-T0-PREFIX-EMITTER-RESPONSE-2026-08-10.md`. It is a source
and API audit only. No Lean, Lake, preparation, replay, product command, or
implementation ran. It does not accept B-T0 or change any formal claim.

## Verified call graph

The specialized dispatcher calls `cabolRunCekStep` at
`scripts/blaster_prep_cek.patch:572-584`. The complete route to the nested
calls is:

```text
cabolRunCek
  -> cabolRunCekStep
  -> cabolRunReturn
  -> cabolRunRightApplication / cabolRunLeftApplication
  -> cabolApplyBuiltinValue
  -> cabolEvalBuiltinAndRun
  -> cabolEvalBuiltinArgsAndRun
  -> cabolRunUnConstrData / cabolRunDataProject
  -> five nested cabolRunCek calls
```

There are exactly five nested calls, at patch lines 1109, 1146, 1151, 1156,
and 1161. `scripts/test_blaster_prep_cek_patch.sh:40` already guards that
count.

The minimal explicit observation-context signature set is:

- `cabolUnsupportedFallback`;
- `cabolRunCekStep`;
- `cabolRunEval`;
- `cabolLookupVar`;
- `cabolRunReturn`;
- `cabolRunForceFrame`;
- `cabolRunRightApplication`;
- `cabolRunLeftApplication`;
- `cabolApplyBuiltinValue`;
- `cabolRunConstructorArgument`;
- `cabolRunCaseScrutinee`;
- `cabolRunConstantCase`;
- `cabolEvalBuiltinAndRun`;
- `cabolEvalBuiltinArgsAndRun`;
- `cabolRunUnConstrData`; and
- `cabolRunDataProject`.

This set covers the five nested runs and every throwing fallback which must
retain operational failure provenance.

## Verified stop and failure producers

`cabolSelectedError` is defined at patch lines 550-551. The fuel-zero call at
line 564 must be tagged `fuelExhausted`. Every other call to this helper is a
`selectedError` carrying its existing source reason; the relevant ranges are
636, 698-700, 715, 731, 760-767, 784-796, 835-943, 1070-1078, 1102,
1120-1140, 1195-1214, 1262-1320, 1335-1338, 1357, and 1376.

Five direct Error producers exist:

| Patch line | Source meaning | Required tag |
|---:|---|---|
| 801 | missing Boolean case branch | source-site `semanticError` |
| 805 | missing Boolean case branch | source-site `semanticError` |
| 829 | non-Boolean `IfThenElse` argument | source-site `semanticError` |
| 1354 | head/tail on empty `DataList` | source-site `semanticError` |
| 1373 | head/tail on empty `PairDataList` | source-site `semanticError` |

Line 829 has no existing textual reason. R3 must use a stable source-site name
and must not invent a quotation or claim that the producer supplied text.

The structural terminal test at line 562 must distinguish exact `Halt` from
exact terminal `Error`; an ambiguous `value` tag is rejected. Residual
producers occur at lines 1081, 1084, 1088, 1115, 1180, 1230, 1239, 1248,
1257, 1339, 1358, and 1377. The two `cabolDataCaseState` `.done` producers are
structural suspension/residual results, not Halt or Error.

The `.done e` after `throwError` at line 548 is unreachable and should be
removed, not assigned a fake stop category.

`cabolLookupVar` throws at lines 643 and 653. These paths also need typed
operational failure recording before rethrow; recording only
`cabolUnsupportedFallback` is incomplete.

## Verified declaration-identity seam

The `initial` expression is lambda-valued at patch lines 525-529.
`lambdaTelescope` opens it at line 1387, the root `cabolRunCek` returns the open
body at line 1388, and `mkLambdaFVars xs result` closes it at line 1389.
`cabolOptimizePrepWithSpecializedCek` therefore returns the closed root at
lines 1393-1394, and `preprocessImp` receives that closed expression at line
1399.

Pinned `PreProcess.lean:35-58` creates `propDef` from this closed value and
installs it at lines 59-60. Lean 4.24 provides `Environment.find?` and
`ConstantInfo.value!`, so post-install retrieval is available. R3 must compare:

1. the open worklist result against the prefix's final open root;
2. the closed `mkLambdaFVars` result against the value submitted to the checked
   declaration; and
3. that submitted value against the post-`addDecl` installed
   `DefinitionVal.value`.

It must also ship enough structure for the independent Python consumer to
recompute those comparisons. Boolean assertions alone are not evidence.

## Verified expression and toolchain facts

The preserved body representation still hashes to
`5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`.
Its exhaustive `Lean.Expr.*` constructor representation contains:

- 6,821 applications;
- 38 bound variables;
- 5,234 constants;
- one lambda;
- 1,551 literals; and
- zero `Lean.Expr.mdata` nodes.

R3 must nevertheless run a live recursive constructor census and fail closed
if `.mdata` appears. Fable's illustrative `mdataNode e` is rejected because it
drops the metadata map and is therefore not structurally exact.

Lean 4.24 supplies `BEq`, `Repr`, and `Hashable` for `BinderInfo`, and
structural `BEq`/`Hashable` for `Level`. `IO.FS.Mode.writeNew` exists and uses
exclusive creation; `IO.Ref.modifyGet` is available.

`cabolCekAction` is declared and consumed wholly inside generated
`PreProcess.lean`, so no verified off-ACL consumer forces a wider Lean edit.
The manifest runner does contain old-shape source-rewrite anchors for the
legacy list mode and old CEK log tracing. For the first R3 attempt, prefix mode
must reject combinations with either mode rather than silently composing
unreviewed rewrites.

## Mandatory corrections to B-prime

The Fable architecture is viable only with all of these corrections:

1. Allocate one `ObsCtx` at the root and share it through the root and every
   nested observed run. Do not allocate a fresh inaccessible context inside
   `cabolRunCekObserved`; doing so loses nested failure provenance on
   exceptions.
2. Use two clear APIs: the root invokes the observed dispatcher with the root
   context; nested sites call a wrapper which invokes the observed dispatcher
   and pushes exactly one completed child into that same context.
3. Preserve nested ordering with the single-threaded execution order and an
   atomic `modifyGet` drain. A child must drain its grandchildren before the
   completed child is pushed to its parent.
4. Use `fuelExhausted` without a nonexistent producer-local `requested`
   payload. The enclosing prefix records the invocation's requested fuel.
5. Replace ambiguous `value` with explicit `halt` and `terminalError` tags.
6. Retain `BinderInfo` in each binder entry. Build the complete live-local
   fvar map before serializing any binder type. Reject local let declarations
   unless a complete structural representation is explicitly reviewed.
7. Reject `.mdata` in R3 rather than encoding a lossy placeholder.
8. Record the two `cabolLookupVar` failure paths as typed operational failures
   before rethrow.
9. Classify the two `cabolDataCaseState` `.done` results as structural
   suspension/residual events.
10. Make prefix mode explicitly incompatible with the legacy-list and old
    CEK-log source rewrites for R3.

## Architecture verdict and claim boundary

**B-prime is source-viable after the ten corrections above.** No verified
source fact requires process-global state, full pair-returning helper APIs, a
custom monad, or a broader ACL. The response as pasted is not compile-ready;
the hidden nested-failure context, out-of-scope `requested`, lossy metadata
case, incomplete binder entries, and missed lookup failures are blocking
defects.

This verification changes no programme claim:

- B-T0 remains `FAIL` / not accepted;
- Wave-9 and H1 remain `DEFERRED`, not falsified;
- B-C1 remains incomplete;
- symbolic CEK remains not started;
- the `.prop`/`.exec` bridge remains absent;
- `productClosed` remains `24/24`;
- residual Universal Lift remains `6/7`;
- bank-09 Universal Lift remains `trusted-digest-only`; and
- free leaf remains `hard-deferred-by-proof`.

Trust correction: the preserved representation digest is provenance and an
independent integrity check, not a kernel-grade identity. A future A-prime
copy-then-`rfl` theorem against the imported declaration would be
kernel-checked; the digest alone is not.
