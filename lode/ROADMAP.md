# CABOL Implementation Roadmap

> Last updated: 2026-07-22; v0.1.0 accuracy pointer added 2026-11-29 (note below).

> **v0.1.0 release pointer (2026-11-29 audit, verified base `53da77f9c`).**
> The release surface is `RELEASE-NOTES.md` (locked forward surfaces,
> per-language purpose evidence, `[PENDING FINAL LANDING]` tallies/gates);
> per-lane verified-vs-awaiting scope is the 2026-11-29 status table in
> `lode/STATE.md`; open items live in `lode/GAPS.md` / `lode/DEBT.md`.
> Most of the narrative below is historical (May–October) and is kept
> verbatim for provenance: Blaster product receipts stand at 0/24
> (`formal proofs: none current`), and the interim corpus gate is the
> 775-row sweep HOLD (lane 88 r19), not the tallies quoted in older
> sections.

## Status

The major correctness, debt-cleanup, and feature-coverage work
is genuinely done. All six Plutus V3 script purposes
(SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING)
are wired end-to-end with at least one production-tested
contract per purpose. The full Tier-1 through Tier-4 + Tier-5
contract corpus is in CI at 669/669. See `STATE.md` for the
current snapshot.

This document is now primarily a forward-looking record of
**deferred items** and **future contract categories** —
real work that's still on the table but not blocking anything
shipped.

Current Blaster proof queue: no mapped CTF or bank item is missing
source-level Blasterization. CTF-01 through CTF-10 have strict
focused/Nix `Valid` proof evidence; CTF-06 has fresh 2026-07-16
current-HEAD `Valid` evidence, and CTF-07/09 have fresh 2026-07-19
rechecks under the named
`test-blaster-ctf-prep-cek-legacy-list-nix` profile. The profile keeps
symbolic DataList/PairDataList prep as explicit case states while leaving
default `test-blaster-ctf-nix` behavior unchanged. The A/B is precise:
prep-CEK-only replays for CTF-06/07/09 rebuild generated source,
`Prepared`, and `Obligations`, then time out in `CabolBlaster.Theorems`;
the legacy list-case profile closes CTF-06 in
`/tmp/cabol-ctf06-legacy-target`, CTF-07 in
`/tmp/cabol-ctf07-prep-cek`, and CTF-09 in
`/tmp/cabol-ctf09-prep-cek`. The 2026-07-18 CTF-07 prep-CEK-only
run in `/tmp/cabol-ctf07-bounded-indexed-only` rebuilt generated source,
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after 1200s. Restoring singleton output-tail
splitting, scratch disabling of `runSteps.match_1` conditional
distribution, and TxInfo residual-state normalization are ruled out as
standalone CTF closure paths.
The open bank work remains strict proof closure for bank-01, bank-04,
bank-05, and bank-07 through bank-10. Bank-00 closed on 2026-07-22 after
its theorem was tightened to require a genuinely negative account
balance, a positive withdrawal amount, and an aggregate attacker payout
witness; generated theorem tails now retain `cabolValidOutputs ctx`
through output simplification. Fresh proof evidence in
`/tmp/cabol-bank00-refined-validoutputs-20260722` rebuilt generated
source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
(`Valid`, 412s), and `Diagnostics`. A same-day
Bank-08 proof-frontier patch adds a guarded CEK return-state bridge for
the exact TxInInfo address-credential projection frame prefix and a
generated theorem-prelude simplifier for exact singleton output-count
facts. A fresh focused CTF-01 replay in
`/tmp/cabol-ctf01-bank08-current-20260722` rebuilt generated source,
prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
and diagnostics. The fresh Bank-08 replay in
`/tmp/cabol-bank08-count-collapse-20260722` rebuilt generated source,
patched dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`,
then timed out only in `CabolBlaster.Theorems` after the 1200s cap. The
generated theorem now contains the `hSource4`/`hSource7` exact-count
collapse and no visible `runSteps` / `State.Return` frontier. Treat this
as reusable proof-frontier support, not Bank-08 closure. A same-day
proof-profile patch rewrites selected CardanoLedgerApi V1/V2/V3
TxInfo/context `Recursor.map` list mappers into equivalent public
structural recursion under prep-CEK/proof-fastpath patching. Post-patch
Bank-04 and Bank-05 focused replays in
`/tmp/cabol-bank04-structural-full-20260717` and
`/tmp/cabol-bank05-structural-full-20260717` rebuilt patched
CardanoLedgerApi, generated source, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
1200s cap with no `Theorems.olean`. Bank-04 remains nonrecursive at
126,806 bytes / 1,547 lines / 220 builtins; Bank-05 remains
nonrecursive at 142,163 bytes / 1,726 lines / 246 builtins. Treat this
as reusable proof-shape support, not bank-04 or bank-05 closure. The
runner's guarded partial-list builtin reducer now covers known
`BuiltinFunctions.List.headList` / `tailList` / `nullList` wrapper
applications over concrete CEK list values; the `nullList` wrapper branch
was verified by a fresh focused CTF-01 Nix replay in
`/tmp/cabol-ctf01-null-wrapper-20260719`, which rebuilt all focused
targets and reported `Valid`. The runner now also carries a narrower
`cabolReduceOptionCasesOnApp?` normalizer for `Option.casesOn`
discriminators that are already known or reduce through the existing
list/eval builtin helpers. A fresh focused CTF-01 Nix replay in
`/tmp/cabol-ctf01-option-cases-20260719` rebuilt generated source,
prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
and diagnostics. A fresh Bank-08 replay in
`/tmp/cabol-bank08-option-cases-20260719` rebuilt generated source,
patched dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and
diagnostics, then timed out only in `CabolBlaster.Theorems` after the
1200s cap. Treat this as reusable proof-shape support, not Bank-08
closure. A same-day runner patch also adds a guarded CEK data-return
materializer only for literal `runSteps (State.Return stack
(VCon (Const.Data (toData x))))` states whose next frame consumes
constructor data (`UnConstrData`, `UnMapData`, or `UnListData`).
A fresh focused CTF-01 Nix replay in
`/tmp/cabol-ctf01-cek-data-normalizer-20260719c` rebuilt generated
source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
(`Valid`, 1.5s), and diagnostics. A fresh Bank-08 replay in
`/tmp/cabol-bank08-cek-data-normalizer-20260719` rebuilt generated
source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
1200s cap. Treat this as reusable CEK normalization support, not Bank-08
closure. A follow-up runner patch now also normalizes CEK
`ConstDataList` values produced by known `txInfoInputsToListData` /
`txInfoOutputsToListData` mappers when the next stack frame consumes list
data (`HeadList`, `TailList`, or `NullList`). A fresh focused CTF-01 Nix
replay in `/tmp/cabol-ctf01-txinfo-list-value-normalizer-20260719`
rebuilt generated source, prep-CEK `Prepared`, `Obligations`,
`CabolBlaster.Theorems` (`Valid`, 1.5s), and diagnostics. A fresh Bank-10
replay in `/tmp/cabol-bank10-txinfo-list-value-normalizer-proof-20260719`
rebuilt generated source, patched dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`;
the profile remains nonrecursive at 121,957 bytes / 1,487 lines / 203
builtins. The scratch trace
`/tmp/cabol-bank10-txinfo-list-value-trace-420-20260719b.log` reduces the
previous direct CEK frontier to six high-level `isSuccessful (prop ...)`
branches with no `runSteps default`, `State.Return`,
`ifBoundOtherwiseError`, `UnMapData`, `EqualsData`, `HeadList`,
`TailList`, or `NullList` markers. The theorem-tail prop-unfold
diagnostic `/tmp/cabol-bank10-prop-unfold-trace-300-20260719.log`
expands back into six `cabolRunDataListOpResidual 9790` goals with
`EqualsData` and list builtins, so the next Bank-10 hook remains Blaster
residual normalization rather than generated theorem-tail `simp`. Treat
this as reusable CEK TxInfo list-value normalization support, not Bank-10
closure. The earlier fresh Bank-08 replay in
`/tmp/cabol-bank08-structural-full-20260717`
under the same profile rebuilt `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
1200s cap with no `Theorems.olean`; it remains nonrecursive at 199,928
bytes / 2,413 lines / 341 builtins. The generated theorem source no
longer exposes the prior private V3 `txInfoInputsToListData.go` anchor.
A projection-specific scratch trace in
`/private/tmp/cabol-bank08-prop-proj-unfold-trace-20260717.log`
unfolds `applied_bank_08_self_collision_token_escape_defect.prop` and
exposes six `cabolRunDataListOpResidual 9785 ... op=2` goals over the
public V3 serialized input list, with twelve embedded `UnMapData` sites.
A follow-up theorem-local op-2 unfold trace in
`/tmp/cabol-bank08-op2-unfold-tail-20260717/bank-08-self-collision.blaster`
removes the direct op-2 residuals and leaves six
`cabolContinueValue 9785 ... Bool false` goals plus the same twelve
`UnMapData` sites; the matching proof copy still times out after
`Prepared` under a warmed 180s cap. A copied `only-optimize` diagnostic
in the same scratch workspace also timed out after reaching prep-CEK
`Prepared` under a 420s cap
(`/tmp/cabol-bank08-op2-unfold-tail-onlyopt-trace-20260717.log`,
`exit=124`) with no trace artifact or `.olean`. Keep the next Bank-08
pass below the Bool-false CEK/value-map tail, not on op-2 null-list or
mapper recovery. A follow-up theorem-local trace in the same workspace
unfolds `cabolContinueValue` and then four deterministic CEK
`runSteps`/`step` layers: the six goals become direct
`runSteps ... 9781` states headed by `VBuiltin IfThenElse` with delayed
branch arguments and the same twelve `UnMapData` sites. The matching
deterministic proof copy still times out under 240s after `Prepared`
(`/tmp/cabol-bank08-op2-runsteps-blaster-240-20260717.log`,
`exit=124`) with no `.olean`, so the next hook is below the Bool-false
`IfThenElse` branch-continuation/value-map scanner. A later 32-step
trace in the same workspace cycles to bare `ifBoundOtherwiseError`
states, and an explicit second lookup simplification reaches six
`runSteps default (State.Return ... HeadList) 9753` goals
(`/tmp/cabol-bank08-op2-runsteps32-ifbound2-trace-20260717.log`).
Scratch-only generated optimizer variants that tried the existing
state-head reducer from success-state simplification, and then raised
the bounded `runSteps` reducer from 24 to 96, both timed out after
prep-CEK `Prepared` with no `.olean`. A follow-up `only-optimize`
diagnostic at that post-lookup boundary also timed out after 420s with
no trace output. Keep Bank-08 on a branch-local `HeadList` / value-map
CEK scanner bridge; do not promote a generic state-head success rewrite,
budget increase, or full-expression optimizer trace as closure.
A 2026-07-18/19 worktree audit found no missed Blaster patch stack:
`cabol-blaster-master` is `master` and an ancestor of the active
`audit/2026-06-17-findings` checkout, while the detached `/private/tmp`
worktrees are prunable dead entries; the active checkout is
`/Users/angerman/Projects/zw3rk/cabol` on
`audit/2026-06-17-findings`. A 2026-07-19 follow-up checked the dirty
`/Users/angerman/Projects/zw3rk/cabol-midnight-zkir` sibling: its
Blaster-adjacent diff is Midnight target plumbing and mechanical
`COMPILER-TARGET. CARDANO-UPLC-V3.` annotations, and the only semantic
`src/blaster_gen.ml` usage-kind hunk is already present in the active
checkout. There is no missed Blaster proof or runner patch to port from
that sibling. The same pass rejected three more
Bank-08 shortcuts at the six `runSteps default (State.Return ... HeadList)
9753` goals: direct `runSteps Return HeadList` to
`cabolContinueValueSuccessWhnf?` still timed out after 420s, despite an
unsound `True` probe proving the hook fires
(`/tmp/cabol-bank08-return-success-20260718`); ByteString equality-map plus
`EqualsData` rewriting timed out after 420s
(`/tmp/cabol-bank08-eqmap-script-20260718`); and theorem-local input
indexed-script rewrites timed out after 300s
(`/tmp/cabol-bank08-script-rw-20260718`). A later 2026-07-22
address-credential return bridge and exact-count theorem prelude partially
exercised this branch-local route, moved the top-level theorem frontier,
and still timed out in final theorem/SMT proof search; do not retry the
generic continuation/equality/theorem-prelude variants as closure. A fresh
2026-07-19 current-HEAD focused replay in
`/tmp/cabol-bank08-current-head-20260719` rebuilt generated source,
`Spec`, prep-CEK `Prepared`, `Obligations`, and diagnostics, then timed
out only in `CabolBlaster.Theorems` after the 1200s cap; the copied
theorem-prelude trace
`/tmp/cabol-bank08-current-head-trace-240-20260719.log` stops at twelve
high-level `isSuccessful (applied_bank_08...prop ...)` goals with no
visible CEK/list markers. Keep this classified as final
theorem/optimizer proof work, not source/prep/obligation
Blasterization. A follow-up
generated-Blaster scratch in
`/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
compiled a monadic known-term `toData` materializer plus guarded
`runSteps (State.Return ... HeadList)` known-argument bridge
(`/tmp/cabol-bank08-headlist-arg-scan-optapp-20260718.log`, exit 0), but
the trace rebuild still exposed the six fuel-9753 HeadList goals and the
focused state-head theorem timed out after 420s with no `.olean`
(`/tmp/cabol-bank08-headlist-arg-scan-statehead-420-20260718.log`,
exit 124). A same-day second-field materializer follow-up in the same
scratch tree also compiled `OptimizeApp`
(`/tmp/cabol-bank08-second-field-optapp-20260718.log`, exit 0), but the
state-head theorem again timed out after 420s with no theorem artifact
(`/tmp/cabol-bank08-second-field-statehead-420-20260718.log`, exit 124),
and the only-optimize trace timed out after 300s with no `.olean` or
`.trace`
(`/tmp/cabol-bank08-second-field-onlyopt-trace-300-20260718.log`,
exit 124). Do not promote standalone HeadList argument or
second-constructor-field materializers as Bank-08 closure. A
2026-07-19 native-asset equality-map scanner experiment compiled in the
generated Blaster package and passed a CTF-01 optimize smoke, but a fresh
Bank-08 replay in `/tmp/cabol-bank08-native-scanner-20260719` still
rebuilt generated source, prep-CEK `Prepared`, and `Obligations` before
timing out only in `CabolBlaster.Theorems` after the 1200s cap. Scratch
instrumentation in the same workdir produced no
`[cabol-bounded-value]` or `[cabol-native-scanner]` markers during
`CabolBlaster.Optimize` or a warmed 180s theorem replay, so that
value-of-asset null-list scanner is not reached by the current Bank-08
proof path. A deterministic deep trace
(`/tmp/cabol-bank08-native-scanner-deep-trace-20260719.log`) built and
ends at twelve direct `State.Eval` goals with embedded `HeadList` /
`IfThenElse` frames. Do not retry that native value-of-asset scanner
without a new lower trace showing the bounded-value hook is actually on
the branch. A same-workspace indexed-asset theorem-prelude retest in
`/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
rebuilt
`CabolBlaster.TheoremsOp2RunSteps32IfBound2AssetRwTrace20260719`, but the
matching `CabolBlaster.TheoremsAssetRw` proof timed out after `Prepared`
under 300s with no `.olean`. The trace stayed identical to the previous
headlist boundary: six `runSteps default`, six `State.Return`, 84
`EqualsData`, 126 `dbi_12`, 186 `dbi_13`, 60 `HeadList`, 48 `TailList`,
48 `NullList`, zero `UnMapData`, zero `cabolContinueValue`, zero
`cabolRunDataListOpResidual`, and the same 3/3 `hSource4`/`hSource7`
case split. Do not spend another Bank-08 slot on theorem-prelude
indexed-asset rewrites. A same-workspace address-materializer scratch
then changed generated `OptimizeApp.lean` to materialize known `TxOut`
address/credential fields during TxOut-to-Data conversion. It compiled
(`/tmp/cabol-bank08-address-materializer-optapp-20260719.log`, exit 0),
but `CabolBlaster.Optimize` remained `Undetermined`
(`/tmp/cabol-bank08-address-materializer-optimize-20260719.log`) and the
focused state-head theorem timed out under 420s with no `.olean` or new
state-head trace
(`/tmp/cabol-bank08-address-materializer-statehead-420-20260719.log`,
`exit=124`). Do not spend another Bank-08 slot on standalone TxOut/address
Data materialization; the remaining hook must step the branch-local CEK
frame sequence through the address credential comparison. A follow-up
branch-local address-credential bridge in generated `OptimizeApp.lean`
recognized the exact `State.Return ... HeadList` frame prefix through
`UnConstrData`, `SndPair`, `HeadList`, `EqualsData`, and `dbi_8`, rewrote
the extracted credential through the optimizer equality map, and compiled
(`/tmp/cabol-bank08-address-credential-bridge-optapp-20260719.log`,
exit 0). It still left `CabolBlaster.Optimize` `Undetermined`
(`/tmp/cabol-bank08-address-credential-bridge-optimize-20260719.log`),
the focused state-head theorem timed out under 420s with no `.olean` or
new state-head trace
(`/tmp/cabol-bank08-address-credential-bridge-statehead-420-20260719.log`,
`exit=124`), and instrumented exact/only-optimize retries emitted no
`[bank08-addr-bridge]` markers before their caps
(`/tmp/cabol-bank08-address-credential-instrumented-statehead-150-20260719.log`,
`/tmp/cabol-bank08-address-credential-instrumented-onlyopt-240-20260719.log`).
Do not spend another Bank-08 slot on this equality-map CEK-prefix hook;
the next pass needs an earlier split or theorem-local route that reaches
the exposed six goals before optimizer/proof timeout.
A same-workspace theorem-local follow-up validated that earlier route as
boundary movement, not closure. A scratch marker at the exposed boundary
fired six times and rebuilt in 18s
(`/tmp/cabol-bank08-six-headlist-marker-trace-300-20260719.log`). Eight
extra deterministic `runSteps`/`step` unfold-dsimp pairs plus
`ifBoundOtherwiseError` simplification rebuilt in 17s and moved the six
fuel-9753 `State.Return ... HeadList` goals to six fuel-9745
`State.Eval ... (Term.Var "dbi_1")` goals
(`/tmp/cabol-bank08-extra-unfold-trace-300-20260719.log`). A deeper
scratch-only unfold burst rebuilt in 46s and moved the frontier again to
six fuel-9729 goals headed by `BuiltinFunctions.List.headList` over the
concrete serialized input `ConstDataList`, returning through the existing
builtin-frame stack on `some V` or `State.Error` on `none`
(`/tmp/cabol-bank08-extra-unfold24-trace-300-20260719.log`). A final
theorem-local `headList`/`PlutusCore.List.headList`/`tryCatchSome` plus
`Except.pure` simplification probe also rebuilt in 46s and fired six
`[bank08-after-except-pure-simp]` markers, but left the same six
fuel-9729 goals with `State.Return`/`State.Error` option branches and an
inner `pure (toData firstInput)` / `Except.ok` match
(`/tmp/cabol-bank08-except-pure-simp-trace-300-20260719.log`). The
optimizer-marker retry emitted zero `[bank08-runsteps-seen]` /
`[bank08-headlist-candidate]` hits before its 300s cap
(`/tmp/cabol-bank08-marker-onlyopt-300-20260719.log`), and the generated
theorem writer has no existing per-case proof-tail hook. Do not add a
global extra-unfold theorem tail or retry standalone theorem-local
`headList`/`Except` simplification. A stronger same-workspace
option/materializer trace,
`CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionTrace20260719`, rebuilt
in 47s and fired six `[bank08-after-option-materializer-step]` markers,
but it expanded the CEK `step` match into a much larger fuel-9728
expression instead of a small success state
(`/tmp/cabol-bank08-option-materializer-trace-300-20260719.log`, exit 0).
Do not spend the next Bank-08 code slot on theorem-local
option-materializer simplification either. A narrower
`CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionBranchTrace20260719`
copy rebuilt under the 300s cap after only
`simp [Except.pure, pure, Option.bind, Except.bind]` plus `dsimp`,
removing the option / `Except` wrappers and leaving six raw
`runSteps default (State.Return ...) 9729` goals
(`/tmp/cabol-bank08-option-branch-trace-300-20260719.log`). The matching
guarded runner hook now compiles and preserves fresh CTF-01
`CabolBlaster.Optimize` plus `CabolBlaster.Theorems` (`Valid`) replays
(`/tmp/cabol-ctf01-option-return-hook-20260719`,
`/tmp/cabol-ctf01-option-return-hook-theorem-20260719`), but the
preserved Bank-08 only-opt retry still timed out under 300s before
`[bank08-runsteps-seen]` or final trace markers
(`/tmp/cabol-bank08-option-return-reducer-onlyopt-rerun-300-20260719.log`).
The 2026-07-22 return-state bridge/count-collapse pass exercises that
handoff direction and removes visible raw `runSteps` / `State.Return`
markers from the generated theorem, but the strict replay still times out
in high-level theorem/SMT proof search. Do not rerun the old raw
return-state hook without a fresh trace showing a lower remaining
boundary.
A same-day Bank-10 Step78 scratch in
`/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` moved the
Step66 boundary to a concrete
`PlutusCore.UPLC.BuiltinFunctions.List.headList` match over the serialized
three-input `ConstDataList` at fuel 9734. A generated-Blaster reducer for
concrete `BuiltinFunctions.List.headList` / `tailList` helper
applications compiled, but
`CabolBlaster.TheoremsContinueStep78IfBoundSimpBlaster` still timed out
under 300s after prep-CEK `Prepared` with no `.olean`. Keep Bank-10 on
branch-local `State.Return` builtin-frame/value-map traversal after the
concrete input-list head; the helper-list reducer is now productized as
reusable runner support for `Option CekValue` head/tail/nullness results
and proof-smoked with a fresh focused CTF-01 Nix `Valid` replay. A fresh
current-stack Bank-10
optimize replay also builds, but warmed `CabolBlaster.Theorems` still
times out after 1200s with no `Theorems.olean`, so it is not closure. A
same-day pp-all trace confirmed the raw head is
`runSteps.match_1` over an `evalBuiltin.match_1` state produced by that
`headList`; both a matcher-level reducer and a narrower direct
`State.Return` success hook compiled in scratch, but the focused Step78
Blaster copy still timed out under 420s with no theorem `.olean`. Do not
productize either hook without new trace evidence that the value-map
continuation itself moves.
After adding transparent bounded spending own-input/datum facts for
indexed/current multi-input theorem shapes, Bank-10 reached a sharper
source-theorem boundary than the Step78 timeout: the preserved
`/tmp/cabol-bank10-gen-bounded-validity` replay got to
`CabolBlaster.Theorems`/SMT and reported `Falsified` because the theorem
did not connect the current `ownTxOutRef` to `INPUT 0 AT SCRIPT-HASH
BANK-SCRIPT`. The additive theorem predicate
`CURRENT-SPENDING-UTXO IS INPUT n` is now implemented, Bank-10 asserts
`CURRENT-SPENDING-UTXO IS INPUT 0`, and generated proofs preserve the fact
as `hSource6IndexedOwnInput : inputOutRef = ownTxOutRef` plus targeted
own-input rewrites. Fresh non-reused Bank-10 replays in
`/tmp/cabol-bank10-current-input-predicate`,
`/tmp/cabol-bank10-current-input-projection2`, and
`/tmp/cabol-bank10-current-input-rewrite` rebuild generated source,
prep-CEK `Prepared`, and `Obligations`; the final rewrite replay still
times out only in `CabolBlaster.Theorems` after the 1200s cap with no
`Theorems.olean`. Do not spend the next Bank-10 slot on source
Blasterization, opaque own-input plumbing, or current-input predicate
design. Continue below the theorem/SMT timeout boundary, likely on the
branch-local CEK/value-map simplification path already classified by the
Step78 traces.
A 2026-07-19 runner experiment, not landed, tried a guarded TxInInfo
script-credential CEK prefix scanner for the Bank-10
`UnConstrData`/`HeadList`/`EqualsData` branch. Fresh optimize validation in
`/tmp/cabol-bank10-txin-credential-prefix-20260719b` built the patched
optimizer, but the strict replay in
`/tmp/cabol-bank10-txin-credential-prefix-proof-20260719` still timed out
only in `CabolBlaster.Theorems` after 1200s with no `Theorems.olean`;
`Prepared`, `Obligations`, and diagnostics built. A scratch trace logged to
`/tmp/cabol-bank10-current-trace-20260719.log` reached six post-split
`isSuccessful ...prop...` goals, and scratch theorem-tail `simp` / `dsimp`
variants each timed out under 180s. The experiment then regressed fresh
CTF-01 replays in `/tmp/cabol-ctf01-txin-prefix-regression-20260719` and
`/tmp/cabol-ctf01-txin-prefix-regression2-20260719`, both failing quickly in
`CabolBlaster.Theorems` with unsolved `ContinueValue` goals. The follow-up
theorem-generator fix now splits `ownDatum` whenever preserved spending
datum/path facts are present; fresh focused CTF-01 replay
`/tmp/cabol-ctf01-own-datum-split-20260719b` rebuilds generated source,
prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`), and
diagnostics. Do not land this scanner without preserving that focused CTF-01
gate; the next Bank-10 slot should target the final branch-local `.prop`
goals or a lower CEK/value-map simplification with trace evidence that it is
reached.
The follow-up current-strict trace comparison in the same preserved Bank-10
workspace confirms the historical one-branch Step78 boundary should not drive
the next patch by itself. `CabolBlaster.TheoremsCurrentCekTrace` builds and
exposes six `runSteps default` branches with 120 `EqualsData`, 102 `dbi_8`,
and 24 `UnMapData`; the capped
`CabolBlaster.TheoremsCurrentDeepCekTrace` build removes `runSteps` and
`UnMapData`, but still leaves six `ifBoundOtherwiseError` branches with 66
`EqualsData`, 108 `dbi_8`, 102 `HeadList`, and 66 each of `TailList` /
`NullList`
(`/tmp/cabol-bank10-current-deep-cek-trace-20260719b.log`). The old
`CabolBlaster.TheoremsContinueStep78IfBoundSimpTrace` rebuild reaches one
branch and 40 `State.Return` occurrences, but it predates
`CURRENT-SPENDING-UTXO IS INPUT 0`; applying its final broad `simp` to the
current strict trace times out at Lean `whnf`. Keep the next Bank-10 slot on
a guarded current-strict continuation bridge, with CTF-01 preserved before
landing. A later theorem-local lookup-only trace in the same workspace
rebuilt in 93s and removes `ifBoundOtherwiseError`, `runSteps`, and
`UnMapData`, leaving direct `State.Return` branches with 78 `EqualsData`,
114 `dbi_8`, 102 `HeadList`, 78 `TailList`, and 66 `NullList`
(`/tmp/cabol-bank10-current-ifbound-lookup-trace-240-20260719.log`).
The matching proof copy still times out under 300s, and a post-lookup
list-wrapper simplifier emits a larger partial trace before timing out at
Lean `whnf`. The next Bank-10 implementation slot should therefore target
the post-lookup `State.Return` list/value-map continuation, not the lookup
normalization alone. A same-workspace scratch generated-optimizer hook for
guarded `Option CekValue` matches over the existing list-builtin wrapper
reducer compiled, but `CabolBlaster.Optimize` still returned `Undetermined`
and the copied lookup proof still timed out under 420s with no `.olean`
(`/tmp/cabol-bank10-current-option-cases-optimize-300-20260719.log`,
`/tmp/cabol-bank10-current-option-cases-blaster-420-20260719.log`). That
scratch does not close Bank-10. The later landed option-case reducer is
reusable normalization only; the next useful hook remains below the exposed
`State.Return` frame/value-map traversal. A later forced lookup
trace rebuild against the same scratch dependency state, including the
option/list reducer and scratch TxIn credential-prefix reducer, completed but
left the exact same boundary counts (`/tmp/cabol-bank10-current-combined-reducers-trace-300-20260719.log`):
12 `State.Return`, zero `runSteps default`, zero `ifBoundOtherwiseError`,
zero `UnMapData`, 228 `UnConstrData`, 102 `SndPair`, 78 `TailList`, 102
`HeadList`, 66 `NullList`, 78 `EqualsData`, six `some V`, and six
`isSuccessful`. A theorem-local direct `headList` unfold variant also
completed without moving the visible frontier
(`/tmp/cabol-bank10-current-headlist-unfold-trace-240-20260719.log`):
12 `State.Return`, 12 `headList`, six `some V`, and six `isSuccessful`.
The next Bank-10 implementation slot should avoid theorem-tail list/option
unfolding and instead consume the option-match branch or exact
`State.Return` frame prefix in a guarded Blaster/state reducer. A later
scratch success-state variant added direct `Option.casesOn CekValue`
handling and chained selected `some` branches into the TxIn credential
`EqualsData` prefix reducer, but the copied lookup proof still timed out
under 420s with no `.olean`
(`/tmp/cabol-bank10-option-success-reducer-blaster-420-20260719.log`).
Do not implement a raw-`State.Return` success shortcut; `isSuccessful` is
`isHaltState`, so the next viable reducer has to remain under
fuel-aware `runSteps`/`step` semantics.
A later scratch copy in
`/tmp/cabol-bank10-runsteps-match-normalize-20260719` normalized the
selected `runSteps.match_1` branch through the existing
`cabolReduceRunStepsApp?` before returning `isSuccessful`. It compiled and
rebuilt the lookup trace
(`/tmp/cabol-bank10-runsteps-match-normalize-trace-300-20260719.log`) but
left the same counts as the combined-reducer baseline: 12 `State.Return`,
zero `runSteps default`, zero `ifBoundOtherwiseError`, zero `UnMapData`,
228 `UnConstrData`, 102 `SndPair`, 78 `TailList`, 102 `HeadList`, 66
`NullList`, 78 `EqualsData`, six `some V`, and six `isSuccessful`. Do not
spend the next Bank-10 slot on runSteps-match result normalization alone.
A fresh Bank-09 replay in
`/tmp/cabol-bank09-structural-full-20260717` likewise rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`;
it remains nonrecursive at 187,522 bytes / 2,263 lines / 317 builtins,
and the generated theorem source no longer exposes the prior private V3
input-list mapper anchor. A same-workspace 2026-07-18 continuation trace,
`CabolBlaster.TheoremsBank09ContinueTrace20260718`, reaches six raw
`runSteps default (State.Return ...) 9776` success matches with zero
direct residual-helper/private-mapper anchors, twelve `UnMapData` sites,
and 306 `UnConstrData` occurrences
(`/tmp/cabol-bank09-continue-trace-20260718.log`). The matching real
proof copy, `CabolBlaster.TheoremsBank09ContinueBlaster20260718`,
timed out under a 420s cap after `Prepared`, with no `.olean`
(`/tmp/cabol-bank09-continue-blaster-420-20260718.log`). Keep Bank-09 on
the same branch-local CEK `State.Return` builtin-frame/value-map boundary
as Bank-05/08/10, not post-mapper setup, source Blasterization, raw
`fromHaltState`/`State.casesOn` matching, or shallow residual
normalization. A 2026-07-19 fresh current replay in
`/tmp/cabol-bank09-current-replay-20260719/bank-09-twin-bank.blaster`
rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
manifest remains nonrecursive at 187,522 bytes / 2,263 lines / 317
builtins, and the generated theorem source is 319 lines. A copied
`CabolBlaster.TheoremsBank09CurrentTrace20260719` module that replaced
only the final `blaster` tail with `trace_state; admit` also timed out
under 300s before emitting a trace
(`/tmp/cabol-bank09-current-trace-20260719.log`). A same-day
pre-redeemer stdin trace skips that generated `cases redeemer` block and
completes in 5.8s, reaching six `runSteps default (State.Return ...)`
branches with 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, 30
each of `EqualsInteger` / `HeadList` / `TailList` / `NullList`, and no
`admit` marker in the log
(`/tmp/cabol-bank09-current-preredeemer-trace-300-20260719.log`). The
matching pre-redeemer proof-only `try blaster (timeout: 10)` stdin tail
timed out under 420s with no Lean result
(`/tmp/cabol-bank09-current-preredeemer-blaster-420-20260719.log`), and
the final-tail `try blaster` copy after redeemer splitting also timed
out under 420s
(`/tmp/cabol-bank09-current-continue-blaster-420-20260719.log`). Treat
the pre-redeemer split as a diagnostic shortcut only. A scratch marker at
the narrow `cabolApplyBuiltinSuccess?` hook then showed
`CabolBlaster.Optimize` reaches six `IfThenElse` builtin frames and one
`HeadList` frame, but remains `Undetermined`; the `HeadList` argument is
`ConstDataList` over symbolic
`CardanoLedgerApi.V3.Contexts.txInfoInputsToListData`
(`/tmp/cabol-bank09-headlist-inner-head-optimize-240-20260719.log`).
Adding public `txInfoInputsToListData` unfolding to the pre-redeemer
trace removes all visible `runSteps default`, `State.Return`, and public
mapper heads, and leaves six `cabolRunDataListOpResidual 9776 ... 2
[...]` goals with 12 `UnMapData`, 360 `UnConstrData`, 126 `EqualsData`,
and 36 `EqualsInteger` occurrences
(`/tmp/cabol-bank09-preredeemer-public-mapper-trace-300-20260719.log`).
The matching public-mapper proof tail timed out under 420s
(`/tmp/cabol-bank09-preredeemer-public-mapper-blaster-420-20260719.log`).
A clean pre-redeemer rerun with V3 input-mapper plus
`cabolRunDataListOpResidual` / `cabolContinueValue` unfolding completed
quickly and removed visible residual helpers entirely, but it only moved
the frontier back to six `runSteps default` / `State.Return ... Bool
false` continuation goals with 30 each `HeadList` / `TailList` /
`NullList`, 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, and 30
`EqualsInteger`
(`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-trace-300-20260719.log`).
Bank-09 therefore needs a value-map/continuation reducer below the public
mapper and residual unfolds, not a final-tail proof hook, a pure
`HeadList` continuation shortcut, or a residual-op-only reducer. The
matching input-mapper plus residual-unfold proof tail timed out under
420s with no Lean result
(`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-blaster-420-20260719.log`).
A scratch residual-state reducer in the preserved Bank-09 workspace
taught the bounded `runSteps` state-head path to turn known
`cabolRun{Data,PairData,Const}ListOpResidual` op/list shapes into the
exact next `cabolContinueValue` or `State.Error`; it compiled, but
`CabolBlaster.Optimize` still reported `Undetermined` with the same six
`IfThenElse` builtin-frame markers and one symbolic
`HeadList`/`txInfoInputsToListData` marker
(`/tmp/cabol-bank09-list-residual-state-optimize-recheck-240-20260719.log`).
A broader scratch monadic continuation normalizer failed to compile due
to mutual-block/forward-reference shape
(`/tmp/cabol-bank09-monadic-continuation-optimize-240-20260719.log`).
A follow-up production-shaped monadic `runSteps` retry hook compiled
through a fresh Bank-09 generated stack
(`/tmp/cabol-bank09-runsteps-whnf-20260719`): patched Blaster
dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, `Diagnostics`,
`OptimizeApp`, and `Basic` built, but `CabolBlaster.Theorems` timed out
after 1200s with no `Theorems.olean`; `CabolBlaster.Optimize` remained
`Undetermined`
(`/tmp/cabol-bank09-runsteps-whnf-optimize-300-20260719.log`), and a
scratch marker rebuild recorded zero `[cabol-runsteps-whnf]` hits
(`/tmp/cabol-bank09-runsteps-whnf-marker-optimize-300-20260719.log`).
Two smaller follow-up scratch hooks in the same preserved workspace also
failed to match the live residual: an 8-step false-`IfThenElse` return
jump compiled but kept `CabolBlaster.Optimize` `Undetermined` with zero
`[cabol-false-ite-return]` hits
(`/tmp/cabol-bank09-false-ite-return-optimize3-300-20260719.log`), and a
fuel-accounted one-step `State.Return` / `VBuiltin IfThenElse` condition
reducer compiled but kept `Optimize` `Undetermined` with zero
`[cabol-bank09-return-ite]` hits
(`/tmp/cabol-bank09-return-ite-scratch-optimize-300-20260719.log`).
Do not promote these attempts as Bank-09 closure; the next code slot
should deliberately extend the existing CEK success/step mutual block or
add an in-place list/value-map normalization that matches below the
current builtin-frame redex. A fresh Bank-00 replay in
`/tmp/cabol-bank00-structural-full-20260717` under the same structural
mapper profile rebuilt generated source, patched Blaster dependencies,
`Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`.
Bank-00 remains nonrecursive at 72,282 bytes / 891 lines / 111 builtins,
with a 278-line generated theorem. An initial rerun exposed a raw
`PlutusCore.Data.equalsData` optimizer residual; the runner now emits
canonical `PlutusCore.Data.PlutusCore.DataInternal.equalsData`, and the
rerun reaches theorem proof-search. Keep Bank-00 on the post-alias
output/data/value continuation bridge, not generated setup, obligations,
source Blasterization, or raw `equalsData` name resolution. A fresh
optimize-only Bank-00 trace in
`/tmp/cabol-bank00-fresh-opttrace-20260717` now shows optimizer tracing
layers cleanly on top of the proof-fastpath stack; `CabolBlaster.Optimize`
built in 116,595 ms with `Undetermined` and final profile `total=55708`.
This is profiling evidence only, so keep Bank-00 on final theorem/proof
search rather than generated `Optimize` or trace-setup work. A later
same-workdir scratch turned the field/redeemer/signatory trace into a
real `TheoremsBank00FieldBlaster` proof and tested an instantiated-cons
op-2 runner shortcut; both still timed out before any `.olean`, with the
`only-optimize` variant exiting 124 after 240s. Do not spend the next
Bank-00 pass productizing either shape. A follow-up runner proof-fastpath
patch now adds term-level `LessThanEqualsInteger` coverage and
equality-map-aware integer operands for proof-mode `cabolEvalTermSuccess`;
`make test-blaster-manifest-runner` passes, and a fresh Bank-00 replay in
`/tmp/cabol-bank00-eqterm-20260718` compiled patched `OptimizeApp` and
rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
only in `CabolBlaster.Theorems` under a 120s cap. The reduced
`TheoremsBank00ContinueUnfoldBlaster20260718` harness still timed out
under 180s after `Prepared`. A 2026-07-19 runner patch then productized
a guarded symbolic ADA value-of-asset skeleton scanner for the generated
`HeadList`/`UnMapData`/`UnIData` branch and rewrites recognized amounts
to `lovelaceOf xs`, but the fresh
`/tmp/cabol-bank00-symbolic-ada-20260719` replay still timed out only in
`CabolBlaster.Theorems` under a 120s cap, and the copied reduced
`TheoremsBank00ContinueUnfoldBlaster20260718` harness still timed out
under 180s after `Prepared`. Keep the next Bank-00 implementation slot
on deeper branch-local `State.Return` value-map/valid-output proof search
rather than plain integer/equality-map coverage or the outer ADA lookup
skeleton alone. A fresh 2026-07-19 current-HEAD replay after the CTF-01
`ownDatum` theorem split fix preserved `/tmp/cabol-bank00-fresh-20260719`
and again timed out only in `CabolBlaster.Theorems` after rebuilding
generated source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
`Obligations` under the full 1200s cap. Current scratch traces
`/tmp/cabol-bank00-current-prop-unfold-trace-20260719.log`,
`/tmp/cabol-bank00-current-residual-unfold-trace-20260719.log`, and
`/tmp/cabol-bank00-current-continue-unfold-trace-20260719.log` lower the
boundary to two direct
`runSteps default (State.Return ... Bool false) 9762` goals with the
concrete output/value-map continuation still present. A signer split
exposes the expected first-signatory equality, but the matching proof
still timed out under 240s
(`/tmp/cabol-bank00-signatory-case-blaster-20260719.log`), and
signer-list simplification did not move the printed boundary
(`/tmp/cabol-bank00-signatory-simp-trace3-20260719.log`). Keep the next
Bank-00 slot on a deeper branch-local `State.Return` output/value-map
scanner, not signer splitting, signer-head rewriting, signer-list simp,
guarded/generic runSteps-return delegation, or broad equality-map
normalization. A later WHNF direct-`runSteps` fallback experiment
compiled and passed the manifest-runner fixture, but the fresh replay in
`/tmp/cabol-bank00-whnf-runsteps` still timed out only in
`CabolBlaster.Theorems` under 300s, and
`/tmp/cabol-bank00-whnf-runsteps-trace-20260719.log` matched the current
7,861-line boundary exactly: four `runSteps default` / `State.Return`,
sixteen `UnMapData`, sixty-eight `EqualsData`, twelve `EqualsInteger`,
four `LessThanEqualsInteger`, and sixteen each of `HeadList` /
`TailList` / `NullList`. Do not productize or retry that generic WHNF
direct-`runSteps` fallback without lower trace movement.
A 2026-07-19 scratch in
`/tmp/cabol-bank00-symbolic-ada-20260719/bank-00-core-invariant.blaster`
guarded direct runSteps-return continuation success on default semantics,
fuel `9762`, exact `State.Return`, and the delayed `IfThenElse` stack;
`OptimizeApp` compiled, but the theorem still timed out under 300s after
`Spec`, prep-CEK `Prepared`, and `Obligations`. A later same-workspace
scratch raised `cabolRunStepsReducerLimit` from 24 to 96; the trace
rebuilt and moved the boundary from four to two raw `runSteps` /
`State.Return` goals, but expanded goal markers from 8 to 58, and the
proof replay timed out under 300s while replaying prep-CEK `Prepared`
(`/tmp/cabol-bank00-continue-unfold-limit96-blaster-300-20260719.log`).
Do not productize a broad runSteps reducer-limit increase. A same-day
exact `State.Return` success shortcut guarded on fuel `9762`, the delayed
`IfThenElse` stack, and a concrete `Data` value compiled `OptimizeApp`,
but its trace-only theorem copy timed out under 240s after `Prepared` and
`Obligations`, before residual trace emission
(`/tmp/cabol-bank00-return-success-trace-20260719.log`). Do not promote a
generic runSteps-return success shortcut without cheaper trace movement.
A clean current scratch then ruled out three more shallow Bank-00 paths:
manual CEK-step unfolding timed out before trace emission
(`/tmp/cabol-bank00-local-cek-step-trace-20260719.log`), proof-side
`hSource6IndexedOutput` splitting timed out before trace emission
(`/tmp/cabol-bank00-hsource6-split-local-20260719.log`), and broad
`cabolOutputAddressMatches` unfolding rebuilt but kept the same raw
`State.Return` / `UnMapData` / list-builtin pressure
(`/tmp/cabol-bank00-data-output-bridge-trace-20260719.log`). Keep the
next Bank-00 slot on a guarded branch-local `State.Return`
output/value-map scanner with cheap trace-movement evidence first.
Another fresh current replay in
`/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster` rebuilt
generated source, patched Blaster dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` under a 300s cap. The follow-up continue-unfold
trace at `/tmp/cabol-bank00-next-proof-continue-unfold-trace-20260719.log`
keeps the same direct `runSteps default (State.Return ...)` boundary, so
the actionable implementation shape is a state-valued, fuel-accounting
`State.Return`/value-map scanner that returns smaller `runSteps` states.
Do not land direct success shortcuts or broad reducer-limit changes
without cheaper trace movement first.
A follow-up return-like bounded reducer scratch in
`/tmp/cabol-bank00-return-scan-20260719/bank-00-core-invariant.blaster`
compiled, but the exercising `blaster (only-optimize: 1); trace_state;
admit` copy timed out under 420s after prep-CEK `Prepared`, before trace
emission. A non-optimizer trace still matched the current four
`runSteps default` / `State.Return` goals and value-map/list pressure. Do
not spend another slot on generic limit selection; the next useful
Bank-00 hook must consume a selected branch-local continuation into a
smaller `runSteps` state.
A narrower state-valued Bool-`IfThenElse` shortcut in
`/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
compiled, but the reduced Bank-00 `only-optimize` trace timed out after
prep-CEK `Prepared` before trace emission (`exit=124` on the 60s pipefail
rerun). Do not spend another slot on branch selection alone; the next
useful Bank-00 hook must consume the value-map continuation underneath
that selected branch. A follow-up same-workspace probe shows that the
selected branch starts with `EqualsData` over two `HeadList` operands, and
the theorem-side `hSource1 : accountOwnerPkh = head` rewrite does not
change that lower CEK shape. Corrected ByteString/Data equality-map
rewriting compiles, but `CabolBlaster.Optimize` remains `Undetermined`
and the reduced theorem run still times out after 420s
(`/tmp/cabol-bank00-bytes-eq-fixedname-onlyopt-20260719.log`, exit 124).
Keep Bank-00 off standalone equality-map work; target the selected
value-map/list continuation itself. A later equality-aware direct
`runSteps` prototype, which threaded the same map into `State.Eval`
known-term folding, also compiled but left `CabolBlaster.Optimize`
`Undetermined` and the exact reduced harness timed out after 420s
(`/tmp/cabol-bank00-eq-runsteps-onlyopt-20260719.log`, exit 124). The
next Bank-00 pass should consume the selected value-map/list continuation
instead of adding another shallow direct-CEK step. A later same-workspace
direct success-expression handoff also failed to move the boundary: the
broad delayed-`IfThenElse` `State.Return` shortcut timed out under 180s
(`/tmp/cabol-bank00-return-ite-success-trace-180b-20260719.log`, exit
124), and the narrower `EqualsData (HeadList _) (HeadList _)`
equality-map guarded version timed out under 240s after `Prepared` and
`Obligations`
(`/tmp/cabol-bank00-head-eq-success-trace-240-20260719.log`, exit 124).
Do not spend the next Bank-00 slot on direct success-expression branch
handoff; use an earlier split or a state/materializer helper that reaches
the value-map continuation before the optimizer timeout. A follow-up scratch
in `/tmp/cabol-bank00-state-headeq2-20260719/bank-00-core-invariant.blaster`
confirmed that `8` is the only locally justified fixed decrement for the
outer delayed-`IfThenElse` selection; the attempted `64`-fuel state jump is
unsupported. With guessed-fuel and direct-success shortcuts removed, a narrow
head-list `EqualsData` equality-map evaluator extension and an
equality-aware `IfThenElse` condition-recursion variant compiled, but direct
`CabolBlaster.Optimize` still reported `Undetermined` with no marker, the
exact reduced trace still timed out under 300s after `Prepared`/`Obligations`,
and a debug-marker rerun timed out under 180s with no hit. Keep the next
Bank-00 slot on a state-valued continuation/materializer with proven fuel or
a narrower trace that reaches the selected value-map/list continuation.
A later current-workdir inspection showed the visible final `IfThenElse`
frame has `VCon (Const.Data x)` in its condition slot, so the sound CEK
rewrite is `State.Error`, not delayed-branch selection. A scratch
non-Bool final-builtin error hook compiled and kept
`CabolBlaster.Optimize` at `Undetermined`; the exact reduced trace
harness timed out under 300s before trace output. Do not productize that
hook alone; combine this evidence with an earlier contradiction split or
a lower state-materializer trace first.
A same-workdir redeemer constructor/tag split follow-up also built
quickly but left the reduced trace at the same useful frontier: two
`isSuccessful` goals, four `runSteps default` states, four
`State.Return` states, sixteen `UnMapData` sites, 124 `UnConstrData`
sites, and fourteen each of `HeadList`, `TailList`, and `NullList`.
Treat redeemer/tag contradiction splitting as ruled out for Bank-00
closure; the next productive slot should target the selected
value-map/list continuation or a deeper field/materializer bridge.
A follow-up hSource1 rewrite scratch in
`/private/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
proved only that the theorem prelude can expose a lower signatory-head
equality frontier. The trace reduced Bank-00 to four `runSteps default`
states, three `State.Return` states, twelve `UnMapData`, 31
`EqualsData`, and four each of `HeadList`/`TailList`/`NullList`, with the
first stuck condition
`EqualsData (HeadList dbi_13) (HeadList dbi_14)` over lists sharing the
same `Data.B head`. The real `blaster` copy timed out after 600s after
`Prepared`
(`/tmp/cabol-bank00-hsource1-rw-blaster-600-20260719.log`, exit 124).
Do not spend the next Bank-00 slot on hSource1 prelude splitting,
head-equality map normalization, or the earlier state-valuemap hooks
alone; target the continuation below that selected list/value-map branch
or a cheaper reducer with an observed pre-SMT boundary move.
A deeper continuation probe in the same workspace rebuilt
`CabolBlaster.TheoremsBank00HSource1RewriteTrace20260719` and logged
`/tmp/cabol-bank00-hsource1-rw-trace-restshape-20260719.log` (`lake_status=0`).
It shows the selected equality branch is already just
`Bool true`/`Bool false`; the twelve `UnMapData` sites and three
`LessThanEqualsInteger` sites are all in the continuation `rest`. The rest
starts with a fresh `IfThenElse` builtin, then the delayed forced
value-of-asset branch. Its first anchors are
`UnMapData (SndPair (Var dbi_18))` and a
`LessThanEqualsInteger` whose RHS is the forced
`NullList`/`HeadList (Var dbi_18)` fold; `dbi_16` and `dbi_18` are local
continuation binders, not bindings in the false-branch CEK environment.
The next Bank-00 attempt should therefore be a binder-aware
continuation/value-of-asset reducer or an earlier split that exposes that
fold cheaply, not another selected-branch, hSource1, equality-map, or
`SndPair (UnConstrData source)` materializer patch.
A same-workspace shallow Bool-continuation prototype then compressed a
concrete Bool value flowing into an `IfThenElse` continuation stack by
calling the selected delayed branch directly from `cabolContinueValueSuccess?`.
It compiled
(`/tmp/cabol-bank00-bool-ite-cont-optapp-20260719.log`, exit 0), but
`CabolBlaster.Optimize` remained `Undetermined`, and
`CabolBlaster.TheoremsBank00HSource1RewriteBlaster20260719` still timed out
under 420s with no `.olean`
(`/tmp/cabol-bank00-bool-ite-cont-hsource1-blaster-420-20260719.log`,
`blaster_status=124`). The scratch edit was backed out. Do not retry direct
Bool-`IfThenElse` continuation compression as Bank-00 closure; the next
hook must consume the inner list/value-map fold or expose it before this
proof-search boundary.
A current-scratch false-branch-only retry in
`/private/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster`
compiled patched `OptimizeApp`
(`/tmp/cabol-bank00-nextproof-false-ite-cont-optapp-20260719.log`, exit 0),
but the exercising `CabolBlaster.TheoremsBank00NonBoolIteTrace20260719`
`only-optimize` target timed out under 360s before trace emission
(`/tmp/cabol-bank00-nextproof-false-ite-cont-onlyopt-trace-20260719.log`,
exit 124). The scratch edit was backed out. Do not spend the next Bank-00
slot on `cabolContinueValueSuccess?` branch selection; target the
state/value-map fold.
A lower state-level retry moved the false-branch shortcut into
`cabolKnownCekStep?` for `State.Return`. It compiled
(`/tmp/cabol-bank00-nextproof-state-false-ite-optapp-20260719.log`, exit 0)
and kept `CabolBlaster.Optimize` fast but `Undetermined`
(`/tmp/cabol-bank00-nextproof-state-false-ite-optimize-20260719.log`,
exit 0), but the same `only-optimize` trace target still timed out under 420s
before trace emission
(`/tmp/cabol-bank00-nextproof-state-false-ite-onlyopt-trace-20260719.log`,
exit 124). The scratch edit was backed out. The next useful hook is still the
state/value-map fold itself, not a false-branch CEK shortcut.
A scratch hSource1-only `only-optimize` trace copy,
`TheoremsBank00HSource1RewriteOnlyOptTrace20260719`, inserted
`blaster (only-optimize: 1)` immediately before the existing
`cabol_bank00_probe_target`; the unmodified current optimizer timed out under
420s before trace emission
(`/tmp/cabol-bank00-nextproof-hsource1-onlyopt-baseline-20260719.log`,
exit 124). Do not rely on full hSource1 `only-optimize` traces for the next
Bank-00 reducer classification; use raw shape traces plus narrow generated
helper builds.
Fresh
Bank-01, Bank-07, and Bank-10 replays under the same structural mapper
profile in `/tmp/cabol-bank01-structural-full-20260717`,
`/tmp/cabol-bank07-structural-full-20260717`, and
`/tmp/cabol-bank10-structural-full-20260717` rebuilt generated source,
patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
1200s cap with no `Theorems.olean`. Bank-01 remains nonrecursive at
86,899 bytes / 1,069 lines / 157 builtins with a 389-line theorem,
Bank-07 at 142,939 bytes / 1,736 lines / 247 builtins with a 390-line
theorem, and Bank-10 at 121,957 bytes / 1,487 lines / 203 builtins with
a 402-line theorem. Their theorem sources no longer expose the prior
private mapper `.go` anchors; keep all three on final theorem/proof
search below the mapper boundary, not source Blasterization or mapper
residual recovery. A same-workdir Bank-01 structural trace copy,
`CabolBlaster.TheoremsStructuralTrace20260717`, built and confirmed the
current residual has moved from the hidden `txInfoInputsToListData.go`
worker to concrete `ConstDataList [IsData.toData ...]` CEK values plus
`UnMapData` continuations. A scratch-only generated-Blaster patch that
normalized CEK `VCon (Data (IsData.toData ...))` and
`VCon (ConstDataList [...])` values through `cabolKnownToData?` compiled
`Blaster.Optimize.Rewriting.OptimizeApp`, but
`CabolBlaster.TheoremsStructuralConstNormBlaster20260717` still timed out
under 240s with no `.olean`. Do not productize that constant-value
normalizer alone as Bank-01 closure. A follow-up scratch in
`/private/tmp/cabol-bank01-structural-eval-probe-20260717/bank-01-deposit.blaster`
built `CabolBlaster.TheoremsStructuralEvalLayerTrace20260717`,
`CabolBlaster.TheoremsStructuralIfBoundTrace20260717`,
`CabolBlaster.TheoremsStructuralTryCatchTrace20260717`, and
`CabolBlaster.TheoremsStructuralExceptPureTrace20260717`. Eval-layer
simplification selects `IfThenElse false`; `ifBoundOtherwiseError`
unfolding reaches a concrete list-head boundary; and narrow
`tryCatchSome` / `PlutusCore.List.headList` plus sequential
`pure` / `Except.instMonad` / `Except.pure` unfolding reduces the top
goals further to `runSteps default (State.Return [...])` over the
serialized first-input `TxInInfo` value. Keep the next Bank-01 pass on
CEK `State.Return` builtin-frame traversal, not private-worker
recognition, list-head simplification, or broad builtin unfolding. A
2026-07-18 fresh scratch in
`/tmp/cabol-bank01-head-20260718/bank-01-deposit.blaster` combined the
old CEK constant-value normalizer with a continuation-local residual
retry inside `cabolContinueValueSuccessWhnf?`: patched `OptimizeApp`
compiled (`/tmp/cabol-bank01-head-cont-retry-optapp2-20260718.log`,
`exit=0`) and `CabolBlaster.Optimize` built quickly as `Undetermined`
(`/tmp/cabol-bank01-head-cont-retry-optimize-420-20260718.log`,
`exit=0`), but `CabolBlaster.Theorems` still timed out under a 900s cap
after `Spec`, prep-CEK `Prepared`, and `Obligations`
(`/tmp/cabol-bank01-head-cont-retry-theorems-900-20260718.log`,
`exit=124`) with no `Theorems.olean`. Do not productize the combined
normalizer/retry helper as Bank-01 closure. A 2026-07-19 fresh current
replay in `/tmp/cabol-bank01-current-replay-20260719/bank-01-deposit.blaster`
rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
manifest remains nonrecursive at 86,899 bytes / 1,069 lines / 157 builtins,
and the generated theorem source is 456 lines. Same-workdir scratch traces
now refine the lower boundary: a `dsimp`-only copy leaves four direct
`cabolRunDataListOpResidual` goals, residual unfolding leaves eight
`cabolContinueValue` goals, and continuation unfolding lowers those to
eight direct `runSteps default (State.Return ...)` branches with no
residual/continuation anchors. The matching continuation-unfold proof copy
timed out under 420s after `Prepared` with no theorem `.olean`. A fresh
focused replay in
`/tmp/cabol-bank01-option-cases-20260719/bank-01-deposit.blaster` rebuilt
generated source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
1200s Lake cap. No `Theorems.olean` was produced, and a separate
`CabolBlaster.Diagnostics` build in the preserved project succeeded. Keep
Bank-01 classified as final theorem/proof-search below the CEK
`State.Return` / value-map traversal boundary, not source Blasterization or
generated-project prep. A
post-patch
`nix develop -c make test-blaster-ctf-09-nix` regression still reports
`Valid` (`Theorems` 7.9s) with the mapper rewrite active. A fresh
2026-07-17 Bank-10 replay in `/tmp/cabol-bank10-fresh-20260717`
rebuilt generated source, patched Blaster dependencies, `Spec`,
prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after
300s. The follow-up raw optimizer probe showed the remaining op-2 miss
as a projection-chain mapper argument; theorem-prelude `only-optimize`
timed out after 360s, and a `whnf` reducer produced invalid free variable
`_fvar.328`. Keep Bank-10 on bounded native-asset/value-map continuation
proof work, not source Blasterization or another shallow projection-chain
or `whnf` residual normalizer. The preserved
`/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
trace/proof work narrows Bank-10 below op-2 list nullness: the trace
reaches `cabolContinueValue 9790 ... (Bool false)`, steps through
`IfThenElse false`, and lands in the selected native-asset/value-map
branch, while the matching proof still times out. Scratch `runSteps`
proof-fastpath attempts are negative evidence: a direct
`State.Eval`/`State.Return` success hook produced a `Falsified` theorem
result, and a safer bounded-96 wrapper around the existing
`cabolReduceRunStepsApp?` reducer produced no theorem artifact under a
180s cap. Do not reopen broad `runSteps` success rewriting as the next
Bank-10 bridge. A follow-up state-head composition helper now lets
`runSteps.match_1` reduce direct `ifBoundOtherwiseError` and CEK
argument-guard state heads before falling back to `whnf`; Bank-10
compile/optimize replays in `/tmp/cabol-bank10-statehead-compile-20260717`
and `/tmp/cabol-bank10-statehead-opt-20260717` rebuilt patched
`OptimizeApp`/`Basic` and `CabolBlaster.Optimize`, but the optimize
profile stayed unchanged at `total=153130`. Scratch Step24/Step30
ifBound traces in
`/private/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
show chained CEK lookups/projections below the current boundary, so the
helper is reusable support rather than Bank-10 closure. The matching
current-stack Step30 proof copy in
`/tmp/cabol-bank10-statehead-opt-20260717/bank-10-transfer.blaster`
still timed out under a 420s cap
(`/tmp/cabol-bank10-statehead-step30-ifbound-blaster-20260717.log`,
`exit=124`). A same-day current-head Bank-10 baseline in
`/tmp/cabol-bank10-direct-continuation-head-20260717/bank-10-transfer.blaster`
rebuilt generated source, patched dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after 420s. A follow-up runner patch lets
`cabolOptimizeSuccessState?` reduce `isSuccessful` state arguments with
the existing guarded `runSteps.match_1` and direct `runSteps` reducers
before unfolding. Fresh Bank-10 validation in
`/tmp/cabol-bank10-success-runsteps-statearg-compile-20260717` rebuilt
patched `OptimizeApp`/`Basic`; the matching theorem replay in
`/tmp/cabol-bank10-success-runsteps-statearg-theorem-20260717/bank-10-transfer.blaster`
rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still timed
out in `CabolBlaster.Theorems` after 420s. This is reusable
state-argument simplification support only; Bank-10 remains on the
branch-local native-asset/value-map continuation bridge. A Bank-01 side
probe in fresh current-stack
`/tmp/cabol-bank01-statehead-compile-20260717/bank-01-deposit.blaster`
adapted the same TxInfo-list residual classifier: traces reduce the
three final op-2 `txInfoInputsToListData.go` branches to
`cabolContinueValue 9789 ... (Bool false)`, but the matching
`CabolBlaster.TheoremsTxInfoListChangeBlaster` proof copy still timed
out under 420s after `Spec`, prep-CEK `Prepared`, and `Obligations`.
Keep Bank-01 on a deeper TxInfo-list worker / CEK continuation bridge,
not another theorem-local op-2 unfold. A follow-up guarded
`cabolContinueValueSuccess?` runner reducer lets `cabolSuccessState?`
reduce direct `isSuccessful (cabolContinueValue ...)` states only when
the existing CEK continuation interpreter makes a concrete step; the
fresh
`/tmp/cabol-bank01-continuevalue-compile-20260717/bank-01-deposit.blaster`
replay rebuilt patched `OptimizeApp`/`Basic`, `Spec`, prep-CEK
`Prepared`, and `Obligations`, but the copied
`CabolBlaster.TheoremsTxInfoListChangeBlaster` proof still timed out
under the 420s theorem cap
(`/tmp/cabol-bank01-continuevalue-txinfo-list-change-blaster-20260717.log`,
`exit=124`). Treat this as reusable CEK support, not Bank-01 closure.
A later term-level `MapData` runner bridge and generated V3
`txInfoInputsToListData` nil/cons `Spec` lemmas both validated on fresh
Bank-01 workspaces, but fresh theorem replays still timed out after
`Spec`, prep-CEK `Prepared`, and `Obligations`. Later checking showed
the non-structural private `txInfoInputsToListData.go` shape can be
bridged theorem-side with
`rw [← CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.eq_1]`, and
the current structural mapper profile is already below that boundary. Do
not spend the next Bank-01 pass on public TxInfo-list simp plumbing or
private-worker recognition.
A follow-up direct `runSteps` state-head reducer and WHNF-exposed
`cabolContinueValue` continuation reducer compile in fresh Bank-01
generated projects: `/tmp/cabol-bank01-continuation-whnf-compile-20260717/bank-01-deposit.blaster`
rebuilt patched `OptimizeApp`/`Basic`, and
`/tmp/cabol-bank01-continuation-whnf-theorem-20260717/bank-01-deposit.blaster`
rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`. The latter still
timed out in `CabolBlaster.Theorems` after 420s with no
`Theorems.olean`, so treat these reducers as reusable CEK proof support,
not Bank-01 closure. A local-only binder-free nonempty op-2 shortcut in
the same runner area compiled and replayed Bank-01 in
`/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster`, but again
timed out in `CabolBlaster.Theorems` after `Spec`, prep-CEK `Prepared`,
and `Obligations`, with no `Theorems.olean`; the generated theorem stayed
byte-identical to the continuation-WHNF baseline, and the patch was
backed out. Do not spend the next pass on the `consProp.hasLooseBVars`
shortcut unless a new trace shows it changes the final branch.
Two scratch-only Bank-01 traces are also negative evidence. A copied
full-theorem `only-optimize: 1` trace in
`/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster` timed out
under 180s while only replaying through `Prepared`, with no `.olean`
artifact
(`/tmp/cabol-bank01-consprop-onlyopt-trace-20260717.log`). A
continuation-argument trace in
`/private/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`
built successfully as `CabolBlaster.TheoremsTxInfoContinueArgTrace20260717`
after unfolding `runSteps`, `step`, `ifArgVOtherwiseError`, and
`evalBuiltin`, but it still leaves three top-level `isSuccessful` goals
headed by the private `txInfoInputsToListData.go` worker and twelve
`UnMapData` anchors; `ifArgQOtherwiseError` was unused. Do not spend the
next Bank-01 pass on full-theorem `only-optimize` tracing or bare
`ifArgV` / `ifArgQ` / `evalBuiltin` unfolding. That non-structural worker
can be bridged through the public `.eq_1` theorem; the sharper current
diagnostic is CEK `State.Return` frame-stack traversal after the
structural mapper and concrete list-head boundary.
A same-workspace public-list rewrite trace
`CabolBlaster.TheoremsTxInfoPublicListTrace20260717` also built in
`/private/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`,
but the generated public V3 `txInfoInputsToListData` nil/cons simp
lemmas were unused and the trace stayed at the same three
`txInfoInputsToListData.go` worker-headed goals with twelve `UnMapData`
anchors. A first-branch-only Blaster scratch
`CabolBlaster.TheoremsTxInfoFirstBranchBlaster20260717` then timed out
under a 240s shell cap with no `.olean`; the log only reached
`Prepared` replay. This rules out branch splitting by itself as a cheap
Bank-01 closure path.
A follow-up proof-fastpath patch now beta-reduces selected
`runSteps.match_1` branches with `headBeta'`, so already-generated
recursive CEK branches expose direct `runSteps` / `step` redexes earlier.
Fresh Bank-10 validation in
`/tmp/cabol-bank10-runsteps-match-beta-compile-20260717` rebuilt patched
`OptimizeApp`/`Basic`; the theorem replay in
`/tmp/cabol-bank10-runsteps-match-beta-theorem-20260717/bank-10-transfer.blaster`
rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still timed
out in `CabolBlaster.Theorems` after 420s. The shared regression check
`nix develop -c make test-blaster-ctf-09-nix` still reports `Valid`
(`Theorems` 6.5s) under the legacy list-case profile. Keep this as
runner simplification support, not Bank-10 closure.
A follow-up runner patch adds bounded direct `runSteps` reduction using
the existing one-step direct reducer, and recognizes
`UnMapData (IsData.toData txOut)` by projecting the serialized `TxOut`
value field as `Data.Map txOutValue`. Fresh Bank-10 compile gates in
`/tmp/cabol-bank10-bounded-runsteps-compile2-20260717` and
`/tmp/cabol-bank10-txout-unmap-compile-20260717` rebuilt patched
`OptimizeApp`/`Basic`; matching theorem replays in
`/tmp/cabol-bank10-bounded-runsteps-theorem-20260717/bank-10-transfer.blaster`
and
`/tmp/cabol-bank10-txout-unmap-theorem-20260717/bank-10-transfer.blaster`
rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
timed out in `CabolBlaster.Theorems` after 420s. The shared CTF
regression `nix develop -c make test-blaster-ctf-09-nix` still reports
`Valid` (`Theorems` 8.4s) under the legacy list-case profile. Treat
these as reusable proof support, not Bank-10 closure. The next Bank-10
work should target the resolved-`TxInInfo` / private-worker value-map
handoff rather than broad `runSteps` success rewriting or `whnf`
normalization.
A follow-up runner patch now recognizes the direct serialized
`TxInInfo -> txInInfoResolved.txOutValue` path as `Data.Map txOutValue`.
Fresh Bank-10 compile validation in
`/tmp/cabol-bank10-txininfo-valuemap-compile-20260717` rebuilt patched
`OptimizeApp`/`Basic`; the theorem replay in
`/tmp/cabol-bank10-txininfo-valuemap-theorem-20260717/bank-10-transfer.blaster`
rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then still timed out only in `CabolBlaster.Theorems`
after 420s. The copied Step12 trace
`/tmp/cabol-bank10-txininfo-valuemap-step12-trace-20260717.log` rebuilt
and showed the residual unchanged at the four selected-branch
`UnMapData` applications, now clearly behind higher-order
`dbi_1 (dbi_2 dbi_n)` value-map thunks while surrounding assumptions
already reduce to concrete `Data.Map tokenMap` matches. Keep this as
proof support only. The next Bank-10 work should target that
higher-order private-worker/value-map thunk, not another direct
serialized `TxOut`/`TxInInfo` projection.
A follow-up local beta-recognizer probe is also ruled out as a promoted
runner change. The first version compiled patched `OptimizeApp`/`Basic`
in `/tmp/cabol-bank10-lamarg-compile-20260717`, but the theorem replay
in `/tmp/cabol-bank10-lamarg-theorem-20260717/bank-10-transfer.blaster`
still timed out after `Spec`, prep-CEK `Prepared`, and `Obligations`.
Moving the guarded lambda-argument helper into the first mutual
known-data/list/pair recognizer group compiled again in
`/tmp/cabol-bank10-lamarg-mutual-compile-20260717`, but
`/tmp/cabol-bank10-lamarg-mutual-theorem-20260717/bank-10-transfer.blaster`
also timed out only in `CabolBlaster.Theorems` after 420s, and
`CabolBlaster.Optimize` stayed `Undetermined`
(`/tmp/cabol-bank10-lamarg-mutual-optimize-20260717.log`). Do not spend
the next pass on generic term-level beta recognition alone; target the
specific branch-local value-map handoff or a smaller theorem-side bridge.
A same-day second-field `UnMapData` fallback and source-equality-map
amount handoff were also tested locally and not promoted. The second-field
fallback compiled patched `OptimizeApp`/`Basic` in
`/tmp/cabol-bank10-secondfield-compile-20260717`, but the theorem replay
in `/tmp/cabol-bank10-secondfield-theorem-20260717/bank-10-transfer.blaster`
still timed out only in `CabolBlaster.Theorems` after `Spec`, prep-CEK
`Prepared`, and `Obligations`. The equality-map handoff compiled in
`/tmp/cabol-bank10-sourceeq-compile-20260717`, but
`/tmp/cabol-bank10-sourceeq-theorem-20260717/bank-10-transfer.blaster`
hit the same theorem-phase timeout. The copied trace
`/tmp/cabol-bank10-sourceeq-step12-trace-20260717.log` still has the
same four selected-branch `UnMapData` sites at lines 2111, 2246, 2315,
and 2476, with no `Theorems.olean`; keep the next pass on the
branch-local higher-order value-map thunk itself.
A later head/tail bounded-value probe in
`/private/tmp/cabol-bank10-headtail-probe-20260717/bank-10-transfer.blaster`
instrumented the `UnMapData` evaluator and bounded-asset reducers but
timed out before any probe hit or theorem artifact. Do not spend the
next Bank-10 pass on a standalone `HeadList (TailList dbi_n)` reducer
without new trace evidence.
A throwaway Bank-10 compiler-profile experiment in
`/tmp/cabol-bank10-inline-bounded-20260717/bank-10-transfer.blaster`
disabled repeated bounded-asset lookup sharing and removed the generated
`voab_lookup_fn` / `voab_lookup_pairs` shape from the source-level
obligation. The regenerated project built through `Spec`, prep-CEK
`Prepared`, `Obligations`, and `CabolBlaster.Optimize`, but full
`CabolBlaster.Theorems` still timed out after the 1200s cap with no
`Theorems.olean`. The temporary CABOL knob was backed out; do not
productize a Bank-10 inline-bounded-lookup Make target without a deeper
continuation bridge.
A 2026-07-17
worktree audit found no committed Blaster
branch ahead of this worktree; the clean `cabol-blaster-master` sibling
is `master` behind this branch (`audit/2026-06-17-findings..master` has
no commits), and the dirty `cabol-midnight-zkir` sibling has no
runner/CEK-patch/manifest proof changes to port. A fresh
2026-07-17 Bank-00 scratch in
`/private/tmp/cabol-bank00-next-20260717` copied the current theorem to
`CabolBlaster.TheoremsSignerSplitOptimizeTrace`, added the known
signatory split, and replaced the final solver with
`blaster (only-optimize: 1); trace_state; admit`; it still timed out
under a 300s shell cap before producing an optimize trace, with the log
stopping after prep-CEK `Prepared`. Keep Bank-00 on a runner/prepared-CEK
residual bridge or direct concrete output/data/value continuation helper,
not theorem-level signer-split tracing. A later
`/private/tmp/cabol-bank00-byte-eqmap-probe-20260717` scratch added
`ByteString` equalities to the Blaster hypothesis map, but the focused
field proof still timed out after `Spec`, prep-CEK `Prepared`, and
`Obligations` with no `.olean`; do not promote that equality-map change
as Bank-00 closure. A 2026-07-18 same-workdir prop-unfold trace,
`CabolBlaster.TheoremsBank00PropUnfoldTrace20260718`, builds and
sharpens Bank-00 to two `isSuccessful (cabolDataCaseState ...)` goals
containing `cabolRunDataListOpResidual 9762`, concrete `dbi_12`
three-output environment references, eight `UnMapData` sites, six
`EqualsInteger` sites, and two `LessThanEqualsInteger` sites
(`/tmp/cabol-bank00-prop-unfold-trace-20260718.log`, 6,924 lines). The
matching scratch `only-optimize` trace copy timed out under a 300s cap
after prep-CEK `Prepared`, with no `.olean` and no trace artifact
(`/tmp/cabol-bank00-prop-onlyopt-trace-20260718.log`, `exit=124`).
Keep the next Bank-00 pass on a concrete output/value CEK continuation
helper below the data-case/list residual, not another broad
theorem-level optimizer trace. A deeper same-workdir trace,
`CabolBlaster.TheoremsBank00ResidualUnfoldTrace20260718`, explicitly
unfolds both `cabolDataCaseState` and the irreducible
`cabolRunDataListOpResidual`; it builds in 4.0s and lowers the boundary
to two `isSuccessful` goals with zero direct residual terms, four
`cabolContinueValue 9762` occurrences, six `UnMapData`, two
`EqualsInteger`, ten `HeadList`, ten `TailList`, ten `NullList`,
thirty-eight `dbi_12`, and thirteen `txInfoSignatoriesToListData`
references (`/tmp/cabol-bank00-residual-unfold-trace-20260718.log`,
8,066 lines). The matching real proof copy,
`CabolBlaster.TheoremsBank00ResidualUnfoldBlaster20260718`, timed out
under a 420s cap after prep-CEK `Prepared`, with no `.olean`
(`/tmp/cabol-bank00-residual-unfold-blaster-420-20260718.log`,
`exit=124`). Treat that as the lower Bank-00 boundary and target the
signatory op-2 false branch feeding the concrete output/value CEK
continuation, not another plain residual unfold. A final same-workdir
signatory-simp trace,
`CabolBlaster.TheoremsBank00ResidualSimpTrace20260718`, reruns the
post-residual simplifier on
`CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData`; it builds in
1.0s and lowers the goal again to two direct
`isSuccessful (cabolContinueValue 9762 ... Bool false)` goals with zero
direct residual, `runSteps`, or `State.Return` terms, two
`cabolContinueValue`, eight `UnMapData`, six `EqualsInteger`, two
`LessThanEqualsInteger`, eight each of `HeadList` / `TailList` /
`NullList`, thirty-six `dbi_12`, and nine remaining
`txInfoSignatoriesToListData` references inside the captured CEK
environment (`/tmp/cabol-bank00-residual-simp-trace-20260718.log`,
4,792 lines). The matching proof copy,
`CabolBlaster.TheoremsBank00ResidualSimpBlaster20260718`, still timed
out under 420s after prep-CEK `Prepared`, with no `.olean`
(`/tmp/cabol-bank00-residual-simp-blaster-420-20260718.log`,
`exit=124`). Treat this as the current lowest Bank-00 boundary and
target the direct `cabolContinueValue` output/value CEK frame stack, not
the signatory list residual. Unfolding `cabolContinueValue` itself in
`CabolBlaster.TheoremsBank00ContinueUnfoldTrace20260718` also builds in
1.0s and converts that wrapper to two direct
`runSteps default (State.Return ... Bool false) 9762` goals with zero
direct residual or `cabolContinueValue` terms, eight `UnMapData`, six
`EqualsInteger`, two `LessThanEqualsInteger`, eight each of `HeadList` /
`TailList` / `NullList`, and thirty-six `dbi_12` references
(`/tmp/cabol-bank00-continue-unfold-trace-20260718.log`, 4,796 lines).
The matching proof copy,
`CabolBlaster.TheoremsBank00ContinueUnfoldBlaster20260718`, timed out
under 420s after prep-CEK `Prepared`, with no `.olean`
(`/tmp/cabol-bank00-continue-unfold-blaster-420-20260718.log`,
`exit=124`). Treat this as the current Bank-00 boundary; it now belongs
with the other branch-local `State.Return` CEK frame/value-map scanners,
not signatory-list residual work. A matching direct-boundary
`only-optimize` copy,
`CabolBlaster.TheoremsBank00ContinueOnlyOptimizeTrace20260718`, also
timed out under a 300s cap after prep-CEK `Prepared`, with no `.olean`
and no trace artifact
(`/tmp/cabol-bank00-continue-onlyopt-trace-20260718.log`, `exit=124`).
Do not spend another Bank-00 slot on full-theorem optimizer tracing from
this boundary; move to a guarded branch-local `State.Return` value-map
scanner. Fresh 2026-07-16
Bank-01
runner follow-ups moved the current
replay through patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK
`Prepared`, and `Obligations`; the run still times out only in
`CabolBlaster.Theorems`. The latest
`/tmp/cabol-bank01-argmatch-20260716` replay adds direct WHNF-backed
`step.match_3` / `runSteps.match_1` reducers plus CEK builtin-tail
dispatch normalization for observed builtin eta payloads and generated
`ifArgV/ifArgQOtherwiseError` guards. It produces no
`cabol-reduce-match.log`, reaches `progress@31274000`, and leaves
remaining pressure in builtin evaluation/list-pair matcher churn plus
deep `runSteps`. Treat the new runner support as reusable proof
infrastructure, not Bank-01 closure. A later fresh current-stack Bank-01
replay in `/tmp/cabol-bank01-current-20260716b` includes the later
evaluator-dispatch and guarded `runSteps.match_1` / `Bool.ifThenElse`
runner support, rebuilds `Spec`, prep-CEK `Prepared`, and `Obligations`,
then times out only in `CabolBlaster.Theorems` after the full 1200s cap
with no `Theorems.olean`. The final theorem profile reaches
`progress@51237000`; scratch trace
`/tmp/cabol-bank01-current-trace-20260716b.log` leaves three concrete
`isSuccessful` goals after the theorem prelude. A deeper scratch
`/tmp/cabol-bank01-current-dsimp-trace-20260716c.log` run expands those
to three datum-constructor branches, each starting at
`cabolRunDataListOpResidual 9789` over the private V3
`txInfoInputsToListData.go` worker. A direct Lean environment query
confirms the worker names already contain the exact `go` component used
by the generated private-worker recognizer. Keep Bank-01 open as final
theorem/proof-search work, not missing Blasterization, private mapper
recognition, or generated setup. A fresh non-reused HEAD replay in
`/tmp/cabol-bank01-head-trace-20260716` reproduces that classification:
`Spec.olean`, `Prepared.olean`, and `Obligations.olean` are present,
`Theorems.olean` is absent, and the 300s theorem cap exits with the app
profile led by `runSteps`, `Blaster.dite'`, `List.cons`, `Eq`, and
`ifThenElse`.
A clean 2026-07-16 Bank-00 legacy-list replay in
`/tmp/cabol-bank00-legacy-list-20260716` reached `CabolBlaster.Theorems`
but reported `Falsified` after 288s, so the legacy list-case profile is
not a bank proof profile. A separate prep-CEK scratch in
`/tmp/cabol-bank00-validoutputs-clean-20260716` preserved
`hValidContext18 : cabolValidOutputs ctx` through output/value splitting
and simplification; it compiled but the warmed theorem still exited 124
after the full 1200s cap. Keep Bank-00 on a deeper output/data/value CEK
bridge, not more aggregate valid-output plumbing.
A fresh strict Bank-04 replay in
`/tmp/cabol-bank04-e28fff39` under the same current runner stack rebuilds
`Spec`, prep-CEK `Prepared`, and `Obligations`, then times out only in
`CabolBlaster.Theorems` after the full 1200s cap. Keep Bank-04 open as
theorem/proof-search work; this is not a `Valid` proof and not a traced
optimizer replacement. A 2026-07-17 trace/simp scratch in the same
workspace shows final `simp` removes only the `have x := ctx` wrapper
and leaves six direct `isSuccessful` goals; the matching real
`CabolBlaster.TheoremsCurrentSimpProof` copy still timed out under the
300s cap after prep-CEK `Prepared`, so wrapper cleanup is not a Bank-04
closure path. A 2026-07-18 corrected `.prop` trace in the current
structural-mapper workspace
`/tmp/cabol-bank04-structural-full-20260717/bank-04-lifecycle.blaster`
builds `CabolBlaster.TheoremsBank04PropTrace20260718` and reaches six
raw `runSteps default (State.Return ...) 9789` success matches with zero
direct residual-helper/private-mapper anchors, six `UnMapData` sites,
and 414 `UnConstrData` occurrences
(`/tmp/cabol-bank04-prop-trace-20260718.log`). The matching real proof
copy, `CabolBlaster.TheoremsBank04PropBlaster20260718`, still exits 124
under a 420s cap after `Prepared`, with no `.olean`
(`/tmp/cabol-bank04-prop-blaster-420-20260718.log`). Keep Bank-04 on the
branch-local CEK `State.Return` builtin-frame/value-map boundary shared
with Bank-05/09/10, not wrapper cleanup, source Blasterization, mapper
recovery, or shallow raw-match reducers. A later 2026-07-19 scratch
`State.casesOn`/runSteps scrutinee reducer compiled in `OptimizeApp` and
`Basic`, but rebuilding
`CabolBlaster.TheoremsBank04PropTrace20260718` left the trace unchanged:
six `runSteps default`, six `State.Return`, 36 `IfThenElse`, 120
`EqualsData`, 42 `EqualsInteger`, six `UnMapData`, 414 `UnConstrData`,
and 24 each of `HeadList` / `TailList` / `NullList`
(`/tmp/cabol-bank04-statecases-runsteps-trace-20260719.log`). Do not
productize this shallow scrutinee hook. A follow-up generated-Blaster
scratch in the same workspace raised `cabolRunStepsReducerLimit` from 24
to 96; `OptimizeApp` compiled
(`/tmp/cabol-bank04-runsteps-limit96-optapp-20260719.log`, exit 0) and
`CabolBlaster.TheoremsBank04PropTrace20260718` rebuilt
(`/tmp/cabol-bank04-runsteps-limit96-prop-trace-240-20260719.log`, exit
0), but the trace stayed at the same useful counters: six
`runSteps default`, six `State.Return`, 414 `UnConstrData`, six
`UnMapData`, 120 `EqualsData`, and 24 each of `HeadList` / `TailList` /
`NullList`. Keep
Bank-04 off generic `runSteps` reducer-budget increases.
A fresh 2026-07-16 Bank-05 current-stack replay in
`/tmp/cabol-bank05-current-20260716` rebuilds patched `OptimizeApp` /
`Basic`, `Spec`, prep-CEK `Prepared`, `Obligations`, and
`CabolBlaster.Optimize`; `Optimize.olean` is present and the final
optimizer profile finishes at `total=148505`. A warmed
`CabolBlaster.Theorems` replay in the same workspace still times out
after the full 1200s cap with no `Theorems.olean`. Keep Bank-05 open as
final theorem/proof-search work under the current runner, not generated
optimizer build work or missing source Blasterization. A 2026-07-17
scratch `CabolBlaster.TheoremsBank05SimpAllProof` copy kept the admitted
`simp_all` trace prelude and replaced the trace/admit tail with
`blaster (timeout: 10)`, but it still timed out under 300s after
`Prepared`; the `simp`/`simp_all` traces both remain at six
`match applied_bank_05_misconfiguration_fake_config_defect.prop ...`
goals, so final pre-normalization is not Bank-05 closure. A follow-up
same-workspace redeemer-field split built
`CabolBlaster.TheoremsBank05RedeemerTrace` and produced
`TheoremsBank05RedeemerTrace.olean`, but the matching strict
`CabolBlaster.TheoremsBank05RedeemerProof` copy exited 124 under a 420s
cap with no proof `.olean`; redeemer-field splitting alone is not
Bank-05 closure. A 2026-07-18 corrected `.prop` trace in
`/tmp/cabol-bank05-structural-full-20260717/bank-05-misconfiguration.blaster`
builds `CabolBlaster.TheoremsBank05PropTrace20260718` and moves the
case below the old `match applied_bank_05...prop` layer: there are no
direct residual-helper or private V3 input-list worker anchors left, and
the six remaining goals are raw
`runSteps default (State.Return ...) 9789` continuations with 18
`UnMapData` sites. The matching
`CabolBlaster.TheoremsBank05PropBlaster20260718` proof copy still exits
124 under a 420s cap after `Prepared`, and
`TheoremsBank05RunStepsTrace20260718` confirms theorem-local CEK
unfolding alone does not leave the `State.Return` class. Keep the next
Bank-05 pass on a branch-local raw `runSteps` / `State.Return`
value-map continuation reducer. A later same-workspace inspector,
`CabolBlaster.TheoremsBank05ExprInspect20260718`, shows the printed raw
match is elaborated as an `mdata`-wrapped
`PlutusCore.UPLC.Utils.fromHaltState.match_1` application, not
`State.casesOn`/`State.rec`
(`/tmp/cabol-bank05-expr-inspect6-20260718.log`). A sound scratch
`fromHaltState.match_1` reducer for exact `Halt => True` /
`other => False` branches compiled, but the full-theorem `only-optimize`
diagnostic still timed out under 300s with no `.olean`
(`/tmp/cabol-bank05-fromhalt-hook-onlyopt-300-20260718.log`); unsound
`return True` and diagnostic-throw variants also timed out under
180s/120s without firing
(`/tmp/cabol-bank05-fromhalt-trueprobe-onlyopt-180-20260718.log`,
`/tmp/cabol-bank05-fromhalt-hitprobe-onlyopt-120-20260718.log`). Do not
spend the next Bank-05 slot productizing a raw `fromHaltState` matcher
reducer; the current timeout occurs before that goal-app hook is reached.
A 2026-07-19 theorem-local source-output split in the same structural
workspace extracted `hSource11IndexedAddress` and
`hSource11IndexedLovelace` after redeemer normalization and rebuilt
`CabolBlaster.TheoremsBank05RunStepsTrace20260718`, but
`/tmp/cabol-bank05-outputfact-runsteps-trace-20260719.log` remained at six
`runSteps default (State.Return ...) 9789` goals with unchanged residual
counts: 18 `UnMapData`, 138 `EqualsData`, 42 `EqualsInteger`, and 24 each
of `HeadList`/`TailList`/`NullList`. Do not retry theorem-side
attacker-output fact splitting; the next Bank-05 slot still belongs below
the raw `State.Return` value-map/list traversal boundary.
A fresh 2026-07-16 HEAD-stack Bank-07 replay in
`/tmp/cabol-bank07-head-current-20260716` rebuilt patched Blaster
dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed
out only in `CabolBlaster.Theorems` after the full 1200s cap with no
`Theorems.olean`; keep Bank-07 open as final theorem/proof-search work,
not missing source Blasterization.
A follow-up 2026-07-16 guarded `runSteps.match_1` / `Bool.ifThenElse`
CEK-state distribution helper built `CabolBlaster.Optimize` in
`/tmp/cabol-bank07-ifmatch2-20260716` with `Optimize.olean` present and
lowered the optimize-only profile to `total=148314`, but warmed
`CabolBlaster.Theorems` still timed out after 1200s with no
`Theorems.olean`; do not count that helper as Bank-07 closure. A
2026-07-17 scratch in
`/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
also rewrote the op-2 residual `xs` through Blaster's equality map before
mapped-list emptiness checking; `CabolBlaster.Optimize` still built
quickly, but the real theorem exited 124 under a 600s cap with no
`Theorems.olean`, so equality-map `xs` rewriting is not the next
Bank-07 bridge. A fresh 2026-07-17 Bank-07 replay after the
`runSteps.match_1` branch beta-reduction patch in
`/tmp/cabol-bank07-runsteps-beta-head-20260717/bank-07-no-mint-no-problem.blaster`
rebuilt generated source, patched Blaster dependencies, `Spec`,
prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after 420s with the same nonrecursive
142,939-byte / 1,736-line / 247-builtin profile. Treat branch
beta-reduction as reusable CEK runner support only; the next Bank-07
bridge remains below the prepared CEK/value-output acceptance tail.
A 2026-07-18 scratch in
`/private/tmp/cabol-bank07-structural-full-20260717/bank-07-no-mint-no-problem.blaster`
rebuilt the current structural trace and corrected generated-prop
unfolding to `applied_bank_07_no_mint_no_problem_token_escape_defect.prop`.
The trace module
`CabolBlaster.TheoremsBank07ContinueTrace20260718` simplified op-2
input-list nullness into six direct
`runSteps default (State.Return ... IfThenElse false ...) 9789` goals
with embedded `HeadList`, `TailList`, `UnConstrData`, `UnMapData`, and
`EqualsData` sites
(`/tmp/cabol-bank07-continue-trace-op2simp-20260718.log`, `exit=0`).
The matching `CabolBlaster.TheoremsBank07ContinueBlaster20260718` proof
copy still timed out under 420s after prep-CEK `Prepared`
(`/tmp/cabol-bank07-continue-blaster-420-20260718.log`, `exit=124`) and
produced no `.olean`. Keep the next Bank-07 implementation slot on a
branch-local `State.Return` CEK frame scanner through `IfThenElse`,
`HeadList` / `TailList`, and `UnMapData`, tied to the indexed
native-asset facts; do not productize theorem-local op-2 simplification
as closure. A same-day scratch in
`/tmp/cabol-bank07-false-if-return-20260718/bank-07-no-mint-no-problem.blaster`
compiled a guarded `fromHaltState.match_1` / reducible-`runSteps` wrapper
rewrite (`/tmp/cabol-bank07-fromhalt-runsteps-optapp-20260718.log`,
`exit=0`), but the trace still exposed the same six fuel-9789
`State.Return ... IfThenElse false` goals
(`/tmp/cabol-bank07-fromhalt-runsteps-trace-20260718.log`, `exit=0`) and
the focused proof timed out after 420s after `Prepared`, with no `.olean`
(`/tmp/cabol-bank07-fromhalt-runsteps-blaster-420-20260718.log`,
`exit=124`). Do not productize a raw from-halt/runSteps wrapper rewrite
without new trace evidence that the branch-local CEK frame scanner moves.
A 2026-07-19 theorem-local indexed-asset rewrite trace in the same
workspace also rebuilt
`CabolBlaster.TheoremsBank07AssetRwTrace20260719`, but left the same six
`runSteps default` / `State.Return` goals, 36 `IfThenElse`, 150
`EqualsData`, 42 `UnMapData`, 390 `UnConstrData`, 24 each of
`HeadList` / `TailList` / `NullList`, and the same 3/3 `hSource3` /
`hSource6` split. Do not spend the next Bank-07 pass on
theorem-prelude indexed-asset rewrites.
A fresh strict Bank-08 replay in `/tmp/cabol-bank08-e28fff39` under the
latest runner stack also rebuilds `Spec`, prep-CEK `Prepared`, and
`Obligations`, then times out only in `CabolBlaster.Theorems` after the
full 1200s cap. Keep Bank-08 open as final theorem/proof-search work;
a follow-up `/tmp/cabol-bank08-bdata-eta-20260716` trace removed the
narrow `VBuiltin BData` `step.match_3` reduce-match anchor by extending
observed-builtin eta handling to data constructors, but still timed out
in theorem search after 300s with pressure in builtin/list-data
traversal and deep `runSteps`. A later
`/tmp/cabol-bank08-evalmatch2-20260716` replay added unfolded
`evaluateBuiltinFunction.match_1` dispatch compaction and reduced those
app traversal samples from 178 to 3, but still timed out only in
`CabolBlaster.Theorems` after 300s with remaining `runSteps` and
selected builtin/list-data traversal pressure. A later exact `.prop` /
`dsimp` trace in `/tmp/cabol-bank08-exact-dsimp-trace-20260716d.log`
exposes six op-2 `cabolRunDataListOpResidual 9785` `isSuccessful` goals
over the private V3 `txInfoInputsToListData.go` worker, and a guarded
runner helper now normalizes recognized V3 TxInfo data-list
mapper/worker residual arguments before success-state proof extraction.
The fresh `/tmp/cabol-bank08-residual-norm2-20260716` replay builds
patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, `Obligations`, and
`CabolBlaster.Optimize`, but warmed `CabolBlaster.Theorems` still exits
124 after the full 1200s cap with no `Theorems.olean`. Keep Bank-08 open
as final theorem/proof-search work, not shallow mapper/residual
normalization. A same-day theorem-local Bool-false continuation trace in
`/tmp/cabol-bank08-op2-unfold-tail-20260717/bank-08-self-collision.blaster`
gets past `cabolContinueValue` and four CEK `runSteps`/`step` layers to
six `runSteps ... 9781` goals headed by `VBuiltin IfThenElse` with
delayed branch arguments and twelve `UnMapData` sites; the deterministic
proof copy still times out under 240s with no `.olean`, so Bank-08 now
needs a branch-continuation/value-map scanner bridge.
A fresh non-reused 2026-07-16 Bank-09 current-stack strict replay in
`/tmp/cabol-bank09-current-strict-20260716` rebuilt patched Blaster
dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed
out only in `CabolBlaster.Theorems` after the full 1200s Lake cap with
no `Theorems.olean`. The final theorem profile reached
`progress@46420000`, with app traversal still led by CEK `runSteps`,
`step`, `State.Return`, builtin evaluation, `List.cons`, and Data/TxInfo
serialization heads. Keep Bank-09 open as final theorem/proof-search
work over the mapped-input CEK/value continuation, not source
Blasterization, generated setup, or shallow TxInfo residual
normalization. A same-workdir 2026-07-17 scratch trace
`/tmp/cabol-bank09-current-trace-20260717.log` reproduces six
`isSuccessful (cabolRunDataListOpResidual 9776 ...)` branches over the
private `V3.Contexts.txInfoInputsToListData.go*` worker, with twelve
`UnMapData` anchors. A generated-Blaster scratch `go*` private-worker
recognizer compiled but did not produce `Theorems.olean` before 600s.
The branch-local `CabolBlaster.TheoremsCurrentUnfoldResidual20260717`
classifier builds and unfolds the residual into six private-mapper /
`cabolContinueValue` branch goals, not `State.Error`; keep the next
Bank-09 pass on the mapped-input CEK continuation below that boundary,
not source Blasterization, private mapper recognition, or the old
hand-isolated residual-error probe. A fresh 2026-07-17 non-reused replay
in `/tmp/cabol-bank09-fresh-20260717/bank-09-twin-bank.blaster` rebuilt
`Spec`, prep-CEK `Prepared`, and `Obligations`, but produced no
`Theorems.olean`; a warmed direct
`timeout 120s lake build CabolBlaster.Theorems` replay logged `exit=124`
in `/tmp/cabol-bank09-fresh-theorem-120-20260717.log`. Treat this as the
current strict Bank-09 evidence before starting any new continuation
bridge.
A fresh 2026-07-16 Bank-10 current-stack trace replay in
`/tmp/cabol-bank10-current-20260716` rebuilds patched Blaster
dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and
`CabolBlaster.Optimize`; `Optimize.olean` is present and the final
optimizer profile finishes at `total=153130`. A warmed
`timeout 1200 lake build CabolBlaster.Theorems` replay exits 124 with no
`Theorems.olean`, so Bank-10 is also final theorem/proof-search work
under the latest runner, not generated optimizer or source
Blasterization work. A same-workdir scratch trace
`/tmp/cabol-bank10-current-dsimp-trace-20260716c.log` exact-unfolds the
prepared prop and still starts at one `cabolRunDataListOpResidual 9790`
over the private V3 `txInfoInputsToListData.go` worker, with the
native-asset/value-map continuation below it. Keep Bank-10 on that
bounded value-map continuation/proof-search bridge rather than another
shallow mapper recognizer. A later fresh non-reused
`/tmp/cabol-bank10-txinfo-residual-norm-20260716` replay with the TxInfo
residual-normalization runner builds patched `OptimizeApp`, `Spec`,
prep-CEK `Prepared`, and `Obligations`, then times out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap with no
`Theorems.olean`; the final theorem profile reaches `progress@63383000`.
Treat this as a negative Bank-10 result for shallow TxInfo residual
normalization, not proof closure. A later nested known-ledger serializer
compaction probe in `/tmp/cabol-bank10-known-ledger-20260716` rebuilt
patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and `Obligations`,
but still timed out only in `CabolBlaster.Theorems` after the full
1200s cap with no `Theorems.olean`. The matching optimize-trace replay
in `/tmp/cabol-bank10-known-ledger-opttrace-20260716` finished at the
same `total=153130` optimizer profile as the current baseline, so the
experimental runner change was backed out. Treat nested ledger
`toData`/TxInfo head serializer compaction as another ruled-out Bank-10
bridge unless a future patch materially changes the profile or residual.
A follow-up generic `List.isEmpty` known-list reducer probe in
`/tmp/cabol-bank10-listisempty-20260716` compiled patched
`OptimizeApp`, rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`,
then timed out in `CabolBlaster.Theorems` under a 300s cap with no
`Theorems.olean`. Direct `fn=List.isEmpty` traversal samples only moved
from 13 to 12 versus `/tmp/cabol-bank10-current-20260716`, while the
profile still ran to `progress@35227000` under CEK `runSteps` /
`State.Return`, `List.cons`, `Data.Constr`, and `toData`. The
experimental runner change was backed out; do not retry generic
`List.isEmpty` reduction as the next Bank-10 bridge without new trace
evidence.
A scratch `TheoremsTimeout60.lean` copy in
`/tmp/cabol-bank10-current-20260716/bank-10-transfer.blaster` raised only
the final `blaster` tactic timeout from 10s to 60s. It was stopped after
the profile had already climbed past `progress@32387000` on the same
CEK/list/data traversal family (`runSteps`, `State.Return`, `List.cons`,
`Data.Constr`, `toData`, and `evaluateBuiltinFunction.match_1`), with no
`TheoremsTimeout60.olean`. Treat simple solver-time tuning as a ruled-out
Bank-10 bridge; the next useful work remains a guarded bounded
native-asset/value-map continuation helper or theorem-side bridge.
A fresh 2026-07-16 op-2 normalization guard probe in
`/tmp/cabol-bank10-op2-skip-20260716` tested a broad skip for known
TxInfo data-list serializer materialization before operation-2
`NullList` residual handling. The workspace rebuilt patched
`OptimizeApp`, `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed
out only in `CabolBlaster.Theorems` after the full 1200s Lake cap with
no `Theorems.olean`; the final profile reached `progress@82496000` on
the same CEK/list/data family. A follow-up fresh
`test-blaster-ctf-06-nix` run with the broad skip regressed the known
CTF-06 strict gate by timing out in `CabolBlaster.Theorems` after 1200s,
so the runner change was reverted and must not be promoted as reusable
support. Private worker prefix recognition and one-step TxInfo data-list
normalization were also checked as scratch/negative paths and not
promoted. Keep the next Bank-10 pass on the bounded
native-asset/value-map continuation bridge.
A fresh Bank-10 replay with prep-CEK plus
`BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` in
`/tmp/cabol-bank10-legacy-list-20260716-codex` rebuilt generated source
and `CabolBlaster.Spec`, then failed in `CabolBlaster.Prepared` with
Lean deep recursion inside `cabolOptimizePrepSpecialized` /
`cabolRunPairDataListOp`; do not route Bank-10 through the CTF legacy
list-case profile. A scratch multi-argument private-worker list
recognizer compiled `Blaster.Optimize.Rewriting.OptimizeApp`, rebuilt
`CabolBlaster.Optimize` with the unchanged `total=153130` profile, and
still timed out under a warmed 300s `CabolBlaster.Theorems` replay, so
do not promote that shallow recognizer as Bank-10 closure.
A 2026-07-17 theorem-side boundary probe in
`/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
is the current useful Bank-10 scratch baseline. `TheoremsValueEqTrace`
adds `hSourceAssetTotalEq := Eq.trans hSource7Eq hSource11Eq.symm`, but
the residual remains unchanged. `TheoremsTxInfoListTrace` and
`TheoremsTxInfoListSimpTrace` unfold/simplify only
`CardanoLedgerApi.V3.Contexts.txInfoInputsToListData`; both still leave
the private `txInfoInputsToListData.go✝` worker in the trace. The
productive variant is `CabolBlaster.TheoremsTxInfoListChangeTrace`: it
unfolds the exact prepared prop, keeps the public TxInfo-list
simplification, unfolds `cabolRunDataListOpResidual`, and successfully
changes the goal to
`isSuccessful (cabolContinueValue 9790 ... (VCon (Bool false)))`. The
matching `TheoremsTxInfoListChangeBlaster` proof still timed out under a
420s cap with no `.olean`, so do not spend the next pass on op-2
input-list nullness; target the post-nullness CEK/value-map continuation
and remaining `UnMapData` sites.
The next scratch boundary in that workspace is
`CabolBlaster.TheoremsContinueStep12BoolTrace`: it unfolds
`cabolContinueValue`, takes twelve bounded CEK steps, reduces
`PlutusCore.UPLC.BuiltinFunctions.Bool.ifThenElse` /
`PlutusCore.Bool.ifThenElse`, and reaches the selected delayed
native-asset/value-map branch as a `runSteps`/`State.Eval` goal. The
same four `UnMapData` sites remain below that branch. The matching
`TheoremsContinueStep12BoolBlaster` proof timed out under both 420s and
warmed 600s caps with no `.olean`, so the next useful Bank-10 probe
should target the branch-local `UnMapData -> ConstPairDataList` and
pair-data-list `HeadList`/`TailList`/`NullList` handoff rather than
another CEK Boolean branch-selection or op-2 nullness proof.
A later term-level `UnMapData` evaluator fallback that reused the
second-field recognizer compiled in
`/tmp/cabol-bank10-term-unmap-bridge-20260717/bank-10-transfer.blaster`
and rebuilt `Prepared` / `Obligations`, but its trace log
`/tmp/cabol-bank10-term-unmap-trace-20260717.log` still exposed the same
four selected-branch `UnMapData` sites, now at lines 2097, 2232, 2301,
and 2462 under a `runSteps default (State.Eval ...)` goal with fuel
9778. The matching real theorem replay timed out under 420s with no
`Theorems.olean`
(`/tmp/cabol-bank10-term-unmap-theorems-420-20260717.log`), so do not
spend the next pass on that term-eval fallback alone.
A follow-up `TheoremsContinueStep24BoolTrace` in the same workspace takes
twelve additional deterministic CEK steps and exposes the next top-level
shape as `isSuccessful (match 9774, CekMachine.ifBoundOtherwiseError ...
with ...)`; the `UnMapData` calls remain embedded below the selected
native-asset/value-map branch. The runner now has guarded concrete CEK
environment lookup reducers for direct `ifBoundOtherwiseError` calls and
the generated `.match_1` split, but the patched throwaway replay in
`/private/tmp/cabol-bank10-ifbound-patch-test` still rebuilt through
`Spec`, prep-CEK `Prepared`, and `Obligations` before
`CabolBlaster.TheoremsContinueStep24BoolBlaster` timed out at 240s. A
follow-up matcher-reducer `only-optimize` trace in
`/private/tmp/cabol-ifbound-match-patch-test` also timed out at 240s after
`Spec`, prep-CEK `Prepared`, and `Obligations`, with no trace artifact.
Keep those reducers as reusable support and keep Bank-10 on the
branch-local value-map handoff.
A later current-head baseline in
`/tmp/cabol-bank10-direct-continuation-head-20260717/bank-10-transfer.blaster`
rebuilt generated source, patched dependencies, `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after 420s. The follow-up state-argument reducer
for `cabolOptimizeSuccessState?` compiled in
`/tmp/cabol-bank10-success-runsteps-statearg-compile-20260717`, and the
matching theorem replay in
`/tmp/cabol-bank10-success-runsteps-statearg-theorem-20260717/bank-10-transfer.blaster`
again rebuilt through `Spec`, prep-CEK `Prepared`, and `Obligations`
before timing out in `CabolBlaster.Theorems` after 420s. Keep this as
reusable `isSuccessful` state-argument simplification support; the next
useful Bank-10 probe is still below the selected native-asset/value-map
continuation.
A later beta-reduced `runSteps.match_1` patch compiled in
`/tmp/cabol-bank10-runsteps-match-beta-compile-20260717`, but the
matching theorem replay in
`/tmp/cabol-bank10-runsteps-match-beta-theorem-20260717/bank-10-transfer.blaster`
again rebuilt through `Spec`, prep-CEK `Prepared`, and `Obligations`
before timing out in `CabolBlaster.Theorems` after 420s. CTF-09 remains
`Valid` with the focused legacy list-case gate, so the support is not a
CTF-profile regression.
A follow-up instrumentation scratch in
`/tmp/cabol-bank10-thunk-probe-20260717/bank-10-transfer.blaster` added
probe logging around the existing HeadList known-data, term-level
`UnMapData`, second-field value-map, and `cabolEvalKnownTermValue?`
branches. The manual `CabolBlaster.TheoremsTermUnMapTrace` rebuilt but
emitted no probe lines because it uses explicit theorem unfolding rather
than Blaster optimizer traversal. The instrumented
`CabolBlaster.TheoremsContinueStep12BoolBlaster` proof copy reached
prep-CEK `Prepared`, then timed out under 240s
(`/tmp/cabol-bank10-thunk-probe-step12-blaster-240-20260717.log`,
`exit=124`) with no probe lines and no `.olean`. Keep the next Bank-10
pass on exposing or materializing the higher-order value-map thunk
earlier, before the existing term-level `UnMapData` recognizers would
need to fire.
A fresh current-run scratch in
`/tmp/cabol-bank10-current-materializer-20260717/bank-10-transfer.blaster`
tested that path against the current runner. Adding a throwaway
string-name fallback to pure `cabolLookupVar?` plus a
`cabolTermUnMapDataList?` probe did not reach the Step12 automated proof
path: `CabolBlaster.TheoremsContinueStep12BoolBlaster` timed out under
240s with no probe lines and no `.olean`. A current Step42 trace built,
had zero `UnMapData` anchors, and stopped at one `isSuccessful` goal
headed by `match 9758, CekMachine.ifBoundOtherwiseError ... "dbi_1" with
...`; the matching Step42 proof copy also timed out under 240s. Keep the
next Bank-10 pass on the CEK continuation below Step42, not on the pure
lookup fallback or a standalone term-level materializer. Step54 and
Step66 follow-up traces in the same workspace refine that boundary:
Step54 still stops under `ifBoundOtherwiseError` after the concrete
`SndPair (UnConstrData (HeadList ...))` projection, while Step66 with an
explicit `simp [CekMachine.ifBoundOtherwiseError]` plus twelve more CEK
unfolds reaches a deeper builtin-frame stack ending in `EqualsData` and
`LeftApplicationToTerm (Var "dbi_8")`. The Step66 blaster proof copy
still times out under 240s, so target repeated
`ifBoundOtherwiseError` / `runSteps.match_1` reduction through builtin
frames before attempting another full Bank-10 theorem replay. A
scratch generated-Blaster bounded-loop helper that composed
`runSteps.match_1`, direct `runSteps`, and `ifBoundOtherwiseError`
state-head reductions at 24-step and 48-step bounds compiled, but both
Step66 proof-copy replays still timed out under 240s with no `.olean`.
Do not productize that generic loop without a new trace showing it
actually moves Bank-10; focus instead below the `EqualsData` /
`LeftApplicationToTerm (Var "dbi_8")` builtin-frame continuation. A
separate branch-local `UnMapData (HeadList (TailList x))` helper,
guarded by concrete second-field `Data.Map` recognition and wired only
through `cabolBoundedValueOfAssetElse?`, compiled in the preserved
Bank-10 value-map bridge workspace, but the Step12 proof copy still
timed out under 360s after `Prepared` / `Obligations`. Do not promote
that branch-local value-map thunk helper as closure; keep Bank-10 on the
deeper Step42/Step66 builtin-frame continuation. Two follow-up
generated-only Step66 probes in the same current-run workspace also
failed to close that boundary. A direct `ifBoundOtherwiseError`
success-state reducer compiled
(`/tmp/cabol-bank10-step66-direct-ifbound-opt-20260717.log`, `exit=0`),
but `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` still timed
out under 300s with no `.olean`
(`/tmp/cabol-bank10-step66-direct-ifbound-blaster-300-20260717.log`,
`exit=124`). A narrower `Data` equality-map / `EqualsData` operand
rewrite compiled (`/tmp/cabol-bank10-step66-dataeq-opt-20260717.log`,
`exit=0`), but the same Step66 proof copy timed out under 300s with no
`.olean` (`/tmp/cabol-bank10-step66-dataeq-blaster-300-20260717.log`,
`exit=124`). Do not promote either helper as closure unless a future
trace shows the final `EqualsData` / `LeftApplicationToTerm`
continuation actually reduces. A later generated-only
`cabolWhnfDispatchValue` probe normalized
`VCon (Const.Data (IsData.toData ...))` through `cabolKnownToData?` in
`/tmp/cabol-bank10-step66-return-bridge-20260717/bank-10-transfer.blaster`.
The patched optimizer rebuilt, and the Step66 trace target still built,
but `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` again timed
out under 300s with no `.olean`
(`/tmp/cabol-bank10-step66-return-bridge-blaster-300-20260717.log`,
`exit=124`). The trace retained the same `ifBoundOtherwiseError`
builtin-frame boundary, so do not productize value-dispatch
`KnownToData` normalization as Bank-10 closure.
A 2026-07-18 Step78 scratch in
`/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` moved the
boundary past the `ifBoundOtherwiseError` wrapper to the concrete
partial-list head bridge. The first trace is an option-wrapped
`BuiltinFunctions.List.headList` over a three-input `ConstDataList`
followed by the fixed `State.Return` builtin-frame prefix ending in
`EqualsData` / `LeftApplicationToTerm (Var "dbi_8")`
(`/tmp/cabol-bank10-step78-trace-240-20260718.log`). Theorem-local
list/`tryCatchSome`/`Except` simplification collapses that wrapper to
`match 9733, State.Return ... with ...`
(`/tmp/cabol-bank10-step78-except-pure-full-simp-trace-240-20260718.log`),
but extra CEK unfolds and post-collapse `simp [step, evalBuiltin,
evaluateBuiltinFunction]` still leave the same `State.Return` prefix
(`/tmp/cabol-bank10-step78-after-option-postsimp-trace-240-20260718.log`).
Do not spend the next Bank-10 pass on standalone theorem-local option
simplification, larger run-step reducer limits, or a one-off exact-stack
lemma. The guarded partial-builtin option normalizer is now productized
as reusable runner support and compile-smoked; a fresh Bank-10 optimize
replay builds under it, but warmed `CabolBlaster.Theorems` still times
out after 1200s. The next useful patch must pair it with a branch-local
CEK/value-map scanner and a trace that actually moves past the
`EqualsData` / `dbi_8` value-map continuation.

## Future target design notes

The planned target-aware language work is tracked in
`MIDNIGHT_ZKIR_TARGET_DESIGN.md` and `PROPERTY_TESTING_DESIGN.md`.
The authoritative step-by-step remaining-work checklists live in
`MIDNIGHT_ZKIR_TARGET_DESIGN.md` under "Remaining Work To Full
Midnight/ZKIR" and in `PROPERTY_TESTING_DESIGN.md` under "Remaining
Implementation Checklist"; this roadmap intentionally points to those
checklists instead of duplicating them. Each document now has an
"Authoritative Open TODO At HEAD" table for the precise remaining work,
an "Open-Only Step-by-Step TODO" for the filtered remaining-work
context, an "Open Work Packets From HEAD" list for the exact
dependency-ordered commit sequence, "Recommended Next Slices From HEAD",
an "Immediate Atomic Work Queue", and an execution board that preserve
the closed/open status of the whole plan. Use the authoritative open
TODO tables to choose the next slice, the open work packets to understand
the acceptance evidence, the atomic queues to keep review scope small,
and the longer phase sections as the full specification.
Those documents record the breaking decision to require
`COMPILER-TARGET`, use `CARDANO-UPLC-V3` for the current Cardano backend
and `MIDNIGHT-ZKIR-V1` for the planned Midnight path, treat
`PERSISTENT-HASH` as a COBOL-85 style intrinsic `FUNCTION` rather than
`CALL "PERSISTENT-HASH"`, require witness host reads to use explicit
`CALL ... RETURNING target` rather than implicit-output `USING`, use
`MOVE source TO target WITH DISCLOSURE`
as the canonical ledger disclosure write with `DISCLOSE source TO
target` as an accepted alias, reject the reversed draft form `DISCLOSE
target FROM source`, keep `OCTET-VECTOR LENGTH N` as exact byte-vector
sugar for `PIC X(N) USAGE IS OCTET-VECTOR`, keep `ZK-FIELD-ELEMENT` and
`USAGE IS ZK-FIELD-ELEMENT` as field scalar sugar for
`PIC 9(78) USAGE IS COMPUTATIONAL-X`, explicitly reject the false rule
that maps `OCTET-VECTOR LENGTH N` to `PIC 9(78)`, reject mixed
byte-vector / field-element declarations until explicit bytes-to-field
conversion semantics exist, treat `COMPUTATIONAL-X` as scalar-field
arithmetic storage rather than a generic private-ZK marker, preserve the
canonical `(PIC shape, USAGE
interpretation, semantic domain)` triple through generation and
diagnostics, and reject overwide fixed-width inputs with local ZK
circuit generation diagnostics before proof construction. These local
diagnostics validate the original supplied adapter payload by lowered
ABI byte width, so an oversized `PIC X(N)` entry argument is not first
trimmed into a source-level COBOL `MOVE`; non-ASCII strings are judged
by encoded byte length, not character count. This happens
instead of preserving classic COBOL truncation or reporting those
adapter failures as on-chain rejections; property examples use
phase-qualified local assertions such as:
`EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`.
`PLUTUS-UPLC-V3` is not a
target alias: UPLC already names the Plutus core artifact, while
`CARDANO-UPLC-V3` names the host ledger semantics. The current Midnight
backend selection is explicit: `--midnight-backend` accepts
`compact-managed-zkir`, `experimental-direct-handoff`, and gated
`official-direct-zkir`. Official-direct remains fail-closed by default,
but the first verified pure-hash path, first verified scalar read-only
ledger return path, first verified byte-vector read-only ledger return
path, first verified simple scalar and exact `Bytes<32>` disclosed
ledger-write paths, and first verified qualified group-leaf ledger
return path, plus pure `EXIT-CIRCUIT` / bare `GOBACK` unit-completion
paths can now promote after official text/map validation, delegated
proof artifact generation, replay input validation, verifier success,
and verified proof-runner contract metadata all succeed. Duplicate
read-only ledger leaves under different groups now require their
group-qualified compact `ledgerSnapshots` names; unqualified/bare source
replay rows are local `input-adapter` failures. The selected
Midnight
external contract line is now machine-readable: CABOL keeps stable
`ledger-v8` / `@midnight-ntwrk/ledger-v8` 8.0.3 / `midnight-zkir` 2.1.0
for `MIDNIGHT-ZKIR-V1`, records ledger-v9 / ZKIR 2.2.0 as
observed-not-selected pre-release evidence, and exposes that decision in
official text, manifests, proof indexes, proof-tool/proof-runner
lifecycle reports, backend readiness, and standalone replay artifacts.
That decision now also records the selected serializer/proof-tool binary
name (`zkir`) and selected proof-runner binary name
(`midnight-proof-runner`). It also includes structured
`selectedContractEvidence` rows for the selected ledger package,
serializer, proof-tool, and proof-runner contracts, plus an
`observedNotSelectedEvidence` row for the ledger-v9 / ZKIR 2.2
pre-release line. The selected rows intentionally keep
`publicExecutionEvidenceStatus:
pending-audited-real-tool-contract`; they are synchronized pin-contract
evidence, not audited real-runner proof. The ledger package,
serializer, and proof-tool rows are `public-source-backed`; the
proof-runner row remains explicitly
`public-runner-contract-evidence-unavailable`,
`not-release-eligible-without-audited-runner-evidence`, and
`test-harness-only`. Generated replay artifacts now also mark those
selected-evidence fields stable for property replay, and the generated
replay-property helper asserts the row contract for every replay
artifact it checks. CLI summaries and LSP Midnight previews now expose
artifact-navigation paths for the selected external contract decision,
selected evidence rows, and proof-runner evidence row under
`officialDirectBackendReadiness.externalContractDecision`.
Verified serializer, proof-tool, and proof-runner pins must now match the
selected stable contract name/version and exact source URI/ref/digest
before they can be trusted; they also must match the selected binary name
and bind validation/proof/replay command templates to the declared
binary. Serializer command/library pins additionally match the selected
crate name/version, IrSource format, and instruction-set version. The
three library-interface pin kinds now have direct focused validation
coverage. Pinning alone still cannot promote official success. Map-shaped
ledger snapshot
replay validation now
exists at the ABI boundary through `mapBoundary` and `value.mapEntries`,
including recursive key/value checks, wrong-domain component rejection,
short fixed-byte component rejection, bad integer/Field range rejection,
and duplicate-key rejection. The generated invalid replay writer now
persists those map-boundary component failures as standalone replay files:
at `--count 56`, the invalid replay directory contains 122 files,
including 20 generated map-boundary key/value failure artifacts, the
fourteen canonical map lookup fail-closed fixture classes, plus the eight
generated map-proof-output schema/event/key/value artifacts, that
`generated-model-invalid-replay-file` can exact-check without rerunning
the generator. The
generated replay-schema property also now derives and validates
structured disclosed map assignment, `ADD`, and `SUBTRACT`
`mapLedgerWrites` proof-output rows from `proofPlan.localProofOutputs`
against the standalone `proofRunnerOutputContract` across declared
`BYTESTRING`, `INTEGER`, and `DATA` key/value boundary families. Those
rows are now typed `Generated_model.map_write_proof_output_case` fixtures
with stable model IDs, operation/read-modify policy, key/value domains,
payload shapes, and redaction policy; this covers the proof-output row
contract, declared payload shape, and read-modify metadata, including
old-value/evidence status and the required lookup/membership evidence
list, not map output semantic promotion. Valid read-only map lookup replay
evidence now also has an
adapter-complete status for clean matched evidence, and the official
IrSource candidate records a selected-value membership hash assertion
against the staged selected-value, selected-entry, and membership proof
witnesses. This remains proof-boundary evidence only:
`membershipProofBound` and `selectedValueMembershipBindingBound` stay
false until MZK-K pins and lowers the official map root/path membership
semantics. Production `cabol replay` exact checks now preserve the same
boundary for generated map lookup fail-closed replay files by requiring
incomplete read-only evidence status and rejecting any adapter-complete
status. Generated properties now also pin the clean structured-blocked
`LEDGER-MAP-LOOKUP.lookup_balance` path across direct plan, encoder
input, replay evidence, and official IrSource evidence: `rawZkirEmitted`
and `officialZkir` remain false, and promoted/release-ready statuses are
rejected until real map proof semantics land. The staged
witness callback path now
accepts `wire.host-call` in
official-text candidates when the callback returns into
`WITNESS-STORAGE`, binds that return as a private proof input rather
than a public declaration. The first proof-boundary witness fixture now
promotes through verified official-direct replay:
`GET-LOCAL-WITNESS` -> `FUNCTION PERSISTENT-HASH` -> disclosed
`AUTHOR-PUBLIC-KEY`, with the witness replay row validated in
`proof-setup` and private IrSource chunks kept out of public input
declarations. Runtime-only witness callbacks still remain
`impure-witness-runtime`; witness callbacks that merely coexist with a
proof boundary but do not reach a supported ledger-output,
return-output, or guard-assertion boundary now remain blocked by
`witness-private-input-not-connected-to-supported-proof-boundary`.
The real bulletin-board witness flow is now staged at the IrSource
candidate layer for both entry points: `post_message` has a ready v2
IrSource JSON sidecar, private witness chunks for `SECRET-KEY`, a guard
`assert` for `BB-POST-001`, and typed ledger outputs for status, message,
and author key; `clear_message` has a ready v2 IrSource JSON sidecar with
private witness chunks, `persistent_hash`, vacancy and authorization
guard assertions, and typed reset outputs. The authorization guard is a
supported private proof boundary, not a public disclosure of the witness
hash. Focused verified official-direct replay now covers both entry
points. Single-circuit `post_message` and `clear_message` replays still
remain fail-closed for the whole contract under
`all-proof-circuits-require-verified-replay-v1`: the manifest/replay
artifact reports canonical ABI circuit names after normalized replay-name
matching, one covered and one missing proof circuit,
`proofRunnerReplayCoverageStatus: incomplete-proof-circuit-coverage`,
`officialSuccessGateStatus:
blocked-incomplete-proof-circuit-replay-coverage`, and machine outcome
`success-trusted-incomplete-replay-coverage` with `officialZkir: false`.
The generated-property harness now owns that incomplete-coverage source
shape: its typed model and positive renderer emit the full two-entry
`PRIVACY-BULLETIN-BOARD`, and the replay-schema property compiles the
rendered generated source while still supplying only the single
`post_message` replay input.
The same generated source is now also used by the generated
`verified-bulletin-bundle-success` replay-schema scenario, which expands
both `post_message` and `clear_message` bundle members, verifies complete
proof-circuit coverage, digest-binds proof/verifier output arrays,
promotes under verified fake official pins, and records release-ineligible
official-direct self-reference comparison evidence.
The generated replay-schema matrix also now owns the qualified
`READ-ONLY-LEDGER-GROUP-LEAF` source shape: it renders grouped
`LEDGER-STORAGE`, returns `ACCOUNT-NONCE OF ACCOUNT-STATE`, replays the
compact leaf `account_nonce`, and asserts the proof-runner input contract
preserves `sourceName: ACCOUNT-NONCE` plus
`groupPath: [ACCOUNT-STATE]`.
The stable scalar and byte-vector read-only ledger replay cases are now
typed `Generated_model.scenario` records as well: `verified-ledger-success`
and `ledger-snapshot-overflow` belong to `READ-ONLY-LEDGER-DIRECT`,
`verified-ledger-bytes-success` and `ledger-bytes-short-snapshot` belong to
`READ-ONLY-LEDGER-BYTES`, and
`verified-ledger-group-leaf-success` belongs to the grouped ledger model.
The scalar overflow scenario uses a decimal-text integer model value so the
generator can describe `18446744073709551616` without forcing it through the
host OCaml `int`; proof-runner replay rows for those five cases are now
constructed from the typed scenario inputs plus the ABI row contract, not a
scenario-name payload table.
The exact `Bytes<32>` identity entry-argument success/short-input pair,
the exact `Bytes<5>` identity entry-argument success, the `Uint<64>`
identity entry-argument success/negative/overflow trio, the
scalar Field identity success/over-modulus/wrong-domain trio, and the
Boolean identity true/false/wrong-domain trio now follow the same
model-owned replay path: scenario inputs carry payload values and expected
local phases, while `inputAdapterContract` remains the source of row names,
sections, compact types, and boundary kinds.
Pure-hash replay payloads now follow that path too: `successful-replay`,
`verified-success`, and `overwide-public-input` source `passing_secret`
from typed `Generated_model.scenario.inputs`; malformed proof-output,
verifier-output, verifier-reject, and contract-reject runner mutation
cases reuse the generated `verified-success` payload while their mutated
runner behavior remains harness-owned.
The already-promoted straight-line runtime `STRING`/`UNSTRING` delimiter
and bounded pointer successes now use the same model-owned path for their
public delimiter, source, and pointer payloads, instead of relying on a
scenario-name replay payload table.
The source-level fixed-byte public-entry successes now use that path too:
concat (`part_a`, `part_b`), exact length/slice (`source_value`),
indexed read (`source_bytes`, `input_idx`), `INSPECT ... REPLACING`
(`passing_text`, `search_byte`, `replacement_byte`), and
`INSPECT ... TALLYING` (`passing_text`, `needle`) all source replay
payloads from `Generated_model.scenario.inputs` while the lowered ABI
continues to own row names, sections, compact types, and boundary kinds.
The disclosed scalar, exact byte-vector, and scalar Field ledger-write
successes now follow the same model-owned replay path: `passing_value`
(`7`), `passing_key` (`000102...1f`), and `passing_field` (`42`) are typed
scenario inputs, while `inputAdapterContract` still owns the entry rows
and `proofPlan.localProofOutputs` still owns ledger-write output rows.
Normal generated replay-schema input rows are now emitted from the
lowered `contract.midnight-abi.json` / `inputAdapterContract` rows for
the current matrix, including entry arguments, ledger snapshots, witness
returns, grouped ledger leaves, and bulletin-board bundle members. The
zero-input constant/unit replay scenarios now carry `inputs = []` in
typed `Generated_model.scenario` records for fixed-byte, Boolean, Field,
folded `Uint<64>` arithmetic, `EXIT-CIRCUIT`, and bare `GOBACK`
successes, and the bulletin-board incomplete/bundle replay rows now
source their post/clear entry, ledger, and witness values from typed
section-level `Generated_model.scenario` records. The remaining
harness-owned replay payloads are malformed top-level/section replay
files;
malformed proof/verifier/contract runner mutations reuse a valid
generated payload. Generated
entry-argument replay validation now also covers an exact `Bytes<32>`
identity short input plus `Uint<64>` negative and overflow identity inputs,
all failing in the local input adapter before proof-runner invocation. The
same generated matrix now owns the witness-hash disclosure replay pair as
typed scenarios: the 32-byte `get_local_witness` success payload and the
short `get_local_witness` proof-setup failure are private
`Generated_model.scenario` inputs rendered through the ABI witness-return
row while keeping payloads redacted. The
Cardano source-syntax seed layer now also exists as
`generated-source-syntax-models`, with typed cases for datum-replacement
assertions, selected reference-input asset filters, theorem
arithmetic/grouping, map lookup/iteration, and constr matching checked
through parser, validator, and AST-constructor assertions. This does not
yet close the negative/shrinking/replay part of the Cardano syntax
property matrix. The
remaining
PBT-H work is richer ABI/proof-plan value generation, broader map
scenario generation beyond the current assignment/add/subtract key/value
family preflight, exact generated scenario/model/ABI/artifact replay
beyond `cabol replay` source diagnostics and current map-evidence
input-adapter families, and shrink integration; current
positive proof-runner outputs already derive return/ledger-write rows from
`proofPlan.localProofOutputs` and assert against
`proofRunnerOutputContract`.
A versioned `cabol-midnight-replay-input-bundle` wrapper now provides the
supported multi-circuit evidence model for this contract: CABOL expands
the bundle to per-circuit v1 replay inputs, invokes the proof runner for
both proof-required circuits, validates both proof/verifier outputs,
records complete coverage, digest-binds the output arrays, and promotes
the bulletin fixture to `officialZkir: true` under verified
serializer/proof-tool/proof-runner pins. CABOL now records an explicit
`officialDirectComparisonGate` from `contract.direct-zkir-comparison.json`
and the compile/batch/watch path accepts
`--midnight-managed-reference-root DIR` to read separate managed proof
references for direct comparison; external roots are classified before
local toolchain status so they cannot inherit fake Compact or
official-direct self-reference provenance. The bulletin comparison
fixtures cover two proof-circuit byte matches under controlled references. The direct
comparison artifact and manifest summary also now expose
machine-classified comparison diagnostics for missing managed references,
byte mismatches, direct readiness blockers, digest/source-reference
integrity blockers, and skipped ineligible circuits, with
`phase: "comparison"` and stable `MIDNIGHT-COMPARISON-*` codes.
The same MZK-N schema now reaches `diagnostics.json` for non-info
compiler/lowerer diagnostics and proof-runner replay input validation
for local `input-adapter` / `proof-setup` failures, with phase/code,
target/backend, location, redaction, and human-message fields kept
machine-readable while replay payloads remain redacted. Standalone
proof-runner replay artifacts now also expose row-shaped
`machineDiagnostics` for proof-generation, proof-output, verification,
observed contract-reject, verifier-reject, replay-coverage, and blocked
tool/artifact states, without changing the existing `machineStatus`
shape. Observed contract rejection is reported as
`proof-runner-contract-rejected` with `phase: "contract-reject"`,
stable `MIDNIGHT-CONTRACT-REJECT` code, the authored
`contractRejectCode`, and explicit `observedFailure: true`, keeping it
separate from verifier rejection and static declared rejection points.
Replay compiles now reuse the same-compile proof-runner preflight version
probe when the command and version argument are unchanged, and the
proof-runner contract / standalone replay artifact expose
`versionProbeReuseStatus` plus `versionProbeReused` so cached replay
execution is machine-visible.
The manifest and proof index now also carry an additive
`officialDirectProofRunnerMachine` summary with the proof-runner replay
artifact name, `machineStatus`, `machineDiagnostics`, and
`machineDiagnosticCount`, reusing the replay artifact classification
without changing the redacted `officialDirectProofRunner` object or the
stale-artifact-only meaning of `officialDirectProofArtifacts`. Production
`cabol replay` now exact-checks generated proof-runner wrapper files
against those embedded manifest/proof-index machine projections and
rejects tampered projections; it also recomputes generated invalid replay
`replayPayload` SHA-256 digests before accepting replay files, and exact
source replay now covers parser, frontend-validation, and lowerer replay
kinds for generated invalid `payloadKind: "source"` artifacts. It also
exact-checks generated map-evidence invalid artifacts by rebuilding the
canonical `LEDGER-MAP-LOOKUP` ABI/replay input and rerunning the adapter:
`payloadKind: "map-abi-contract"` ABI contract mutations,
`payloadKind: "map-proof-spoof"` forbidden proof-semantic replay
fields/sections, and `payloadKind: "map-lookup-fail-closed"`
membership-miss, omitted selected-key-row, missing selected-key boundary,
missing map boundary, missing-snapshot, duplicate-normalized-key, missing
selected-value boundary, selected-value boundary mismatch,
selected-value wrong-domain, selected-entry material mismatch, selected
key unfingerprintable, missing map value, and malformed membership proof
contract fixtures.
It now also exact-checks generated direct-comparison wrapper files against the
embedded raw comparison artifact and
`manifest.directZkirComparisonStatus`, rejecting tampered manifest
projections before accepting replay files. Those checks also bind the
wrapper scenario name to the raw comparison state/result contract and
exact-check the top-level `manifest.officialDirectComparisonGate`. Raw
`contract.direct-zkir-comparison.json` artifacts from the generated
direct-comparison scenario matrix now also report `exactReplay: true`
when they match exactly one known scenario contract. Raw
`contract.midnight-proof-runner-replay.json` artifacts from the generated
proof-runner matrix now likewise report `exactReplay: true` when they
pass raw self-consistency checks and, for generated raw files, carry a
`propertyReplay.scenario` marker that matches the known scenario
expectation. Legacy raw artifacts without that marker still fall back to
shape-only matching and can remain generic when redaction leaves
duplicate shapes. Raw proof-runner replay validation now rejects
contradictory wrapper/raw scenario markers and contradictory top-level
versus `machineStatus` success, gate, and promotion fields. The current
sixty-two-scenario proof-runner replay-file pass has 124 supported
wrapper/raw files, 124 exact replays, and zero generic replay entries,
with raw exact recognition covering generated
`INSPECT ... TALLYING`, straight-line runtime `STRING` / `UNSTRING`
delimiter and pointer contracts, and
`PURE-GUARDED-UINT-INCREMENT-OFFICIAL` /
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL`, plus
`BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL` and
`MAP-LEDGER-WRITE`.
The CLI now exposes an opt-in `--midnight-summary-json` surface for
`cabol compile`, `cabol batch`, and watch-triggered batch commands. The
summary is derived from the canonical manifest, prints to stdout, keeps
diagnostics/warnings on stderr, records sha256 artifact status rows, and
names the manifest/proof-index/ABI/replay artifacts plus the
`officialDirectProofRunnerMachine` machine-status/diagnostics/count JSON
paths. Cardano targets reject the flag with a target-specific diagnostic,
so the Midnight-only summary cannot be accidentally confused with UPLC
output. Manifest and proof-index outputs now also include
`proofFileDiscovery`, a role-indexed path map for Compact-managed proof
files, official-direct proof files, stale-artifact metadata, and
proof-runner replay/machine-summary paths; the CLI summary forwards it,
and LSP previews expose a no-write planned-path version. LSP previews
also now expose an exact-name `officialDirectProofArtifacts` preview
projection with planned per-circuit artifact rows, explicit no-write /
no-scan / no-tool statuses, and empty machine diagnostics. Manifest,
proof-index, CLI summary, and LSP preview surfaces now also expose
`artifactStalenessSummary`, distinguishing Compact-managed potential
stale artifacts, digest-bound candidate direct stale artifacts, and
official-direct lifecycle stale artifacts. Remaining workflow work is now
narrower: remaining stale-artifact lifecycle variants, additional
official-workflow LSP projections as external contracts become pinned or
discoverable, human-readable CLI summaries if needed, and strict
target/backend gating for the final official path. Manifest/proof-index
`officialDirectText` summaries, the opt-in CLI summary, and LSP previews
now also expose `mapLookupEvidenceLoweringSummary`, so tooling can see
map lookup candidate blockers and bound/unbound proof flags without
opening full official-text sidecars or raw replay payloads. LSP previews
now also expose CLI-parity `artifactNavigation` and preview-only
`artifactStatus` rows for the same top-level artifact keys, preserving
explicit no-filesystem/no-toolchain status while giving editor clients
the same path vocabulary as `--midnight-summary-json`.
Path-suffixed proof-tool/proof-runner failures are normalized to stable
code values, with the full failure retained in raw failure lists and
diagnostic locations.
Contract-interface artifacts now machine-classify declared
`REJECT-TRANSACTION CODE ...` branches in the standalone ABI, manifest,
and proof index, preserving legacy rejection rows while adding stable
`MIDNIGHT-CONTRACT-REJECT` code, authored `contractRejectCode`,
source/artifact/circuit metadata, public redaction status, and explicit
declared-not-observed markers.
LSP Midnight previews now project the same current machine rows and
artifact-navigation metadata through `midnightPreviewSummary`, including
backend readiness, preview sidecar counts, diagnostics and comparison
machine diagnostic counts, proof-artifact/replay artifact names, and an
explicit no-filesystem/no-official-toolchain preview status. The
proof-runner replay preview block also carries a preview-only
`officialDirectProofRunnerMachine` object with not-run machine status and
empty diagnostics, plus pointers to the future filesystem
`officialDirectProofRunnerMachine` field, the manifest and proof-index
artifacts that contain it, and the exact machine-status,
machine-diagnostics, and machine-diagnostic-count JSON paths.
Manifest and proof-index `officialDirectProofArtifacts` summaries now
also machine-classify stale official proof/source-map artifacts with an
`artifact-lifecycle` phase, stable stale-artifact codes, public artifact
locations, and redacted/public-only metadata.
Serializer,
proof-tool, and proof-runner pin validators now also reject official
command/library pins that do not declare the selected binary names or the
same `mock-compile`, `compile`, and `prove-and-verify` placeholders,
subcommands, trusted input suffixes, and generated output suffixes that
CABOL's external invocation contracts use; proof-tool/proof-runner
version probes must name the declared binary and use `--version`.
Runtime fixtures now assert those invalid pins do not reach version
probes or external invocation. Selected
contract-name and contract-version mismatches now have the same
fail-closed runtime coverage independently for serializer, proof-tool,
and proof-runner pins. Witness-controlled source `IF`, `EVALUATE`, and
`EVALUATE MATCHING` branches now also propagate taint to non-ledger
local assignment targets before later public display/return checks.
Remaining MZK-M work is to replace that
controlled evidence with audited real Compact/direct comparison evidence
and public runner/tool compatibility beyond the fake verified harness.
MZK-J.1 replay/proof-output schema hardening now also records redacted
payload-shape metadata for scalar values, `valueRef`, `vectorElements`,
`mapEntries`, proof-output return values, scalar ledger writes, and map
ledger-write key/value payloads. Ambiguous `valueRef`+value and
multi-kind payloads keep the existing fail-closed diagnostic codes, while
the emitted `payloadShape` / `payloadShapeStatus` / `payloadValueFields`
metadata does not expose raw witness bytes, map keys, or proof-output
values. Proof-output contracts can now request SHA-256 semantic digest
equality for return values, scalar ledger writes, and map write
key/value payloads, with redacted match-status metadata and fail-closed
algorithm/mismatch codes; the normalized fingerprint path now recurses
through validated `vectorElements` and `mapEntries`, so vector-valued map
proof-output keys are digest-redacted and duplicate-checked instead of
unfingerprintable. Stable proof-runner replay artifact file-status rows
plus `artifactDigests` / `digestBinding` now use SHA-256 for replay
inputs, source proof artifacts, trusted proof artifacts, proof outputs,
and verification outputs. Proof and verifier output parsing now fail
parsed non-object JSON under dedicated phase-specific machine codes
instead of reporting incidental missing circuit, return, or verifier
fields. Verified runner success now promotes only when replay, proof, and
verification digest binding is complete; incomplete binding records
`blocked-incomplete-digest-binding` and keeps official output disabled.
Remaining MZK-J work is broader real-runner semantic formats and final
compatibility binding to the real runner format.
Static `LENGTH OF` over public `LINKAGE OCCURS` vectors and static
`Vector<Bytes<N>>.includes(Bytes<N>)` membership are now in the verified
official-direct success subset: the direct payload records
`receiverVectorElementType` and `receiverVectorLength`; official IrSource
emits the declared length as a `Uint<64>` constant without scalarizing the
vector argument; membership scalarizes vector and needle chunks into a
Boolean `includes-call-output`; membership authorization branches with
one return arm and one `REJECT-TRANSACTION CODE ...` arm lower to an
official assertion plus the surviving return output; and replay
validation checks `value.vectorElements` against `occursCount` and
recursive element boundaries before runner invocation. Static
`Vector<Bytes<N>>[Uint<64>]` indexed reads are also in the verified
official-direct success subset: the vector is scalarized into repeated
fixed-byte chunks, CABOL's one-based source index is range-asserted and
adapted only for compiler-generated `(index - 1)` reads, element
selection lowers to field-wise equality plus `cond_select` muxes, and
replay validation checks both the vector boundary and `Uint<64>` index
range before runner invocation. Negative index replay rows fail with a
stable input-adapter range code and never invoke the proof runner. Fixed
`Bytes<N>[Uint<64>]` indexed reads now also promote for public one-byte
reads by byte-splitting the fixed bytes receiver, range-asserting the
one-based source index, selecting with finite `test_eq` / `cond_select`,
and binding a `[1]` `index-access-output`. Straight static public
`Vector<Bytes<N>>`, `Vector<Uint<64>>`, `Vector<Field>`, and
source-level `PIC BOOLEAN` `Vector<Boolean>` returns are now also
promoted for direct return shapes by carrying the returned declaration's
`OCCURS` count through the ABI/proof-output return boundary and
validating redacted `vectorElements` proof output rows. Static public
`Vector<Uint<64>>`, `Vector<Field>`, and source-level `PIC BOOLEAN`
`Vector<Boolean>` membership and indexed reads also promote using their
respective 8-byte integer, 32-byte Field, or one-bit Boolean scalarized
layouts. `PIC BOOLEAN` is the source spelling; explicit `USAGE` clauses
on it fail with `MIDNIGHT-TYPE-006`, and Cardano validation rejects the
spelling with `TARGET018`. Data vectors, nested vectors, private/dynamic
vector construction, branch returns whose static counts do not agree,
and general scalarization remain open. A
packed public-input byte-split path for static fixed-byte slices is also
promoted for the one-byte and first multi-byte cases:
`SLICE-BYTES(1, 1, SOURCE-VALUE)` emits `[1]`, and
`SLICE-BYTES(2, 2, SOURCE-VALUE)` over fixed `Bytes<5>` emits a split
`[1, 1]` `Bytes<2>` output. Public fixed-byte concat is also promoted
for byte-split-only layouts such as `Bytes<2> + Bytes<3> -> Bytes<5>`
carried as `[1, 1, 1, 1, 1]`; local/literal fixed-byte concat now
promotes only for all-constant folds such as `"AB" || "CDE" ->
"ABCDE"`. Source-level padded fixed-byte literals such as
`pad(2, "AB")` now have verified official-direct promotion evidence and
the official IrSource writer rejects divergent `literalWidth` metadata.
The checked-copy identity subset now has promoted evidence for exact
fixed bytes, `Uint<64>`, Boolean, and scalar
`ZK-FIELD-ELEMENT` / `COMPUTATIONAL-X`: `FUNCTION IDENTITY(TRUE)`
lowers to `identity<Boolean>`, emits a one-field checked copy, and
promotes through verified replay; source-level `ZK-FIELD-ELEMENT`
identity lowers to `identity<Field>`, emits a one-slot native Field
copy, validates decimal scalar Field replay under the pinned Compact v1
range, and promotes through verified replay. Synthetic public-Boolean
row coverage proves the same `[1]` copy shape for public Boolean inputs.
The same native one-slot Field layout now also supports the narrow
synthetic expression-level `Field` conditional shape, lowering each
branch through `cond_select`, promoting under verified replay, and
rejecting out-of-range scalar Field branch inputs locally before proof
generation. Parsed source-level public `ZK-FIELD-ELEMENT` branch
returns now share that layout for the narrow `IF FLAG` / immediate
`GOBACK RETURNING` shape, with true-branch and false-branch replay
promotion and out-of-range arm inputs rejected locally.
Straight source-level public `ZK-FIELD-ELEMENT` returns now also use
that layout for `GOBACK RETURNING SOURCE-FIELD`, with verified replay,
one native 32-byte public Field input, direct return output emission, and
local rejection of negative scalar Field replay inputs; source-level
IrSource coverage also includes the copy-only `MOVE SOURCE-FIELD TO
OUTPUT-FIELD` then return shape. Source-level public Field
return/reject authorization branches now promote for the narrow
`IF FLAG` shape with one immediate `GOBACK RETURNING SOURCE-FIELD` arm
and one immediate `REJECT-TRANSACTION CODE ...` arm; both branch
polarities lower to an authorization `assert` plus the surviving return
`output`, with local scalar Field replay range validation.
Working-storage native scalar Field constants and Field-targeted decimal
literal assignments now join the same native one-slot layout:
`ZK-FIELD-ELEMENT VALUE 42` emits a zero-input 32-byte constant, while
`MOVE 42 TO RESULT-FIELD` target-types the decimal row as `Field` and
emits a `field-literal-output`. Negative, malformed, or over-modulus
Field constants/literals fail closed before promotion.
Source-level `PIC BOOLEAN VALUE TRUE/FALSE` declaration initializers now
parse as Boolean operands, lower to zero-input one-bit Boolean constants
with `load_imm "01"` / `"00"`, and reject mismatched target types such
as `PIC 9 VALUE TRUE` or `PIC BOOLEAN VALUE 1` with
`MIDNIGHT-TYPE-002`. The generated-property harness now also carries the
source-level `PIC BOOLEAN VALUE TRUE` zero-input return as a typed
model, positive renderer/parser roundtrip, and verified replay-schema
scenario. It also now carries the source-level constant-only
`COMPUTE RESULT-VALUE = 1 + 2` `Uint<64>` return as a typed model,
positive renderer/parser/lowerer roundtrip, and verified replay-schema
scenario. It also owns the guard-pinned public
`COMPUTE NEXT-IDX = IDX + 1` shape guarded by `IDX < 1 OR IDX > 3`, with
typed `idx=2` replay and return `3`. The sibling guarded public
`COMPUTE PREV-IDX = IDX - 1` shape now has typed `idx=2` replay, return
`1`, positive renderer/parser/lowerer intent, replay-schema/replay-file
coverage, production raw exact replay recognition, and focused wide-range
blocker coverage. The same generated-property path now owns exact `Bytes<32>`,
`Uint<64>`, scalar Field, and Boolean `FUNCTION IDENTITY`
assignment-return models, positive renderer/parser/lowerer roundtrips,
ABI-derived public-input replay rows, typed scenario-owned success and
wrong-domain payloads, and verified replay-schema scenarios.
Runtime/nonconstant
`Uint<64>` arithmetic remains policy-blocked outside literal folds,
compiler-known counters, and the guard-pinned small public positive
literal-delta paths.
Invalid Midnight
replay-file generation now also has a
determinism guard: repeated same-seed generated runs compare replay
filenames and JSON bytes exactly. Positive Midnight proof-runner replay
generation now has a separate opt-in determinism guard:
`midnight-proof-runner-replay-determinism` reruns the replay-schema
matrix twice and compares normalized wrapper/raw JSON, redacting
generated temp paths, command/path fields, and path-derived digests
instead of claiming those artifact paths are already byte-stable.
Broader raw `USAGE DATA`, private, and disclosed identity flows remain
outside the promoted subset until their boundary semantics are explicit;
raw Data identity and return/ledger boundary paths now fail closed with
`official-irsource-data-identity-semantics-not-lowered` and
`official-irsource-data-boundary-semantics-not-lowered` rather than the
generic IrSource type or unbound-wire fallbacks.
Mixed constant/public fixed-byte concat now also promotes when public
runtime components are already byte-split and the remaining components
are compile-time fixed bytes, such as `"AB" || PART-B`.
Byte-split fixed-byte layouts now also propagate through copy-only local
chains before concat: `FUNCTION IDENTITY(PART-A)` plus `MOVE ... TO
LEFT-COPY` can preserve `[1, 1]` into `LEFT-COPY || PART-B` when every
downstream consumer is byte-split safe. Dynamic/private slices, true byte
packing, non-copy local packed concat, and broader non-public packed
concat remain open. The
source-level fixed-byte `INSPECT ... REPLACING ALL` replacement shape
with a public `PIC X(5)` input, one-byte public search/replacement
arguments, a local `WORKING-STORAGE` target, and `GOBACK RETURNING` the
mutated target now also promotes through verified official-direct replay.
The IrSource path keeps the input and return byte-split as
`[1, 1, 1, 1, 1]`, lowers the bounded replacement expression through
`test_eq`, `cond_select`, and `copy`, and records official binary/proof
artifacts. This is a narrow use-site local assignment path, not general
mutable value versioning; dynamic/private byte merges and runtime
merge/indexing shapes remain open. Straight-line source-level fixed-byte
`INSPECT ... TALLYING` over public bytes now promotes through official
IrSource by byte-splitting the public `PIC X(5)` input and lowering the
bounded local `Uint<64>` count with finite equality/select increments;
generic runtime arithmetic outside the guard-pinned small positive
literal-delta exceptions and dynamic-loop tallying remain blocked.
Dynamic-loop tallying keeps its dynamic source-shape blocker.
Straight-line fixed-width runtime `STRING`/`UNSTRING` forms, including
bounded runtime pointer forms, now promote through the official IrSource
path for the first narrow source-level fixtures: fixed byte constants
are tracked through references/bindings, delimiter and pointer positions
lower to explicit assertions, constant prefix/split slices emit
`slice-output` bindings, byte-exact concat partitions are preserved, and
verified official-direct replay covers delimiter-only prefix/split and
bounded pointer fixtures. Generated property ownership now covers the
two delimiter-only fixtures, the two pointer fixtures, and the zero-input
local constant byte-concat fixture through typed models, positive
rendering, parser/lowerer intent checks, ABI-derived replay rows,
proof-output assertions, and the 62-scenario replay determinism guard.
Dynamic-loop
delimiter/pointer forms keep their dynamic source-shape blockers until
their guarded-loop semantics are pinned. The
source-level dynamic `WORKING-STORAGE OCCURS` return shape is promoted
separately as a local materialized-table lowering: literal table slots
feed finite `conditional` selection, range assertions, and a scalar
return output, with negative index replay rows blocked before runner
invocation. This is not public `Vector<T>` support. The
scalar binary IrSource subset is now fail-closed on payload/wire type
divergence, mismatched scalar equality operands, non-Boolean comparison
results, and non-single-field Boolean outputs; the remaining scalar
comparison spellings (`<=`, `>=`, `!=`) now have source-level verified
official-direct replay promotion through `less_than`, `test_eq`, `not`,
and `cond_select`, and native scalar Field equality/inequality now has verified
public-Field promotion for the narrow source-level
`IF LEFT-FIELD IS [NOT] EQUAL TO RIGHT-FIELD` Boolean-return shapes.
Literal-only `Uint<64>` arithmetic now folds to exact immediates when
both operands are compile-time uint literals and the result stays in
range; the synthetic Midnight IR `(1 + 2)` binary-op fixture promotes
through verified official-direct replay with a zero-input folded
`load_imm` return, while parsed source-level
`COMPUTE RESULT-VALUE = 1 + 2` folds before direct emission to a
zero-input `wire.expr.uint-literal` path and now has verified replay
evidence. The official IrSource subset now also admits the first
source-level nonconstant public `Uint<64> + 1` and `Uint<64> - 1` shapes
when a preceding branch/reject guard pins the same input/reference family
to a small finite range; `IF IDX < 1 OR IDX > 3 REJECT-TRANSACTION ...`
followed by `COMPUTE NEXT-IDX = IDX + 1` or
`COMPUTE PREV-IDX = IDX - 1` lowers in operation order to guard
assertions plus finite bounded successor/predecessor muxes. The generated
property harness now owns the increment source shape through typed model,
positive renderer, parser/lowerer intent, replay-schema, replay-file,
and replay-determinism coverage; the decrement source shape now has the
same generated ownership plus production raw exact replay recognition,
and keeps focused source-level positive and wide-blocker coverage. Wide
guarded ranges and all broader runtime arithmetic remain open until unsigned
overflow/range semantics are pinned. The backend replay
adapter also consumes
`mapLookupEvidence` for simple
public selected-key membership checks and, for valid map snapshots,
computes a redacted SHA-256 adapter-side snapshot commitment digest over
a domain-separated map-name plus normalized key/value fingerprint
preimage. For matched selected entries it also computes a redacted
SHA-256 selected-entry material digest over a domain-separated selected
`key_fingerprint => value_fingerprint` preimage and materializes a
redacted `derivedProofInputs` row for the selected-entry commitment only
after selected-key, membership, and selected-value validation succeed.
Valid map snapshots also materialize a redacted `derivedProofInputs` row
for the snapshot-root commitment, while malformed map snapshots and
duplicate keys leave it absent.
This is not official map lookup promotion. The IrSource candidate path
now records `mapLookupEvidenceLowering` rows, refuses whole-map
scalarization with map-specific blockers, labels the replay-adapter
snapshot commitment as the current commitment source, binds the derived
`Bytes<32>` / `[1, 31]` snapshot commitment as an explicit proof input,
treats that snapshot commitment as the bound snapshot-root proof input
for this candidate path, binds selected map values as explicit proof
inputs, and binds a `Bytes<32>` selected-entry commitment proof input with an
official v2 `assert` over the folded selected key/value hash-equality
checks. The boundary, replay report, and `mapLookupEvidenceLowering` rows
now also resolve map input roles through reference-equivalent map wires,
materialize membership-proof and selected-value membership witnesses for
the clean matched case, and name the blocked `membershipProof` and
`selectedValueMembershipBinding` semantic contracts explicitly. Generated
properties assert that complete read-only evidence remains structured but
blocked, with `rawZkirEmitted: false` and no promoted/release-ready
status. The CLI/LSP `mapLookupEvidenceLoweringSummary` now reports only
those two semantic blockers for the well-typed simple lookup path. Map
lookup still needs in-circuit membership/non-membership and
selected-value membership-binding semantics before it can produce
generated proof-runner artifacts. Duplicate-key rejection is enforced as an
adapter-bound fail-closed policy over normalized map keys before
proof-runner invocation; it is not a membership proof. Replay validation
also rejects missing or non-object ABI-side map proof contracts
(`mapSnapshotCommitment`, `selectedEntryCommitment`, `membershipProof`,
and `selectedValueMembershipBinding`) before proof-runner invocation.
The `officialDirectText.mapLookupEvidenceLoweringSummary` projection now
exposes only public row counts, blocker codes, circuit names, and
bound/unbound proof flags for this candidate path; it does not echo map
entries, selected keys, selected values, or replay payloads.
It also rejects nested malformed ABI-side map proof contract fields for
the currently pinned contract schema. The generated invalid-profile
replay harness now covers the full four-field by
missing/non-object/nested-malformed shape matrix for that ABI contract
surface, plus replay-supplied map proof-semantic spoofing of
`derivedProofInputs`, `mapLookupEvidence`, `membershipProof`, and
`selectedValueMembershipBinding`, plus missing-selected-key membership,
omitted selected-key row, missing selected-key boundary, missing map
boundary, missing-snapshot, duplicate-normalized-key, missing
selected-value boundary, selected-value boundary mismatch, a
selected-value wrong-domain map snapshot payload, and a replay-supplied
selected-entry material digest mismatch in the map-lookup fail-closed
paths; it shrink-locks the
field/shape, spoof case, or fail-closed case while persisting only
mutation recipes, redaction flags, and digests. The missing-snapshot
generated replay omits the `ledgerSnapshots/balances` row, expects
`official-proof-runner-replay-map-lookup-snapshot-not-found`, and proves
the adapter leaves snapshot, selected-entry, and selected-value derived
proof inputs absent. The duplicate-normalized-key generated replay keeps
the snapshot row present but emits two ABI-shaped `value.mapEntries`
with the same normalized key, expects
`official-proof-runner-replay-duplicate-map-key:input-adapter:ledgerSnapshots:balances`,
and also proves no map-derived proof inputs materialize. The
selected-value boundary cases keep membership matched and the selected
value present, but fail closed if `selectedValueBoundary` is missing or
semantically disagrees with `mapBoundary.value`; they record
`selectedValueBoundaryStatus`, keep only the snapshot commitment proof
input, and block selected-entry/selected-value proof inputs. Generated map
replay files now also digest-bind the
`ledger-map-lookup` Midnight ABI and official-direct
`mapLookupEvidenceLowering` evidence text.
Simple scalar, exact fixed-byte, and straight-line scalar Field
`MOVE ... WITH DISCLOSURE` ledger writes now emit v2 IrSource `output`
rows for assigned ledger-write wires, and their IrSource map rows label
those outputs as `ledger-write` with target wire/name/type metadata. The
proof-runner path now derives a `proofRunnerOutputContract` from
`localProofOutputs` and validates structured `ledgerWrites` proof-output
rows for scalar, exact `Bytes<32>`, and scalar Field disclosed-write
replay. The `DISCLOSE source TO target` alias now has focused
direct-handoff coverage for scalar and exact `Bytes<32>` ledger writes.
Configured fake-Compact byte-reference comparison fixtures now cover
scalar and exact `Bytes<32>` disclosed writes and reach
`ready-for-byte-comparison` / `byte-match` through the same comparison
artifact, proving comparison plumbing rather than independent
real-Compact semantic equivalence. Verified official-direct promotion
now also covers the canonical scalar, exact `Bytes<32>`, and
straight-line scalar Field `MOVE ... WITH DISCLOSURE` fixtures under the
full proof-tool, proof-runner, replay, verifier, and verified-runner
gate. Simple
`MOVE CORRESPONDING ... WITH DISCLOSURE` group writes now preserve
source leaf order through the direct boundary, local proof outputs,
wire-program / encoder handoff, raw artifact metadata, and IrSource
`ledger-write` output map rows, even when ledger declaration order
differs. Straight-line distinct-leaf group writes now also have verified
official-direct promotion evidence through the same proof-tool,
proof-runner, replay, verifier, and verified-runner gate, with two
structured ledger-write proof outputs and zero return outputs. Ordered
`ledgerWriteEvents` now also preserve repeated
disclosed writes with one-based source traversal ordinals while keeping
the legacy `ledgerWrites` list deduplicated. Disclosed `MAP-OF` insert
events now also expose stable `writeEventId` values plus structured
`map-ledger-write` contract rows through `ledgerWriteEvents`,
`localProofOutputs.mapLedgerWrites`, and
`proofRunnerOutputContract.mapLedgerWrites`. Proof-output validation now
keys those rows by `writeEventId`, validates key/value payload shapes,
counts map writes separately from scalar `ledgerWrites`, and keeps scalar
duplicate-target rejection scoped away from map-key policy. Those rows
now also classify plain assignment versus disclosed `ADD`/`SUBTRACT`
read-modify-write map operations and fail closed for duplicate normalized
map output keys. Disclosed read-modify rows now preserve
`mapReadModifyEvidenceStatus`,
`mapReadModifyOldValueStatus`, required lookup/membership evidence, and
promotion/IrSource blockers through manifests, proof indexes, and
redacted proof-output validation rows. Plain assignment map inserts now
promote under `promoted-map-output-insert-v1` /
`accept-structured-map-insert-outputs-v1`, with generated
`verified-map-insert-success` replay-file coverage for the
`MAP-LEDGER-WRITE` assignment fixture. The assignment/add/subtract
proof-output preflight rows now live in
`Generated_model.map_write_proof_output_case`; disclosed `ADD`/`SUBTRACT`
read-modify-write map updates remain blocked under
`blocked-map-output-semantics-not-lowered` until update semantics are
promoted. Path-sensitive non-map ledger writes now carry branch-arm path
metadata, including arm statement counts; exhaustive public `IF` writes
whose two arms contain only disclosed assignments to the same non-empty
target set, with each target written exactly once per arm, promote under
`select-exhaustive-same-target-set-if-else-ledger-write-v1`. The selected
target set may contain `Uint`/`Boolean` scalar targets or exact fixed-byte
targets, plus native scalar Field targets; the direct emitter lowers
each selected target with field-wise `cond_select` and also covers
matching `MOVE CORRESPONDING ... WITH DISCLOSURE` leaves after expansion.
Focused lifecycle replay now covers `PIC 9`, `PIC BOOLEAN`, scalar
`ZK-FIELD-ELEMENT`, and exact `OCTET-VECTOR LENGTH 32` selected branch
writes, including structured Boolean and scalar Field proof-output
validation. Missing targets, repeated targets, extra non-ledger arm
statements, non-disclosed writes, raw `USAGE DATA` Field-shaped targets,
group, and map targets still fail closed under
`block-path-sensitive-ledger-writes-v1` or their more specific write
policy before proof-runner invocation.
The narrow non-disclosed `WORKING-STORAGE` branch assignment-select shape
now also has verified official-direct replay promotion: an exhaustive
`IF` with the same non-empty working target set in both arms lowers to
`cond_select`, validates public selector/then/else replay inputs, and
returns the selected value; same-target self reads select the target's
pre-branch value, while cross-target working-assignment dataflow remains
blocked. The same IrSource selection mechanism now covers
ordinary public `EVALUATE` working-selection trees, including missing-arm
pre-branch value preservation, and compiler-generated fixed `SEARCH` /
`SEARCH ALL` branch trees that only select working assignment results.
Verified replay now covers the ordinary `EVALUATE MODE-IN` selection
path with `MODE-IN = 3` and one structured return output. Broader
mutable joins, `EVALUATE MATCHING`, cross-target working-assignment
dataflow, dynamic SEARCH table materialization, and ledger path semantics
remain governed by their existing blockers.
Full MZK-L still needs
independent real-Compact semantic comparison, branch path/runtime write
promotion semantics beyond that selected same-target-set `IF` shape,
broader map update semantics, and read-modify-write map output semantics.
Repeated scalar writes to the same ledger field now fail closed
under `reject-repeated-targets-v1` before proof-runner invocation; branch
path writes either use the selected same-target-set scalar or fixed-byte
`IF` policy or fail closed under `block-path-sensitive-ledger-writes-v1`.
Other shapes remain
candidate-only, unavailable, or explicitly blocked until their MZK
milestones land.
Mentions of the
old hash-call, reversed disclosure, byte/scalar conflation, or
truncating behavior in those documents are negative-test fixtures, not
compatibility aliases.

## Near-term product direction

The current flagship workflow is the **Plutonomy / DAO treasury
flow**. The first concrete slice now connects proposal creation,
token-gated DRep voting, and proposal-coupled treasury execution
through `conway_treasury_propose`, `conway_dao_voting`, and
`plutonomy_treasury_execute`; `scripts/plutonomy_dao_treasury_walkthrough.sh`
runs the three-stage positive/negative pluc walkthrough. Hydra fleshout
remains a larger protocol track.

The first language-UX track from `lode/UX_REVIEW.md` has shipped:
typed intrinsic aliases for common helper `CALL`s, a real raw-`Data`
storage type, continuing-output assertion sugar, assertion reasons,
threshold signature syntax, numeric separators, `USAGE BPS`, optional
dummy context records, ignored `EVALUATE MATCHING` binders, named
output datum construction / matching, and filtered reference-input
selectors. Syntax decision recorded 2026-06-05: keep
`HAS-DATUM FROM ... REPLACING ... BY ...` and
`CONTAINING ASSET ... WITH DATUM-FIELD ...`; prefer named
`SCRIPT-HASH` bindings in reference-input selectors. Decision recorded
2026-06-20: keep the additional script-hash binding support for
`SELECT`, `ASSERT`, and Blaster theorem predicates so contracts can use
named script-hash constants instead of reopening literal-only syntax
choices. Breaking syntax cleanup still requires explicit review.

Blaster decision recorded 2026-06-05: CABOL contracts may carry
source-level verification obligations in a `VERIFICATION DIVISION`
under a `BLASTER SECTION`. These annotations are metadata and must
not change generated UPLC. The first supported form is an
acceptance-implies theorem, for example `IF SCRIPT ACCEPTS THEN ...`,
with explicit ledger-context assumptions and purpose selection.
`cabol compile --blaster DIR` generates the corresponding Lake
project scaffold next to the compiled UPLC artifacts. The current
generator targets Blaster's V3 `ScriptContext` API and emits
`Spec.lean` helpers plus theorem declarations; datum/redeemer-field
references are decoder-backed for spending `*-DATUM` linkage records
and `*-REDEEMER` linkage records, including nested group fields via
generated path-aware `Data.Constr` traversal. Theorem operands can
also reference fields of
`SELECT ... ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH ...` linkage
records either as whole raw `Data` operands or with standard
`FIELD OF SELECTED-REFERENCE` qualification; the generated Lean finds
the matching reference input by script hash,
applies selector filters (`CONTAINING ASSET ... ...`,
`WITH DATUM-FIELD N EQUAL TO ...`,
`WITH DATUM-FIELD N IS LESS/GREATER/NOT LESS/NOT GREATER THAN ...`,
and `WITH DATUM-FIELD N CONSTR-TAG IS ...`) using literal, selected,
or decoder-backed operands, and decodes bytes, integer, raw `Data`, and
grouped `TxOutRef` fields from its inline datum. Filter operands that
depend on selected reference-input fields or whole selected
reference-input records are rejected to avoid circular selector
definitions. Literal filter operands now pass through the same
generator validation as field operands, so valid literals lower
directly into `Spec.lean` and invalid literal kinds fail before Lean
generation. Whole selected reference-input datum equality is covered
by generated Blaster project fixtures, including a
predicate-implies-accepts fixture, in addition to focused generator
unit tests. A 2026-06-14 focused strict proof probe for that predicate
fixture built `CabolBlaster.Spec` and then stalled in
`CabolBlaster.Prepared`, so keep it out of the strict smoke set until
the preparation path improves. Certifying
`CERTIFICATE` / `*-CERTIFICATE` theorem operands are decoder-backed
from the current certificate in `ScriptInfo`; proposing
`PROPOSAL-ACTION` / `*-PROPOSAL-ACTION` and `PROPOSAL` /
`*-PROPOSAL` theorem operands, rewarding `STAKE-CRED` /
`*-STAKE-CRED` operands, and voting `VOTER` / `*-VOTER` operands are
decoded from their matching current `ScriptInfo` values. Syntax decision
recorded 2026-06-05: Blaster theorem predicates use standard COBOL
`FIELD OF GROUP OF RECORD` qualification to disambiguate duplicate
datum/redeemer field names; do not introduce a separate theorem-only
qualification syntax unless this becomes insufficient. Unsupported
theorem operands now fail during Blaster spec generation instead of
silently becoming unconstrained opaque Lean declarations. Explicit
external theorem parameters are available inside a `THEOREM` block as
`PARAMETER NAME USAGE KIND.`, where `KIND` covers `PUBKEY-HASH`,
`BYTESTRING`, `TOKEN-NAME`, `INTEGER`, `DATA`, `ADDRESS`,
`SCRIPT-HASH`, `DATUM-HASH`, and `UTXO-REFERENCE`; these lower to explicit
`opaque` Lean declarations and are recorded in `manifest.json` with
source usage, generated Lean name, and Lean type both in per-theorem
source entries and in the top-level `theoremParameters` registry,
with the shared manifest validator checking that the top-level
registry matches the deduplicated per-theorem parameter metadata,
while undeclared unresolved operands remain actionable generator
errors. Regression tests cover incompatible duplicate `PARAMETER`
declarations, compatible duplicate declarations inside the same
`THEOREM` block, and collisions with selected bindings and theorem
linkage fields, so these cases fail before ambiguous Lean opaques or
manifest entries are emitted. Parameter validation also rejects
hyphen/underscore spelling variants that lower to the same generated
Lean helper name as a selected binding or theorem linkage field.
Parameter use is theorem-scoped:
a parameter declared in one `THEOREM` block is rejected if referenced
from another theorem without a matching declaration in that theorem.
Selected `REFERENCE-INPUT` bindings are classified alongside other
selected theorem operands for parameter collision checks and invalid
scalar-operand diagnostics. Selected theorem operand lookup is
case-insensitive across UTxO, script-hash, key-hash, byte, datum,
address, and reference-input bindings. Selected bindings that lower
to the same generated Lean helper name are rejected before Blaster
project emission, so source-level spellings such as hyphen/underscore
variants cannot produce duplicate Lean declarations. The generator also
deduplicates case-only theorem operand repeats and rejects distinct
theorem operands that sanitize to the same generated Lean placeholder
name, including selected-binding versus decoder-backed operand
collisions, before emitting `Spec.lean`. Unqualified theorem
linkage-field lookup is also case-insensitive, matching COBOL-style
identifier expectations for datum/redeemer fields.
`ADDRESS` parameters intentionally record Lean type `Data`
because the generated address predicates decode the address from
Plutus `Data`, and the same address parameters are valid anywhere a
theorem predicate expects a raw Plutus `Data` operand. Generated
Blaster project READMEs include the same
source filename plus the same source usage and Lean name/type mapping
in a `Theorem Parameters` runbook section.
Validity-window
predicates cover `VALIDITY-RANGE START IS AFTER ...`,
`VALIDITY-RANGE START IS BEFORE ...`,
`VALIDITY-RANGE END IS AFTER ...`, and
`VALIDITY-RANGE END IS BEFORE ...`. Runtime validation also accepts
`VALIDATE VALIDITY-RANGE END IS AFTER ...` so CABOL can transcode
the CTF level 02 vesting upper-bound bug. Transaction-fee theorem
predicates can assert `TRANSACTION FEE IS ...` and
`TRANSACTION FEE IS LESS/GREATER/NOT LESS/NOT GREATER THAN ...`,
lowering over `txInfoFee` without using the deferred transaction
balance helpers. A predicate-implies-accepts fixture now reads
`txInfoFee` through `FIELD-INDEX FEE` and states
`TRANSACTION FEE IS ... THEN SCRIPT ACCEPTS`, covering the fee
predicate in the acceptance-proof direction. Verified 2026-06-14:
`BLASTER_SMOKE_CASES=transaction-fee-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
A companion comparison
fixture states `TRANSACTION FEE IS NOT LESS THAN ... THEN SCRIPT
ACCEPTS`, covering the generated fee-bound comparison helper in that
direction too. Verified 2026-06-14:
`BLASTER_SMOKE_CASES=transaction-fee-compare-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
The matching upper-bound fixture states
`TRANSACTION FEE IS NOT GREATER THAN ... THEN SCRIPT ACCEPTS`, covering
the `notGreaterThan` fee comparison path. Verified 2026-06-14:
`BLASTER_SMOKE_CASES=transaction-fee-upper-bound-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
Minting theorem predicates can
also assert `CURRENT-POLICY-ID IS ...`; field operands are decoded
from redeemer bytes fields instead of emitted as opaque placeholders.
Current-policy `MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT ...`
predicates support exact counts and
`MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT AT LEAST ...`
lower-bound counts, lowering the lower-bound form through
`cabolIntegerAtLeast`.
Explicit-policy asset counts use
`MINT CONTAINS <policy> ASSET-COUNT ...`, including selected
`POLICY-ID` bindings and redeemer-backed policy fields; this is the
settled policy-level count spelling, distinct from asset-specific
quantity predicates.
They can also assert
`MINT CONTAINING ASSET ... ... TOTAL-QUANTITY ...` against exact
token-name quantities in `txInfoMint`, with literal or
decoder-backed policy-id, asset-name, and integer quantity operands.
`CURRENT-POLICY-ID` remains a first-class policy operand and lowers
through `ownCurrencySymbol`.
Spending predicates can assert `CURRENT-REDEEMER CONSTR-TAG IS ...`
against the raw Plutus `Data` constructor tag of
`ctx.scriptContextRedeemer`, which is needed for CTF shapes where an
attacker-chosen branch redeemer is the defect trigger.
They can also assert spending-only `CURRENT-DATUM IS ...`,
`CURRENT-DATUM CONSTR-TAG IS ...`,
`CURRENT-DATUM DATA-FIELD N EQUAL TO ...`,
`CURRENT-DATUM DATA-FIELD N IS LESS THAN ...` / `IS GREATER THAN ...` /
`IS NOT LESS THAN ...` / `IS NOT GREATER THAN ...`, and
`CURRENT-DATUM DATA-FIELD N CONSTR-TAG IS ...`, all decoded from the
current spending datum in `ScriptInfo`. They can also assert
`CURRENT-REDEEMER IS ...`,
`CURRENT-REDEEMER DATA-FIELD N EQUAL TO ...`, and
`CURRENT-REDEEMER DATA-FIELD N CONSTR-TAG IS ...`, comparing the
whole raw current redeemer `Data` or fields inside it.
`IF ... THEN SCRIPT ACCEPTS.` is supported for defect/exploit-style
acceptance obligations with predicate antecedents, complementing the
existing `IF SCRIPT ACCEPTS THEN ...` safety direction.
Certifying predicates can assert `CURRENT-CERT-INDEX IS ...` and
`CURRENT-CERT-INDEX IS LESS THAN ...` / `IS GREATER THAN ...` /
`IS NOT LESS THAN ...` / `IS NOT GREATER THAN ...` against
literal values or decoder-backed integer fields, and
`CURRENT-CERTIFICATE CONSTR-TAG IS ...` against literal values or
decoder-backed integer fields. They can also assert
`CURRENT-CERTIFICATE IS ...`, comparing the whole current
certificate's raw Plutus `Data` against a literal, selected, or
decoder-backed raw `Data` operand, including the top-level
`CERTIFICATE` / `*-CERTIFICATE` linkage record. They can also assert
`CURRENT-CERTIFICATE DATA-FIELD N EQUAL TO ...` and
`CURRENT-CERTIFICATE DATA-FIELD N CONSTR-TAG IS ...`, comparing a field
inside the current certificate's raw Plutus `Data` against a literal,
decoder-backed datum/redeemer `Data` operand, or decoder-backed
`CERTIFICATE` / `*-CERTIFICATE` linkage field, or comparing that
field's constructor tag against a literal, decoder-backed integer
operand, or decoder-backed current-certificate integer field.
Proposing predicates can assert
`CURRENT-PROPOSAL-INDEX IS ...`,
`CURRENT-PROPOSAL-INDEX IS LESS THAN ...`,
`IS GREATER THAN ...`, `IS NOT LESS THAN ...`, and
`IS NOT GREATER THAN ...`,
`CURRENT-PROPOSAL CONSTR-TAG IS ...`, and
`CURRENT-PROPOSAL ACTION CONSTR-TAG IS ...` the same way. They can
also assert `CURRENT-PROPOSAL IS ...`, comparing the whole current
proposal procedure's raw Plutus `Data` against a literal, selected, or
decoder-backed raw `Data` operand, including the top-level
`PROPOSAL` / `*-PROPOSAL` linkage record. They can
also assert `CURRENT-PROPOSAL-ACTION IS ...`, comparing the whole
governance action raw Plutus `Data` against a literal, selected, or
decoder-backed raw `Data` operand, including the top-level
`PROPOSAL-ACTION` / `*-PROPOSAL-ACTION` linkage record. Syntax decision
recorded 2026-06-07: use this single-token `CURRENT-PROPOSAL-ACTION`
spelling for whole action equality rather than
`CURRENT-PROPOSAL ACTION IS ...`, so `ACTION` remains usable as a normal
field name and the theorem grammar does not collide with two-word
predicates such as `VALIDITY-RANGE START IS ...`. They can
also assert `CURRENT-PROPOSAL ACTION DATA-FIELD N EQUAL TO ...` and
`CURRENT-PROPOSAL ACTION DATA-FIELD N CONSTR-TAG IS ...`,
comparing fields inside the current proposal's governance action.
They can also assert `CURRENT-PROPOSAL DATA-FIELD N EQUAL TO ...` and
`CURRENT-PROPOSAL DATA-FIELD N CONSTR-TAG IS ...`, comparing
fields inside the current proposal procedure's raw Plutus `Data`.
Operands declared in `PROPOSAL-ACTION` / `*-PROPOSAL-ACTION` and
`PROPOSAL` / `*-PROPOSAL` linkage records are decoder-backed from
those same current values.
Rewarding
predicates can assert `CURRENT-STAKE-CRED CONSTR-TAG IS ...` against
literal values or decoder-backed integer fields, and
`CURRENT-STAKE-CRED KEY-HASH IS ...` against literal,
decoder-backed, selected, or explicit-parameter `PubKeyHash`
operands for pubkey stake credentials, and
`CURRENT-STAKE-CRED SCRIPT-HASH IS ...` against decoder-backed bytes
fields or literal hashes. They can also assert
`CURRENT-STAKE-CRED IS ...`, comparing the whole current stake
credential's raw Plutus `Data` against a literal, selected, or
decoder-backed raw `Data` operand, including the top-level
`STAKE-CRED` / `*-STAKE-CRED` linkage record. They can also
assert `CURRENT-STAKE-CRED DATA-FIELD N EQUAL TO ...` and
`CURRENT-STAKE-CRED DATA-FIELD N CONSTR-TAG IS ...`, comparing
fields inside the current stake credential's raw Plutus `Data`.
Operands declared in `STAKE-CRED` / `*-STAKE-CRED` linkage records are
decoder-backed from that same current credential. Voting
predicates can assert `CURRENT-VOTER CONSTR-TAG IS ...`,
`CURRENT-VOTER COMMITTEE SCRIPT-HASH IS ...`,
`CURRENT-VOTER COMMITTEE KEY-HASH IS ...`,
`CURRENT-VOTER DREP SCRIPT-HASH IS ...`,
`CURRENT-VOTER DREP KEY-HASH IS ...`, and
`CURRENT-VOTER STAKE-POOL KEY-HASH IS ...` against literal,
decoder-backed, selected, or explicit-parameter `PubKeyHash`
operands, covering both script and pubkey
committee/DRep credentials plus stake-pool key hashes. They can also assert
`CURRENT-VOTER IS ...`, comparing the whole current voter's raw
Plutus `Data` against a literal, selected, or decoder-backed raw
`Data` operand, including the top-level `VOTER` / `*-VOTER` linkage
record. They can also assert
`CURRENT-VOTER DATA-FIELD N EQUAL TO ...` and
`CURRENT-VOTER DATA-FIELD N CONSTR-TAG IS ...`, comparing fields inside
the current voter's raw Plutus `Data`. Operands declared in `VOTER` /
`*-VOTER` linkage records are decoder-backed from that same current
voter. `INPUTS CONTAIN ... COUNT ...`
accepts either a compile-time `SELECT UTXO-REFERENCE` binding or a
qualified datum/redeemer group whose first two serialized fields are
bytes tx-id and integer output index; the latter is lowered to a
decoder-backed `TxOutRef` accessor instead of an opaque reference.
`REFERENCE-INPUTS CONTAIN ... COUNT ...` uses the same operand forms
against `txInfoReferenceInputs`, for oracle/reference-input
properties. Transaction signature predicates can assert both the
single-signer form `TRANSACTION SIGNED BY ...` and the threshold form
`TRANSACTION SIGNED BY signer-0, signer-1, ... AT LEAST n`, decoding
signer fields as `PubKeyHash` and threshold fields as integers.
Reference-input predicates can also assert
`REFERENCE-INPUTS AT SCRIPT-HASH ... COUNT ...`,
`REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ...
COUNT ...`, `REFERENCE-INPUTS AT SCRIPT-HASH ...
WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`,
`REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ...
BY ... COUNT ...`, and
`REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
TOTAL-QUANTITY ...`, plus `REFERENCE-INPUTS AT SCRIPT-HASH ...
WITH LOVELACE AT LEAST ... COUNT ...` and
`REFERENCE-INPUTS AT SCRIPT-HASH ... WITH LOVELACE TOTAL-QUANTITY ...`,
over resolved `txInfoReferenceInputs`.
Spending predicates can also assert `CURRENT-SPENDING-UTXO IS ...`
against the same selected or decoder-backed `TxOutRef` operands, and
against Data-producing theorem `FUNCTION` operands decoded through
`cabolTxOutRefFromData` (for example, a `CONSTR-DATA` wrapping tx-id
bytes and an output index). They can also assert
`CURRENT-SPENDING-UTXO IS INPUT n` to link the current spending
`ownTxOutRef` to a concrete indexed transaction input.
Input predicates can assert `INPUTS AT SCRIPT-HASH ... COUNT ...`
against `txInfoInputs`, with selected `SCRIPT-HASH` constants or
decoder-backed datum/redeemer bytes fields for the script hash. They
can also count inline datum-field matches and datum-field constructor
tags on resolved script inputs with
`INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...`
and `INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N CONSTR-TAG IS ...
COUNT ...`.
Input predicates can also assert
`INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... TOTAL-QUANTITY ...`
against matching token quantities in resolved `txInfoInputs`, reusing
selected script-hash constants and decoder-backed policy-id,
asset-name, and integer quantity fields. They can also assert
`INPUTS AT SCRIPT-HASH ... WITH LOVELACE AT LEAST ... COUNT ...`
and `INPUTS AT SCRIPT-HASH ... WITH LOVELACE TOTAL-QUANTITY ...`
against matching lovelace in resolved `txInfoInputs`.
Output predicates can assert `OUTPUTS AT SCRIPT-HASH ... COUNT ...`
against `txInfoOutputs`, with selected `SCRIPT-HASH` constants or
decoder-backed datum/redeemer bytes fields for the script hash.
Output predicates can also assert
`OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... TOTAL-QUANTITY ...`
against matching token quantities in `txInfoOutputs`, reusing
selected script-hash constants and decoder-backed policy-id,
asset-name, and integer quantity fields. They can also assert
`OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE AT LEAST ... COUNT ...`
and `OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE TOTAL-QUANTITY ...`
against matching lovelace in `txInfoOutputs`.
Output predicates can also count inline datum-field matches with
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...`,
lowering expected values as raw Plutus `Data` from literals or
decoder-backed datum/redeemer fields.
Output predicates can also count inline datum fields whose field value
has a specific constructor tag with
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`,
lowering expected tags and counts from literals or decoder-backed
integer datum/redeemer fields.
Output predicates can also count full inline datums built from a
linkage record with the same replacement surface as runtime
continuing-output assertions:
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
COUNT ...`. The shared replacement parser also accepts a bare
`REPLACING FIELD-NAME` item as shorthand for
`REPLACING FIELD-NAME BY FIELD-NAME`, and generated comments /
pretty-printing canonicalize it to the explicit form. Generated Lean
synthesizes the expected `Data.Constr 0`
from decoded record leaves plus replacement operands, then counts
outputs whose script hash and whole inline datum both match.
Input, reference-input, and output predicates can use the same
whole-inline-datum replacement syntax at raw-`Data` addresses with
`... AT ADDRESS ... WITH DATUM FROM ... REPLACING ... BY ... COUNT ...`,
reusing the address decoder and inline datum equality helper.
Input, reference-input, and output predicates can count datum-hash
resolved outputs with `INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ...
COUNT ...`, `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ...
COUNT ...`, and
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`, lowering
expected datum hashes from literals or decoder-backed bytes fields.
Input, reference-input, and output predicates can also count
datum-hash-bearing resolved outputs at raw-`Data` addresses with
`... AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`, reusing the same
address decoder and datum-hash helper.
Input, reference-input, and output predicates can also count payments
to raw-`Data` addresses via `... AT ADDRESS ... COUNT ...`; the
generated Lean decodes the address with `IsData.fromData` and counts
matching resolved inputs/reference inputs or outputs. Output
predicates also support
`OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...`; the
generated Lean checks `lovelaceOf` on each matching output. They can
also sum address-held
lovelace with `OUTPUTS AT ADDRESS ... WITH LOVELACE
TOTAL-QUANTITY ...`, and sum address-held native assets with
`OUTPUTS AT ADDRESS ... CONTAINING ASSET ... ... TOTAL-QUANTITY ...`;
the generated Lean decodes the address and sums matching quantities
in `txInfoOutputs`. Address-filtered theorem predicates can also count
inline datum fields on inputs, reference inputs, and outputs with
`... AT ADDRESS ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...` and
`... AT ADDRESS ... WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`,
reusing the same address decoder plus inline datum field helpers. The
matching runtime helpers are
`CALL "count-tx-outputs-at-address-with-lovelace-at-least"` and
`CALL "sum-output-value-at-address"`. The latter now finite-scans
declared `FIELD-INDEX OUTPUTS OCCURS n TIMES` output slots before
falling back to the existing recursive output walker when no output
bound is declared. Literal `"" ""` policy/name operands on
`sum-output-value-at-address` and `SUM-OUTPUT-VALUE-AT-ADDRESS(...)`
now use the direct lovelace `Value` lookup, including fused exact reject
guards; non-lovelace assets still use the exact generic Plutus `Value`
map lookup.
Source-level `FUNCTION SERIALISE-DATA(...)` lowers to UPLC
`serialiseData`, lifting native CABOL integer/bytes operands into
Plutus `Data` first and passing already-`Data` linkage/helper values
through unchanged.
`IF SCRIPT ACCEPTS THEN TRUE.` is supported as a
proof-pipeline smoke theorem and is covered by the strict smoke gate.
Generated Lake projects pin Lean 4.24.0
plus exact `PlutusCoreBlaster`, `CardanoLedgerApiBlaster`, and
`Lean-blaster` revisions, and record those pins in `manifest.json`.
The Nix dev shell includes `elan`, `lake`, `cvc5`, and `z3`; `flake check`
has a `blaster-requirements` check for that tooling surface, including
`lake` itself. The repository flake also carries those three exact
Blaster source repositories as non-flake inputs, and
`checks.blaster-source-pins` verifies their locked revisions against the
generated Lake-project pins. The manifest runner treats
`USE_NIX_LAKE=1` as a force flag: proof builds go through
`nix develop ... --command lake` even if an ambient `lake` executable is
also on `PATH`, avoiding accidental proof runs against a stale or
locally configured Lean/Lake install. Generated
projects can tune the theorem-preparation fuel with
`cabol compile --blaster-prep-fuel N`, recorded as `lean.prepFuel` in
`manifest.json`, so proof-debugging runs can lower `#prep_uplc` fuel
without editing generated Lean by hand. They can also tune the solver
backend bound with `cabol compile --blaster-solver-timeout N`, recorded
as `lean.solverTimeoutSeconds` and emitted into generated theorem
declarations as `blaster (timeout: N)`. Generated projects also emit
`CabolBlaster/Prepared.lean`, which owns `#import_uplc`, `#prep_uplc`,
and `cabolBlasterPrepFuel`, plus `CabolBlaster/Obligations.lean`,
which deliberately avoids UPLC preparation and owns the named lowered
source obligations shared by proofs and diagnostics. They also emit
`CabolBlaster/Diagnostics.lean`, an executable module for building
`CabolBlaster.Diagnostics` and evaluating
`cabolBlasterDiagnosticExecState ctx` on concrete contexts, plus
`cabolBlasterDiagnosticPropSuccessful ctx` for the symbolic `.prop`
path used by generated theorems, when a theorem counterexample may be
a CEK fuel artifact. Design decision recorded 2026-06-19: the
obligations module splits per-theorem diagnostics into
`cabolBlasterDiagnostic_<theorem>_valid_context` for generated
ledger/script-context assumptions,
`cabolBlasterDiagnostic_<theorem>_source_hypotheses` for the source
antecedent (`SCRIPT ACCEPTS` or the predicate list),
`cabolBlasterDiagnostic_<theorem>_hypotheses` for their conjunction,
and `cabolBlasterDiagnostic_<theorem>_goal`, plus
`cabolBlasterDiagnostic_<theorem>_obligation` for the full lowered
implication. The obligation takes `scriptAccepts : Prop` explicitly, so
source-level obligations can be built or inspected without preparing
the validator. `CabolBlaster/Theorems.lean` imports `Prepared` and
proves these named obligations by passing
`isSuccessful (applied_<contract>.prop ctx)` after unfolding the shared
definitions, while keeping the expanded lowered obligation text in
theorem comments for review.
`manifest.json` records these theorem-specific diagnostic definition
names and their owning module under `theoremDiagnostics`, records
generated Lean theorem declaration module/name metadata under
`theoremDeclarations`, records source theorem
metadata under `sourceTheorems` (source location, source purpose,
whether that purpose was explicit or defaulted from the contract,
`ASSUME VALID LEDGER CONTEXT` status, accepts-implies vs
predicates-imply-accepts direction, conclusion text, and predicate
text), records unique explicit theorem parameter metadata under
`theoremParameters`, records the CABOL source filename under
`source.filename`, records the prepared module as `lean.prepared`,
records the obligations module as
`lean.obligations`, and the generated package root `CabolBlaster.lean`
imports `Spec`, `Prepared`, `Obligations`, `Theorems`, and
`Diagnostics`. Manifest string values are emitted with JSON-aware
escaping, and generator tests parse representative manifests with
Yojson, including artifact paths containing quotes, backslashes, and
newlines. It also records the Lake module build targets under
`lean.buildTargets` so tooling can build generated projects directly
from `manifest.json`, records the aggregate package build under
`lean.rootTarget`, and records proof-build requirements under
`requirements`, including the manifest runner path, required `lake` /
`git` / `cvc5` / `z3` commands, the `nix develop . --command lake`
fallback, and the `BLASTER_LAKE_TIMEOUT_SECONDS` timeout knob. Each
`sourceTheorems` entry also embeds its generated Lean theorem
module/name and generated diagnostic valid-context/source-hypotheses/
hypotheses/goal/obligation module/name metadata, so proof automation
can resolve a source theorem without cross-referencing the top-level
registry arrays. The top-level registry arrays intentionally carry the
same module/name and source-location metadata, so tools can start from
either the source-theorem view or the registry view. Generator tests
parse representative manifests and assert `sourceTheorems`,
`theoremDeclarations`, and `theoremDiagnostics` location metadata as
structured JSON, including filename plus line/column span fields, and
assert top-level declaration and diagnostic module/name metadata.
`scripts/run_blaster_manifest.sh` is the
manifest-driven runner for that field, with dry-run support, optional
target overrides, per-Lake-command timeout, and the same `nix develop
... --command lake` fallback used by the strict Blaster test path.
Target overrides are rejected unless they are declared by
`lean.buildTargets` or `lean.rootTarget`, keeping proof automation tied
to generated manifest metadata. The runner parses `manifest.json` once
up front and reports malformed JSON as an explicit manifest error,
without falling through to a misleading empty-target diagnostic.
The optional Lake phase in `scripts/test_blaster.sh` and the required
Lake phase in `scripts/test_blaster_smoke_strict.sh` both delegate to
that runner, so test gates and external proof automation use the same
manifest-backed target interface. `make test-blaster-smoke-strict-nix`
is the preferred strict-smoke proof gate when using the flake-built Lean
dependency closure: it builds `.#blaster-lean-deps` and
`.#blaster-proof-tools`, then passes `BLASTER_NIX_DEPS`, the pinned
`lake` path, and a store-backed proof-tool `PATH` through the same
strict smoke script. `.#blaster-proof-tools` contains the matching
Lean/Lake toolchain plus `z3`, `cvc5`, `git`, and GNU `timeout`; the
`blaster-requirements` flake check rejects Z3 older than Blaster's
required 4.15.2. The dedicated Cardano CTF strict driver also delegates
to that same manifest runner, supports
`BLASTER_CTF_WORKDIR=/path/to/workdir` for stable generated projects
that can preserve Lake build state across focused reruns, and supports
`BLASTER_CTF_KEEP_WORKDIR=1` to retain its otherwise-temporary workdir
after a timeout or failure. The manifest runner also supports the
opt-in `BLASTER_LAKE_PREP_CEK_TRACE=1` generated-project patch for
already-specialized CEK preparation; use it with
`BLASTER_LAKE_PREP_CEK=1` and `BLASTER_LAKE_REUSE=0` on fresh projects
when a case needs `cabolRunCek` progress logs without changing default
proof behavior. Decision recorded 2026-06-19: the CTF
strict proof driver and local CTF audit compile generated proof
artifacts with `-O 3` by default, because CTF-08's bounded-helper UPLC
profile initially dropped from roughly 120 KB / 337 builtins at O1 to
roughly 60 KB / 116 builtins at O3, and later bounded-scan sharing cut
that O3 profile again to roughly 33 KB / 70 builtins; use
`BLASTER_CTF_OPTIMIZATION_LEVEL=0|1|2|3` for focused comparisons.
Decision recorded 2026-06-20: the CTF strict proof driver defaults
`BLASTER_CTF_SOLVER_TIMEOUT` to 10 seconds, matching the CABOL compiler
CLI default. Lower budgets such as 3 seconds can still leave CTF-08
theorem search unsolved even when the generated proof shape is valid.
`make test-blaster-ctf-driver` exercises
those controls and the default prep-fuel / solver-timeout values with a
fake CABOL compiler and manifest-runner dry-run, so the workflow stays
covered without requiring Lake.
A 2026-06-19 focused run of
`BLASTER_SMOKE_CASES=true-theorem BLASTER_LAKE_TIMEOUT_SECONDS=300
make test-blaster-smoke-strict-nix` used the flake-built Lean
dependency closure and proof tools, generated the smoke project, and built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid`.
`manifest.json` also records a `proofPreparation` profile. When CABOL
detects the inlined strict fix-combinator plus `nullList` /
`headList` / `tailList` pattern used by recursive ledger scans, the
profile marks the project as `recursive-list-walker` and
`CabolBlaster/Prepared.lean` carries a matching warning comment. This
does not change theorem meaning, but it documents the current Blaster
bottleneck directly in generated artifacts: source obligations may
build quickly while full `SCRIPT ACCEPTS` proofs spend most of their
time preparing recursive UPLC list walkers. The same profile now also
records non-semantic UPLC text scale metrics (`uplcTextBytes`,
`uplcTextLines`, and `uplcBuiltinCount`) in `manifest.json`, mirrors
them in the generated README runbook, validates them as non-negative
manifest integers, and checks CTF-generated manifests against the
actual generated UPLC artifact so nonrecursive preparation timeouts can
be triaged as scale issues rather than recursive-walker issues.
The generator rejects duplicate theorem names after Lean sanitization,
so source-level theorem naming problems fail before Lake sees
duplicate declarations; manifest-only generation runs the same theorem
validation. It also rejects duplicate selected binding names across
`REFERENCE-SCRIPT-CONTROL` and `REFERENCE-INPUT-CONTROL` before theorem
operands can resolve by declaration order. The same validation path now
appends CABOL source spans to
duplicate-name, theorem-purpose mismatch, current-purpose predicate
mismatch, unsupported theorem operand errors, linkage-field kind
mismatches, selected-binding kind mismatches, and ambiguous or missing
linkage-field lookups. `WITH DATUM FROM ... REPLACING ...` source
record and replacement-field validation also runs before placeholder
collision analysis and reports the offending `THEOREM` block. These
source spans let users jump directly to the source theorem before
inspecting generated Lean. The
same validation path now gives `FUNCTION ...` theorem operands an
explicit "not yet supported by Blaster theorem lowering" diagnostic
instead of treating them as a missing linkage field or selected
binding. Supported byte-string hash calls (`SHA-256` / `SHA2-256`,
`SHA3-256`, `BLAKE2B-224`, `BLAKE2B-256`, and `KECCAK-256`) now lower
to generated Lean helpers when used as bytes, `PUBKEY-HASH`,
`TOKEN-NAME`, `SCRIPT-HASH`, or `DATUM-HASH` theorem operands; the
helper validates one byte-compatible argument and imports
`PlutusCore.Crypto.Hash`. `FUNCTION SERIALISE-DATA(...)` now lowers in
those same byte-string theorem operand positions by validating one
Data-compatible argument and emitting a generated wrapper over
`PlutusCore.Cbor.encodeData`, including nested shapes such as
`FUNCTION BLAKE2B-256(FUNCTION SERIALISE-DATA(...))` for datum-hash
predicates. `FUNCTION DATA-CONSTR-TAG(...)` now lowers as an integer
theorem operand by validating one Data-compatible argument and emitting
a generated `cabolDataConstrTag` helper before dependent operand
declarations; `blaster_function_integer_theorem_test` covers the
generated `Spec.lean` / `Theorems.lean` text, manifest metadata, and
focused Lake `CabolBlaster.Spec` / `CabolBlaster.Obligations`
typechecking. `FUNCTION DATA-CONSTR-FIELD-DATA(data, index)` and
`FUNCTION DATA-CONSTR-FIELD-INT(data, index)` now lower as Data and
Integer theorem operands respectively, and
`FUNCTION DATA-CONSTR-FIELD-BYTES(data, index)` lowers in byte-like
theorem operand positions (`BYTESTRING`, `PUBKEY-HASH`, `TOKEN-NAME`,
`SCRIPT-HASH`, and `DATUM-HASH`); the generator validates a
Data-compatible source plus a non-negative integer-literal index and
supports nested uses such as `FUNCTION DATA-CONSTR-TAG(FUNCTION
DATA-CONSTR-FIELD-DATA(...))` and hash functions over
`DATA-CONSTR-FIELD-BYTES(...)`. `FUNCTION APPEND-BYTESTRING(left,
right)` also lowers in byte-like theorem operand positions, validating
both arguments through the same byte operand path and supporting nested
field-extraction or hash operands. `FUNCTION
SLICE-BYTESTRING(start, length, bytes)` lowers in byte-like theorem
operand positions, validating start and length through the integer
operand path and the payload through the byte operand path. `FUNCTION
LENGTH-BYTESTRING(bytes)`
lowers as an integer theorem operand, validating its argument through
the byte operand path and supporting nested append or field-extraction
operands. `FUNCTION BYTESTRING-TO-INTEGER(endian, bytes)` lowers as an
integer theorem operand for `TRUE` / `FALSE` endian flags, validating
the byte payload through the same byte operand path and supporting
nested append or field-extraction operands. `FUNCTION
INDEX-BYTESTRING(bytes, index)` lowers as an integer theorem operand,
validating the byte operand and integer index and totalizing Blaster's
`indexByteString` `.error` result to `0` in generated helpers.
`FUNCTION TX-VALID-FROM()` and `FUNCTION TX-VALID-TO()` lower as
zero-argument integer theorem operands, reading the same serialized
validity-range field and finite endpoint decoder used by the
`VALIDITY-RANGE START/END ...` theorem predicates, with missing or
non-finite endpoints totalized to `0` in generated helpers. The
`tx-valid-endpoint-function` strict smoke selector proof-checks this
generated theorem path, and procedure-side CPS tests cover the matching
runtime `FUNCTION` spellings. `FUNCTION
VALUE-OF-MINT-ASSET(policy, name)` lowers as an integer theorem
operand over `txInfoMint`, validating policy-id arguments through the
byte operand path and asset-name arguments through the token-name
operand path, including decoder-backed linkage fields. The
`value-of-mint-asset-function` strict smoke selector covers the
predicate-implies-accepts direction for this operand and reaches
Blaster `Valid` under Lake. `FUNCTION
VALUE-OF-OUTPUT-ASSET(index, policy, name)` lowers as an integer
theorem operand over an indexed output's `txOutValue`, requiring a
non-negative integer-literal output index, validating policy/name
arguments through the same operand paths, and totalizing missing
output indices to `0`. `FUNCTION
VALUE-OF-INPUT-ASSET(index, policy, name)` is the settled symmetric
input spelling and lowers over the indexed resolved input's
`txOutValue`, with the same index and policy/name validation and a
missing-input result of `0`. The `value-of-output-asset-function` strict
smoke selector covers the predicate-implies-accepts direction for the
output operand and reaches Blaster `Valid` under Lake. `FUNCTION
VALUE-SPENT-OF-ASSET(policy, name)` lowers as an integer theorem
operand over all resolved transaction inputs' `txOutValue`s,
validating policy-id and token-name arguments through the same
decoder-backed operand paths. The `value-spent-of-asset-function-accepts`
strict smoke selector covers the predicate-implies-accepts direction for
this operand and reaches Blaster `Valid` under Lake. `FUNCTION
VALUE-PAID-TO-PUBKEY(pubkey-hash, policy, name)` lowers as an integer
theorem operand over outputs paid to a public key hash, using
Blaster's exported `hasPubKeyAddress` helper and validating
pubkey-hash, policy-id, and token-name arguments before Lean
generation. The `value-paid-to-pubkey-function-accepts` strict smoke
selector covers the predicate-implies-accepts direction for this
operand and reaches Blaster `Valid` under Lake. `FUNCTION
COUNT-SIGNATURES-IN(present-flag, signer, ...)` lowers as an integer
theorem operand and runtime `MOVE FUNCTION` expression using the same
present/signer pair shape as `CALL "count-signatures-in"`; theorem
generation validates non-empty even arity, integer present flags, and
`PubKeyHash` signer operands, and the `count-signatures-in-function`
strict smoke selector reaches Blaster `Valid` under Lake. `FUNCTION
SUM-INPUT-VALUE-AT-ADDRESS(address, policy, name)` and `FUNCTION
SUM-OUTPUT-VALUE-AT-ADDRESS(address, policy, name)` lower as integer
theorem operands over matching input/output address asset totals, and
`FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(address,
minimum)` plus the matching `COUNT-TX-OUTPUTS...` spelling lower as
integer theorem operands over matching input/output address lovelace
threshold counts. Runtime `FUNCTION` lowering maps those same spellings
to input/output address walkers, and the `address-value-function` strict
smoke selector reaches Blaster `Valid` under Lake. `FUNCTION
SUM-INPUT-VALUE-AT-SCRIPT(script-hash, policy, name)` and `FUNCTION
SUM-OUTPUT-VALUE-AT-SCRIPT(script-hash, policy, name)` lower as
integer theorem operands over the generated script-hash asset-total
helpers, preserving selected script-hash constants and validating
script-hash, policy-id, and token-name operands before Lean
generation. The `sum-value-at-script-function` strict smoke selector
covers the predicate-implies-accepts direction for these input/output
script asset-total operands and reaches Blaster `Valid` under Lake.
`FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(script-hash)` and
`FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT(script-hash)` lower as integer
theorem operands over the generated script-hash input/output count
helpers, with selected script-hash constants and decoder-backed
script-hash operands validated before Lean generation. The
`count-tx-at-script-function` strict smoke selector covers the
predicate-implies-accepts direction for the input/output script count
operands and reaches Blaster `Valid` under Lake. Generator
regression coverage now locks down nested byte-producing function
operands inside these value-helper argument positions, including
function-valued policy ids, token names, public key hashes, and script
hashes, plus a negative case for an integer-valued function misused as
a token name. `blaster_value_function_nested_operands_theorem_test.cabol`
keeps this as a checked-in CLI fixture whose generated Blaster project
must expose typed Lean helpers, manifest metadata, theorem references,
and focused `CabolBlaster.Spec` / `CabolBlaster.Obligations` coverage
when Lake is available. `FUNCTION
ADD-INTEGER(left, right)`, `SUBTRACT-INTEGER`, `MULTIPLY-INTEGER`,
`DIVIDE-INTEGER`, `QUOTIENT-INTEGER`, `REMAINDER-INTEGER`, and
`MOD-INTEGER` lower as integer theorem operands over Blaster's
matching integer helpers, validating both arguments through the
integer operand path and keeping nested integer-producing dependencies
ordered. The Blaster theorem helpers for `DIVIDE-INTEGER`,
`QUOTIENT-INTEGER`, `REMAINDER-INTEGER`, and `MOD-INTEGER` totalize
Blaster's `.error` results to `0`, matching the existing theorem-side
policy for other partial helpers and keeping generated integer
operands well typed. Runtime `FUNCTION` lowering uses the matching
UPLC integer builtins for those same spellings. The
`integer-arithmetic-function-accepts` strict smoke selector covers the
predicate-implies-accepts direction for the nested arithmetic operand
family and reaches Blaster `Valid` under Lake. `FUNCTION EQ-INTEGER` /
`FUNCTION EQUALS-INTEGER`, `FUNCTION LT-INTEGER` /
`FUNCTION LESS-THAN-INTEGER`, and `FUNCTION LE-INTEGER` /
`FUNCTION LESS-THAN-EQUALS-INTEGER` now lower as boolean theorem
predicates over Blaster's integer comparison helpers, validate both
arguments through the integer operand path, and share the same runtime
`FUNCTION` dispatch to UPLC integer comparison builtins. The
checked-in `blaster_integer_bool_function_predicate_theorem_test.cabol`
fixture covers the generated predicate lowering and dependency
ordering for nested integer-producing operands, including both the
positive `EQ-INTEGER ... IS TRUE` path and the negative
`EQ-INTEGER ... IS FALSE` path.
`FUNCTION I-DATA(integer)`, `FUNCTION B-DATA(bytes)`, variadic
`FUNCTION LIST-DATA(...)`, `FUNCTION CONSTR-DATA(tag, field-list)`,
`FUNCTION HEAD-LIST(data)`, and `FUNCTION TAIL-LIST(data)` lower as
raw `Data` theorem operands, while `FUNCTION NULL-LIST(data)` lowers as
a boolean theorem predicate and `FUNCTION UN-I-DATA(data)` and
`FUNCTION UN-B-DATA(data)` lower as integer and byte-like theorem
operands through totalized generated helpers; runtime `FUNCTION`
lowering uses the matching UPLC Data wrapper/unwrapper, list-data,
list-accessor, and constr-data builtins. The checked-in
`blaster_data_wrapper_function_theorem_test.cabol`,
`blaster_data_wrapper_function_accepts_theorem_test.cabol`,
`blaster_list_data_function_theorem_test.cabol`,
`blaster_constr_data_function_theorem_test.cabol`, and
`blaster_list_accessor_function_theorem_test.cabol` fixtures keep this
path covered in generated Lean, manifest metadata, and focused
`CabolBlaster.Spec` / `CabolBlaster.Obligations` builds when Lake is
available, with the data-wrapper accepts, list-data, constr-data, and
list-accessor fixtures also covered by the strict smoke selector for
full Blaster proof validation. The original data-wrapper actionability
fixture stays out of strict smoke for now because its vesting-style
validator spends several minutes in `CabolBlaster.Prepared`; the
accepts fixture keeps proof coverage on the generated wrapper
predicates without that preparation bottleneck.
`FUNCTION
INTEGER-TO-BYTESTRING(endian, size, value)` lowers in byte-like theorem
operand positions for `TRUE` / `FALSE` endian flags, validating both
numeric arguments through the integer operand path and supporting
nested length or field-extraction operands. `FUNCTION
CONS-BYTESTRING(byte, bytes)` and `FUNCTION REPLICATE-BYTE(length,
byte)` lower in byte-like theorem operand positions, validate their
integer and byte arguments through the same paths, and totalize
Blaster's `Except` byte results. Runtime `FUNCTION` lowering now
accepts the same shorter `*-BYTES` aliases already accepted in theorem
lowering for byte builtins, including append/slice/length/compare,
construct, bitwise, bit-test/write, and integer/bytes conversion
families, with the aliases lowering to the same UPLC primitives as the
`*-BYTESTRING` spellings; generator regression coverage now exercises
those aliases in byte, integer, and boolean theorem predicate
positions, and `blaster_bytes_alias_function_theorem_test.cabol` is a
checked-in CLI fixture covered by the `bytes-alias-function` strict
smoke selector for full Blaster proof validation. Byte-producing
bitwise functions now
also lower in byte-like theorem operand positions:
`FUNCTION AND-BYTESTRING(extend, left, right)`,
`OR-BYTESTRING`, and `XOR-BYTESTRING` validate a `TRUE` / `FALSE`
extension flag plus byte operands; `FUNCTION
COMPLEMENT-BYTESTRING(bytes)` validates one byte operand; `FUNCTION
SHIFT-BYTESTRING(bytes, amount)` and `ROTATE-BYTESTRING(bytes, amount)`
validate a byte operand plus an integer amount; and `FUNCTION
WRITE-BIT-BYTESTRING(bytes, index, value)` validates a byte operand,
integer index, and `TRUE` / `FALSE` bit value, totalizing Blaster's
`writeBits` result. Boolean function theorem predicates now support
the COBOL-style shape `FUNCTION TEST-BIT-BYTESTRING(bytes, index) IS
TRUE` / `IS FALSE`, validating the byte operand and integer index and
lowering to a Prop-level match over Blaster's `readBit`, where `.error`
does not satisfy either `IS TRUE` or `IS FALSE`. Other Bool-returning
byte-string predicates now support `FUNCTION EQ-BYTESTRING(left,
right) IS TRUE` / `IS FALSE`, `FUNCTION LESS-THAN-BYTESTRING(left,
right) IS TRUE` / `IS FALSE`, and `FUNCTION
LESS-THAN-EQUALS-BYTESTRING(left, right) IS TRUE` / `IS FALSE`,
validating both byte operands and lowering through Blaster's
`equalsByteString`, `lessThanByteString`, and
`lessThanEqualsByteString`. Signature verification Bool-returning
builtins now support both Ed25519 spellings, `FUNCTION
VERIFY-ED25519(pk, msg, sig) IS TRUE` / `IS FALSE` and `FUNCTION
VERIFY-ED25519-SIGNATURE(pk, msg, sig) IS TRUE` / `IS FALSE`, plus `FUNCTION
VERIFY-ECDSA-SECP256K1-SIGNATURE(pk, msg, sig) IS TRUE` / `IS FALSE`,
and `FUNCTION VERIFY-SCHNORR-SECP256K1-SIGNATURE(pk, msg, sig) IS
TRUE` / `IS FALSE`, validating all three byte operands and lowering to
Prop-level matches over Blaster's Ed25519 / secp256k1 verification
functions; malformed-input `.error` results satisfy neither truth
value. The checked-in strict smoke fixture uses the short
`VERIFY-ED25519` spelling so alias support stays covered.
BLS12-381 Bool-returning theorem predicates now support
`FUNCTION BLS12-381-G1-EQUAL(left, right) IS TRUE` / `IS FALSE`,
`FUNCTION BLS12-381-G2-EQUAL(left, right) IS TRUE` / `IS FALSE`, and
`FUNCTION BLS12-381-FINALVERIFY(left, right) IS TRUE` / `IS FALSE`.
The lowering accepts nested G1, G2, and Miller-loop expressions using
`UNCOMPRESS`, `HASHTOGROUP`, `ADD`, `NEG`, `SCALARMUL`,
`MILLERLOOP`, and `MULMLRESULT`, propagates Blaster's `Except`
results explicitly, and treats malformed BLS inputs as satisfying
neither truth value.
Byte-producing BLS theorem operands also support
`FUNCTION BLS12-381-G1-COMPRESS(g1-expr)` and
`FUNCTION BLS12-381-G2-COMPRESS(g2-expr)` anywhere a byte-string
theorem operand is accepted, including inside `EQ-BYTESTRING` /
`LESS-THAN-BYTESTRING` / `LESS-THAN-EQUALS-BYTESTRING` predicates.
The compression lowering validates nested G1/G2 expressions before
Lean generation and follows the existing byte-function convention of
totalizing Blaster `Except.error` results to the empty byte string for
raw byte operands.
It emits shared
`cabolDataConstrFieldData` / `cabolDataConstrFieldInteger` helpers, and
`cabolDataConstrFieldBytes`; the `blaster_data_field_function_theorem_test`
`blaster_byte_field_function_theorem_test`, and
`blaster_append_bytestring_function_theorem_test` fixtures, plus
`blaster_length_bytestring_function_theorem_test` and
`blaster_index_bytestring_function_theorem_test` and
`blaster_bytestring_to_integer_function_theorem_test` and
`blaster_integer_to_bytestring_function_theorem_test`, plus
`blaster_value_of_mint_asset_function_theorem_test` and
`blaster_value_of_output_asset_function_theorem_test` and
`blaster_value_spent_of_asset_function_theorem_test` and
`blaster_sum_value_at_script_function_theorem_test` and
`blaster_count_tx_at_script_function_theorem_test`, plus
`blaster_construct_bytes_function_theorem_test` and
`blaster_slice_bytestring_function_theorem_test` and
`blaster_bitwise_bytestring_function_theorem_test`, plus
`blaster_bool_function_predicate_theorem_test` and
`blaster_bytestring_bool_function_predicate_theorem_test`, plus
`blaster_integer_bool_function_predicate_theorem_test`, plus
`blaster_signature_bool_function_predicate_theorem_test`, plus
`blaster_bls_bool_function_predicate_theorem_test`, cover
generated Lean, manifest metadata, and focused Lake Spec/Obligations
typechecking; byte-like theorem helper declarations for raw bytes,
pubkey hashes, token names, script hashes, datum hashes, and
selected-reference filters now place direct and nested
integer-dependent byte functions after their generated integer
prerequisites. The signature boolean
predicate fixture and the BLS
boolean predicate fixture are also in the strict smoke list and reach
Blaster `Valid` for
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`.
The integer boolean predicate fixture is also in the strict smoke list
and, with `USE_NIX_LAKE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200`, reaches
Blaster `Valid` for the same four generated modules against the pinned
Blaster dependencies. The bit boolean predicate fixture is also in the
strict smoke list and reaches Blaster `Valid` for the same four
generated modules, covering positive and negative `FUNCTION
TEST-BIT-BYTESTRING` theorem predicates. The bytestring boolean
predicate fixture is also
in the strict smoke list and reaches Blaster `Valid` for the same four
generated modules, covering `FUNCTION EQ-BYTESTRING`, `FUNCTION
LESS-THAN-BYTESTRING`, and `FUNCTION
LESS-THAN-EQUALS-BYTESTRING` boolean theorem predicates. The
append-bytestring fixture is also in the
strict smoke list and reaches Blaster `Valid` for the same four
generated modules, covering nested byte-producing function operands in
script-hash, asset, datum-hash, and signer theorem predicates. The
construct-bytes fixture is also in the strict smoke list and reaches
Blaster `Valid` for the same four generated modules, covering
`FUNCTION CONS-BYTESTRING(...)` and `FUNCTION REPLICATE-BYTE(...)`
operands in script-hash and signer theorem predicates. The
slice-bytestring fixture is also in the strict smoke list and reaches
Blaster `Valid` for the same four generated modules, covering
`FUNCTION SLICE-BYTESTRING(...)` as a byte-producing theorem operand in
script-hash and signer predicate-implies-accepts obligations. The
bitwise-bytestring fixture is also in the strict smoke list and reaches
Blaster `Valid` for the same four generated modules, covering
`FUNCTION AND-BYTESTRING(...)`, `FUNCTION OR-BYTESTRING(...)`,
`FUNCTION XOR-BYTESTRING(...)`, `FUNCTION COMPLEMENT-BYTESTRING(...)`,
`FUNCTION SHIFT-BYTESTRING(...)`, `FUNCTION ROTATE-BYTESTRING(...)`,
and `FUNCTION WRITE-BIT-BYTESTRING(...)`. Earlier 2026-06-19 probes
stalled in `CabolBlaster.Theorems` while those complex predicate facts
remained in the proof context; after the unconditional-accept
projection-clearing cleanup, the strict proof closes quickly. The
length-bytestring fixture is also in the strict smoke list and reaches
Blaster `Valid` for the same four generated modules, covering
`FUNCTION LENGTH-BYTESTRING(...)` as an integer-valued theorem operand
in validity-range and datum-field comparison predicates. The
index-bytestring fixture is also in the strict smoke list and reaches
Blaster `Valid` for the same four generated modules, covering
`FUNCTION INDEX-BYTESTRING(...)` as an integer-valued theorem operand
with both literal and function-derived index operands. The
bytestring-to-integer fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION BYTESTRING-TO-INTEGER(...)` with both big- and little-endian
flags over literal-derived and datum-field-derived byte operands. The
integer-to-bytestring fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION INTEGER-TO-BYTESTRING(...)` as a byte-producing theorem
operand with both literal and function-derived size and value operands.
The byte-field-function fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION DATA-CONSTR-FIELD-BYTES(...)` as script-hash, policy-id,
token-name, datum-hash, and signer theorem operands, including nested
hash-function operands.
The data-field-function fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION DATA-CONSTR-FIELD-DATA(...)`,
`FUNCTION DATA-CONSTR-FIELD-INT(...)`, and nested
`FUNCTION DATA-CONSTR-TAG(...)` theorem operands.
The function-integer fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION DATA-CONSTR-TAG(...)` as an integer theorem operand in a
current-redeemer predicate-implies-accepts obligation.
The function-token-name fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION BLAKE2B-224(...)` as a token-name theorem operand in an
asset-count predicate-implies-accepts obligation. The sibling
function-datum-hash fixture is also in the strict smoke list and
reaches Blaster `Valid` for the same four generated modules, covering
`FUNCTION BLAKE2B-256(FUNCTION SERIALISE-DATA(...))` as a datum-hash
operand in an output datum-hash predicate. A 2026-06-19 generator
cleanup keeps the diagnostic source-hypothesis projections but clears
those extracted facts before `blaster` when the validator entry
paragraph is syntactically just `ACCEPT`; this prevents complex
predicate antecedents from slowing unconditional-accept proof goals.
The
`cabol compile --blaster` CLI reports those generator
failures with explicit `Blaster generation error: ...` diagnostics
instead of falling through to the generic top-level failure wording.
`make test-blaster` validates
the richer generated vesting artifacts, checks that every generated
`manifest.json` is parseable JSON, checks theorem registry consistency
between `theorems`, `sourceTheorems`, `theoremDeclarations`, and
`theoremDiagnostics`, including source-location agreement, via
`scripts/validate_blaster_manifest.py`,
checks that generated Lean build targets and proof-runner requirements
remain machine-readable and include the expected Blaster modules and
tooling commands,
checks source/artifact path metadata, proof-preparation profile
consistency, and pinned Blaster dependency revisions,
checks every generated `README.md` for the manifest-runner and
standalone Lake runbook, and will run Lake
when available:
it typechecks the rich predicate-bearing
vesting, accepts-from-predicates, threshold signatures,
CTF 01 sell-nft shared-payment
defect, CTF 02 vesting defect, and CTF 03 multisig-treasury
forged-multisig defect, CTF 04 tipjar unbounded-message defect,
CTF 05 purchase-offer shared-sale defect, CTF 06 tipjar-v2
token-bloat defect, CTF 07 multisig-treasury-v2 validation-token
escape defect, CTF 08 lending missing-borrower-payment defect, CTF 09
multisig-treasury-v3 validation-token double-satisfaction defect,
CTF 10 king-of-cardano extra-continuation defect, bank 00
core-invariant overdraw defect, bank 01 deposit owner-takeover
defect, bank 02 mutual-exclusion increase-branch defect, bank 03
increase-balance without-deposit defect, bank 04 lifecycle
forged-account defect, and bank 05 misconfiguration fake-config
defect, bank 06 free-mint extra-account-token defect, and bank 07
no-mint token-escape defect, and bank 08 self-collision
token-escape defect, bank 09 twin-bank double-satisfaction
defect, bank 10 transfer negative-second-output defect, bank 11
cheques unbound-key defect, bank 12 free-pass replay defect, and
bank 13 almost-there cheque-id defect
`CabolBlaster.Spec` projects, typechecks the decoder-backed
input-UTxO, inputs-at-script datum-field, reference-input-UTxO,
inputs-at-script datum-from, inputs-at-address count/lovelace/asset,
threshold signatures, threshold-signatures predicate-accepts,
count-signatures-in-function,
transaction fee, transaction-fee accepts,
transaction-fee compare-accepts,
transaction-fee upper-bound-accepts,
reference-inputs-at-address count/lovelace/asset,
outputs-at-address count/lovelace-total,
address asset-total predicate-accepts,
address datum-hash predicate-accepts,
address datum-field predicate-accepts,
address datum-field comparison predicate-accepts,
address datum-from predicate-accepts,
script-hash datum-from predicate-accepts,
script-hash datum-hash predicate-accepts,
script-hash datum-field predicate-accepts,
script-hash datum-field comparison predicate-accepts,
script-hash count predicate-accepts,
script-hash lovelace thresholds/totals and predicate-accepts,
script-hash asset-total predicate-accepts,
reference-inputs-at-script, selected-reference compare-filter
accept/predicate, selected-reference literal-filter,
selected-reference function-filter,
selected-reference whole-datum, range-accepts, external-parameters,
current-spending-UTxO, current-redeemer data-field,
current-redeemer selected-datum, current-datum,
mint asset-total, mint-selected-policy-asset,
mint-selected-policy-asset predicate-accepts,
mint-current-policy predicate-accepts, output-count,
output datum-field, output datum-from, output datum-field-tag,
input/reference-input/output datum-hash, output selected-datum-hash,
address datum-from,
input asset-total,
reference-input address, output asset-total,
cert-data-field, cert-current-certificate,
cert-current-certificate accepts, proposal-tag,
proposal-action-data-field, proposal-action-data-field-tag,
proposal-data-field, proposal-current-fields,
proposal-current-proposal accepts, stake-credential-key-hash,
stake-credential-tag, stake-credential-data-field,
stake-credential-current-fields, stake-credential-current-stake accepts,
voter-drep-selected-script,
voter-drep-key-hash, voter-drep-selected-key-hash, voter-tag,
voter-data-field, voter-data-field-tag, voter-current-fields,
voter-current-voter accepts, and voter-committee-key-hash
`CabolBlaster.Spec` projects. The optional Lake phase also builds
`CabolBlaster.Obligations` for the selected-reference compare-filter
accept/predicate-accepts fixtures and the selected-reference
literal-filter and function-filter fixtures, so decoder-backed,
literal, and function-backed reference-input selector filters get
checked when `lake` is available. Update 2026-06-15: the
function-filter fixture covers integer-dependent byte and token-name
operands in
`CONTAINING ASSET FUNCTION INTEGER-TO-BYTESTRING(...) FUNCTION
INTEGER-TO-BYTESTRING(...)` and the same byte-producing function
lowered as a raw `Data` datum-field filter, with generator ordering
that emits selected-reference filter integer helpers before the byte
and token-name helpers and selected-reference matcher that depend on
them.
A focused 2026-06-15 probe of the selected-reference whole-datum
predicate-accepts fixture built `CabolBlaster.Spec` but was still in
`CabolBlaster.Prepared` after 153 seconds, so selected-reference
theorem fixtures remain obligations/typecheck coverage rather than
default strict-smoke proof targets.
It also builds
`CabolBlaster.Spec` / `CabolBlaster.Obligations` for the
external-parameters fixture, so explicit theorem `PARAMETER` declarations
and their lowered predicate uses are checked by Lake when available,
including an `ADDRESS` parameter used both by an `... AT ADDRESS ...`
predicate and by `CURRENT-REDEEMER IS ...` as raw Plutus `Data`; it is
also in the strict smoke proof selector for end-to-end theorem
validation. External `DATA` / `ADDRESS` / `UTXO-REFERENCE` parameters
emit Lean `axiom` declarations instead of `opaque` declarations because
Blaster's imported `Data` / `TxOutRef` types do not provide the
`Inhabited` instances Lean requires for bare `opaque` constants. The
same optional Lake phase now typechecks the purpose-specific external
hash fixtures for current stake credentials and current voter
committee/DRep/stake-pool hashes, so explicit `SCRIPT-HASH` and
`PUBKEY-HASH` theorem parameters are checked against their generated
`ScriptHash` / `PubKeyHash` predicates beyond the generic fixture.
It then runs a bounded Lake build on
`blaster_deadline_accepts_theorem_test` generated with
`--blaster-prep-fuel 10000`, which currently reaches Blaster's
`Valid` result for a predicate-bearing theorem tied to a real
`VALIDATE TIME-RANGE IS AFTER ...` validator. Lake invocations are wrapped with
`BLASTER_LAKE_TIMEOUT_SECONDS` (default: 1200) because Blaster's tactic
`timeout` applies to the backend SMT solver, not to the full Lean
elaboration / optimization path. The strict smoke gate now also proves
predicate-bearing minting fixtures for current-policy and selected-policy
asset predicates through `CabolBlaster.Theorems`; richer predicate-bearing
vesting proofs remain follow-up work. A 2026-06-19 probe of a combined
beneficiary-signature plus deadline vesting predicate reached
`CabolBlaster.Spec` but remained in `CabolBlaster.Prepared` long enough
to be unsuitable as a strict smoke selector; do not add that shape to CI
until the prepared-validator/signatory proof path is cheaper. The current
predicate-proof spike
removed direct generated `... = true` assumptions for transaction
signatures and Boolean validity-range endpoint helpers by routing them
through `cabolBoolHolds` / `cabolTxSignedBy`. It also removed direct
Lean Prop equality from theorem-level integer count and total
predicates by routing them through `cabolIntegerEquals`, a generated
paired-`lessThanEqualsInteger` wrapper, and routes signer threshold
counts through `cabolIntegerAtLeast`. A 2026-06-19 follow-up made
source-level Blaster predicates read typed `TxInfo` fields directly
where possible: `TRANSACTION SIGNED BY ...` now applies the recursive
`cabolDataListContains` helper to
`txInfoSignatoriesToListData ctx.scriptContextTxInfo.txInfoSignatories`,
and validity-range predicates / `FUNCTION TX-VALID-FROM/TO()` read
`ctx.scriptContextTxInfo.txInfoValidRange` directly. Generated
`Spec.lean` also includes nil/cons simp lemmas for the CABOL Data
membership helper and signatory Data-list encoding, plus TxInfo field
projection lemmas that identify field 7 with `txInfoValidRange` and
field 8 with serialized `txInfoSignatories`. A subsequent follow-up
also emits definitional bridge lemmas from the source-level
`TRANSACTION SIGNED BY ...` and all four validity-range endpoint
predicates to their `cabolTxInfoDataField` forms, so future proof
scripts have stable named facts for the same TxInfo data shape as the
prepared UPLC path. The membership helper uses
Plutus `equalsData`, matching the runtime `PListContains` lowering used
by single-signer `VALIDATE SIGNATURE`. This is a semantics-alignment
cleanup only; CTF-02 still needs a reusable bridge from source-level
recursive membership hypotheses to the prepared validator path. A generated
`blaster_outputs_at_script_theorem_test` obligations project was
checked under Lake on 2026-06-07 to confirm equality-heavy emitted
obligations compile. A focused
`blaster_signature_accepts_theorem_test` fixture performs
`VALIDATE SIGNATURE OF BENEFICIARY-PKH` and the source theorem states
`TRANSACTION SIGNED BY BENEFICIARY-PKH THEN SCRIPT ACCEPTS`. Artifact
checks validate its generated theorem, helper, and manifest text.
Earlier 2026-06-07 and 2026-06-14 Lake probes stalled in
`CabolBlaster.Prepared` while the validator lowered through the
recursive signatory list walker. After the 2026-06-19 bounded
`SIGNATORIES OCCURS n` lowering, the fixture generates a nonrecursive
prepared profile and is promoted to the strict smoke proof selector
`signature-accepts`; the Nix-backed strict smoke gate builds
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`, with the
theorem build reporting `Valid`.
`blaster_output_count_accepts_theorem_test` adds the analogous
validator-backed proof-promotion fixture for output cardinality: the
validator calls `count-tx-outputs-at-script`, rejects unless the
selected script hash has exactly one output, and states
`OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS`.
After the 2026-06-19 bounded `OUTPUTS OCCURS n` lowering and decoded
selected-hash Blaster constants, this fixture generates a nonrecursive
prepared profile, lowers through
`cabolOutputsAtScriptHashCountBounded`, and is promoted to the strict
smoke proof selector `output-count-accepts`; the Nix-backed proof gate
builds `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`, with the
theorem build reporting `Valid`. Unbounded contracts still keep the
recursive fallback, and `blaster_output_count_predicate_accepts_theorem_test`
remains strict coverage for the predicate-only path.
`blaster_output_count_predicate_accepts_theorem_test` is the strict
proof target for the output-count predicate itself: the validator
accepts unconditionally, the theorem states
`OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS`, the
generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`. This
keeps strict coverage on `cabolOutputsAtScriptHashCount` /
`cabolIntegerEquals` antecedent lowering without reintroducing the
runtime `count-tx-outputs-at-script` preparation bottleneck into
routine proof smoke.
`blaster_output_datum_field_predicate_accepts_theorem_test` extends
that strict predicate-only coverage to
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD ... COUNT ...` with
redeemer-backed expected datum and count operands. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_output_datum_from_predicate_accepts_theorem_test` extends
that strict predicate-only coverage to
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
COUNT ...` with decoder-backed datum fields and a redeemer-backed
replacement operand. The validator accepts unconditionally, the
generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_output_datum_hash_predicate_accepts_theorem_test` extends
that strict predicate-only coverage to
`OUTPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...` with a
selected datum-hash constant. The validator accepts unconditionally,
the generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_output_asset_predicate_accepts_theorem_test` extends that
strict predicate-only coverage to
`OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...` with
selected policy-id and asset-name constants. The validator accepts
unconditionally, the generated UPLC is nonrecursive, and Lake/Blaster
reports `Valid`.
`blaster_script_hash_asset_total_predicate_accepts_theorem_test`
extends strict predicate-only coverage to script-hash-filtered inputs,
reference inputs, and outputs with `CONTAINING ASSET ...
TOTAL-QUANTITY ...` predicates. The validator accepts unconditionally,
the generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_output_address_asset_predicate_accepts_theorem_test` extends
strict predicate-only coverage to
`OUTPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` with a selected
address plus selected policy-id and asset-name constants. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_address_asset_total_predicate_accepts_theorem_test` extends
strict predicate-only coverage to address-filtered inputs, reference
inputs, and outputs with `CONTAINING ASSET ... TOTAL-QUANTITY ...`
predicates. The validator accepts unconditionally, the generated UPLC
is nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_address_datum_hash_predicate_accepts_theorem_test` extends
strict predicate-only coverage to address-filtered inputs, reference
inputs, and outputs with `WITH DATUM-HASH ... COUNT ...` predicates.
The validator accepts unconditionally, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_address_datum_field_predicate_accepts_theorem_test` extends
strict predicate-only coverage to address-filtered inputs, reference
inputs, and outputs with `WITH DATUM-FIELD ... EQUAL TO ... COUNT ...`
and `WITH DATUM-FIELD ... CONSTR-TAG IS ... COUNT ...` predicates. The
validator accepts unconditionally, the generated UPLC is nonrecursive,
and Lake/Blaster reports `Valid`.
`blaster_output_address_lovelace_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...` with a
selected address plus literal lovelace threshold and count operands.
The validator accepts unconditionally, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_output_address_count_predicate_accepts_theorem_test` extends
strict predicate-only coverage to `OUTPUTS AT ADDRESS ... COUNT ...`
with a selected address and literal count operand. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_output_address_lovelace_total_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`OUTPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...` with a
selected address and literal lovelace total operand. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_reference_input_utxo_predicate_accepts_theorem_test` extends
strict predicate-only coverage to `REFERENCE-INPUTS CONTAIN ... COUNT
...` with a selected UTxO reference constant. The validator accepts
unconditionally, the generated UPLC is nonrecursive, and Lake/Blaster
reports `Valid`.
`blaster_input_utxo_predicate_accepts_theorem_test` adds the matching
strict predicate-only coverage for `INPUTS CONTAIN ... COUNT ...` with
a selected UTxO reference constant. The validator accepts
unconditionally, the generated UPLC is nonrecursive, and Lake/Blaster
reports `Valid`.
`blaster_input_asset_predicate_accepts_theorem_test` extends strict
predicate-only coverage to
`INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...` with selected
script hash, policy-id, and asset-name constants. The validator accepts
unconditionally, the generated UPLC is nonrecursive, and Lake/Blaster
reports `Valid`.
`blaster_input_address_count_predicate_accepts_theorem_test` extends
strict predicate-only coverage to `INPUTS AT ADDRESS ... COUNT ...`
with a selected address and literal count operand. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_input_address_lovelace_total_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`INPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...` with a
selected address and literal lovelace total operand. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_input_address_asset_predicate_accepts_theorem_test` extends
strict predicate-only coverage to
`INPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` with a selected
address plus selected policy-id and asset-name constants. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_input_address_lovelace_predicate_accepts_theorem_test` extends
strict predicate-only coverage to
`INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...` with a
selected address plus literal lovelace threshold and count operands.
The validator accepts unconditionally, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_reference_input_asset_predicate_accepts_theorem_test` extends
strict predicate-only coverage to
`REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...`
with selected script hash, policy-id, and asset-name constants. The
validator accepts unconditionally, the generated UPLC is nonrecursive,
and Lake/Blaster reports `Valid`.
`blaster_reference_input_address_count_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`REFERENCE-INPUTS AT ADDRESS ... COUNT ...` with a selected address and
literal count operand. The validator accepts unconditionally, the
generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...` with
a selected address and literal lovelace total operand. The validator
accepts unconditionally, the generated UPLC is nonrecursive, and
Lake/Blaster reports `Valid`.
`blaster_reference_input_address_asset_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`REFERENCE-INPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` with a
selected address plus selected policy-id and asset-name constants. The
validator accepts unconditionally, the generated UPLC is nonrecursive,
and Lake/Blaster reports `Valid`.
`blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`
extends strict predicate-only coverage to
`REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...`
with a selected address plus literal lovelace threshold and count
operands. The validator accepts unconditionally, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`.
`blaster_script_hash_lovelace_predicate_accepts_theorem_test` extends
strict predicate-only coverage to script-hash-filtered inputs,
reference inputs, and outputs with lovelace `AT LEAST ... COUNT ...`
and `TOTAL-QUANTITY ...` predicates. The validator accepts
unconditionally, the generated UPLC is nonrecursive, and Lake/Blaster
reports `Valid`.
`blaster_redeemer_tag_accepts_theorem_test` is now the second strict
validator-backed predicate proof target: it branches on the current
redeemer constructor with `EVALUATE MATCHING`, states
`CURRENT-REDEEMER CONSTR-TAG IS 1 THEN SCRIPT ACCEPTS`, and reaches
Blaster `Valid` under Lake.
`blaster_redeemer_field_tag_accepts_theorem_test` is the third strict
validator-backed predicate proof target: the validator binds the
current redeemer with nested `EVALUATE MATCHING`, accepts only when
redeemer field 1 has constructor tag 2, states
`CURRENT-REDEEMER DATA-FIELD 1 CONSTR-TAG IS 2 THEN SCRIPT ACCEPTS`,
and reaches Blaster `Valid` under Lake. Keep this binder-based shape
for current-redeemer field-tag proofs; an exploratory version that
used `CALL "data-constr-field-data"` on the linkage record name
instead of the matching binder produced a genuine Blaster
counterexample because that procedure path does not currently
constrain exactly the same raw-current-redeemer field as the theorem
predicate.
`blaster_redeemer_field_equals_accepts_theorem_test` is the fourth
strict validator-backed predicate proof target: the validator binds
two raw redeemer fields with `EVALUATE MATCHING`, checks them with
`CALL "data-equals"`, states
`CURRENT-REDEEMER DATA-FIELD 1 EQUAL TO EXPECTED-PAYLOAD OF
EQ-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This gives the first strict proof target for current-redeemer
raw `DATA-FIELD ... EQUAL TO ...` predicates.
`blaster_redeemer_field_compare_accepts_theorem_test` is the fifth
strict validator-backed predicate proof target: the validator binds
the current redeemer's integer payload with `EVALUATE MATCHING`,
accepts only when it is not below the decoded lower bound, states
`CURRENT-REDEEMER DATA-FIELD 1 IS NOT LESS THAN LOWER-BOUND OF
CMP-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This promotes current-redeemer raw `DATA-FIELD ...`
integer-comparison predicates into the strict proof smoke set.
`blaster_redeemer_field_upper_bound_accepts_theorem_test` is the sixth
strict validator-backed predicate proof target: the validator binds
the current redeemer's integer payload with `EVALUATE MATCHING`,
accepts only when it is not above the decoded upper bound, states
`CURRENT-REDEEMER DATA-FIELD 1 IS NOT GREATER THAN UPPER-BOUND OF
BOUND-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This covers the upper-bound side of current-redeemer raw
`DATA-FIELD ...` integer-comparison acceptance proofs.
`blaster_redeemer_equals_accepts_theorem_test` is the seventh strict
validator-backed predicate proof target: the validator compares the
whole raw redeemer with the spending datum via `CALL "data-equals"`,
states `IF SCRIPT ACCEPTS THEN CURRENT-REDEEMER IS EQ-DATUM`, and
reaches Blaster `Valid` under Lake. This covers whole-current-redeemer
equality in the success-implies-predicate direction.
`blaster_policy_id_accepts_theorem_test` is the eighth strict
validator-backed predicate proof target: the minting validator accepts
only when `CURRENT-POLICY-ID` equals the decoder-backed redeemer
policy field, states `CURRENT-POLICY-ID IS EXPECTED-POLICY-ID OF
POLICY-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. The supporting CPS fix treats procedure-level
`CURRENT-POLICY-ID` byte comparisons as Data-backed bytestring
comparisons, unwrapping the preamble-bound `Data.B` value before
`equalsByteString`.
`blaster_spending_utxo_accepts_theorem_test` is the fortieth strict
validator-backed predicate proof target: the spending validator binds
`CURRENT-SPENDING-UTXO` from the V3 `SpendingScript` preamble, accepts
only when it equals selected UTxO `EXPECTED-UTXO`, states
`CURRENT-SPENDING-UTXO IS EXPECTED-UTXO THEN SCRIPT ACCEPTS`, and also
states the equivalent function-derived form using
`CURRENT-SPENDING-UTXO IS FUNCTION CONSTR-DATA(...) THEN SCRIPT
ACCEPTS`. Both reach Blaster `Valid` under Lake. This adds strict
proof coverage for current-spending-UTxO acceptance from selected-UTxO
and Data-function-derived `TxOutRef` assumptions.
`blaster_spending_utxo_input_theorem_test` adds generator regression
coverage for `CURRENT-SPENDING-UTXO IS INPUT n`: the lowered theorem
matches the current V3 `SpendingScript` `ownTxOutRef` against
`txInfoInputs[n]?`, requests the transparent bounded own-input guard, and
Bank-10 generation preserves the fact as
`hSource6IndexedOwnInput : inputOutRef = ownTxOutRef` plus targeted
own-input rewrites. This is syntax/lowering/proof-prelude coverage only;
Bank-10 strict `Valid` remains open.
`blaster_current_datum_accepts_theorem_test` is the forty-fifth strict
validator-backed predicate proof target: the spending validator compares
the whole raw datum and redeemer via `CALL "data-equals"`, states
`IF SCRIPT ACCEPTS THEN CURRENT-DATUM IS EQ-REDEEMER`, and is wired into
the strict smoke gate as `BLASTER_SMOKE_CASES=current-datum-accepts`.
This adds strict proof coverage for whole-current-datum equality in the
success-implies-predicate direction. Evidence recorded 2026-06-14: the
focused command
`BLASTER_SMOKE_CASES=current-datum-accepts,current-datum-fields-accepts
BLASTER_LAKE_TIMEOUT_SECONDS=1200 make test-blaster-smoke-strict` used
the Nix fallback because ambient `lake` was absent, built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for this case,
and the theorem build reported `✅ Valid`.
`blaster_current_datum_fields_accepts_theorem_test` is the forty-sixth
strict validator-backed predicate proof target: the spending validator
matches the raw datum fields, accepts only when field 1 equals field 0,
field 2 is not below a redeemer lower bound, and field 3 has constructor
tag 2, then states those three conditions with
`CURRENT-DATUM DATA-FIELD ...` predicates. It is wired into the strict
smoke gate as `BLASTER_SMOKE_CASES=current-datum-fields-accepts`.
Evidence recorded 2026-06-14: the same focused run used the Nix fallback
because ambient `lake` was absent, built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics` for this case, and the theorem build reported
`✅ Valid`.
Generated Blaster selected-UTxO helpers now hex-decode the tx-id into
binary `ByteString` data, matching runtime `SELECT UTXO-REFERENCE`
semantics; keep the fixture's `PIC X(32) VALUE x"..."` shape as the
regression check for that decision.
The validator body uses field-wise TxOutRef checks because Blaster
preparation currently rejects the simplified Boolean shape produced by
whole-TxOutRef `equalsData`; direct procedure-side TxOutRef
`equalsData` lowering is covered by compiler unit and negative tests.
`blaster_cert_index_accepts_theorem_test` is the ninth strict
validator-backed predicate proof target: the certifying validator
accepts only when `CURRENT-CERT-INDEX` equals the decoder-backed
redeemer integer field, states `CURRENT-CERT-INDEX IS
EXPECTED-CERT-INDEX OF CERT-REDEEMER THEN SCRIPT ACCEPTS`, and reaches
Blaster `Valid` under Lake. This adds strict proof coverage for the
certifying script-purpose preamble bindings.
`blaster_cert_index_compare_accepts_theorem_test` is the thirty-eighth
strict validator-backed predicate proof target: the certifying
validator accepts only when `CURRENT-CERT-INDEX` is not greater than
the decoder-backed redeemer integer field, states `CURRENT-CERT-INDEX
IS NOT GREATER THAN MAX-CERT-INDEX OF CERT-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for certifying script-purpose index integer-comparison
predicates.
`blaster_proposal_index_accepts_theorem_test` is the tenth strict
validator-backed predicate proof target: the proposing validator
accepts only when `CURRENT-PROPOSAL-INDEX` equals the decoder-backed
redeemer integer field, states `CURRENT-PROPOSAL-INDEX IS
EXPECTED-PROPOSAL-INDEX OF PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and
reaches Blaster `Valid` under Lake. This records the selected
script-purpose index binding support for proposing validators and
should not be re-opened without a concrete compiler or Blaster modeling
issue.
`blaster_proposal_index_compare_accepts_theorem_test` is the
thirty-ninth strict validator-backed predicate proof target: the
proposing validator accepts only when `CURRENT-PROPOSAL-INDEX` is not
less than the decoder-backed redeemer integer field, states
`CURRENT-PROPOSAL-INDEX IS NOT LESS THAN MIN-PROPOSAL-INDEX OF
PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for proposing
script-purpose index integer-comparison predicates.
`blaster_stake_credential_key_hash_accepts_theorem_test` is the
eleventh strict validator-backed predicate proof target: the rewarding
validator pattern-matches `CURRENT-STAKE-CRED` as a public-key
credential, accepts only when the nested key hash equals the
decoder-backed redeemer bytes field, states `CURRENT-STAKE-CRED
KEY-HASH IS EXPECTED-STAKE-KEY-HASH OF REWARD-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for rewarding script-purpose preamble bindings and the
stake credential Data shape.
`blaster_stake_credential_script_hash_accepts_theorem_test` is the
twelfth strict validator-backed predicate proof target: the rewarding
validator pattern-matches `CURRENT-STAKE-CRED` as a script credential,
accepts only when the nested script hash equals the decoder-backed
redeemer bytes field, states `CURRENT-STAKE-CRED SCRIPT-HASH IS
EXPECTED-STAKE-SCRIPT-HASH OF REWARD-REDEEMER THEN SCRIPT ACCEPTS`,
and reaches Blaster `Valid` under Lake. This adds strict proof
coverage for the script credential branch of rewarding script-purpose
preamble bindings.
`blaster_voter_committee_script_hash_accepts_theorem_test` is the
thirteenth strict validator-backed predicate proof target: the voting
validator pattern-matches `CURRENT-VOTER` as a committee voter with a
script credential, accepts only when the nested script hash equals the
decoder-backed redeemer bytes field, states `CURRENT-VOTER COMMITTEE
SCRIPT-HASH IS EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER THEN
SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for the nested committee script credential branch
of voting script-purpose preamble bindings.
`blaster_voter_committee_key_hash_accepts_theorem_test` is the
fourteenth strict validator-backed predicate proof target: the voting
validator pattern-matches `CURRENT-VOTER` as a committee voter with a
public-key credential, accepts only when the nested key hash equals the
decoder-backed redeemer bytes field, states `CURRENT-VOTER COMMITTEE
KEY-HASH IS EXPECTED-COMMITTEE-KEY-HASH OF VOTE-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for the nested committee key credential branch of
voting script-purpose preamble bindings.
`blaster_voter_drep_script_hash_accepts_theorem_test` is the
fifteenth strict validator-backed predicate proof target: the voting
validator pattern-matches `CURRENT-VOTER` as a DRep voter with a script
credential, accepts only when the nested script hash equals the
decoder-backed redeemer bytes field, states `CURRENT-VOTER DREP
SCRIPT-HASH IS EXPECTED-DREP-SCRIPT-HASH OF VOTE-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for the nested DRep script credential branch of voting
script-purpose preamble bindings.
`blaster_voter_drep_key_hash_accepts_theorem_test` is the sixteenth
strict validator-backed predicate proof target: the voting validator
pattern-matches `CURRENT-VOTER` as a DRep voter with a public-key
credential, accepts only when the nested key hash equals the
decoder-backed redeemer bytes field, states `CURRENT-VOTER DREP
KEY-HASH IS EXPECTED-DREP-KEY-HASH OF VOTE-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for voting script-purpose preamble bindings and the
nested voter credential Data shape.
`blaster_voter_stake_pool_key_hash_accepts_theorem_test` is the
seventeenth strict validator-backed predicate proof target: the voting
validator pattern-matches `CURRENT-VOTER` as a stake-pool voter,
accepts only when the stake-pool key hash equals the decoder-backed
redeemer bytes field, states `CURRENT-VOTER STAKE-POOL KEY-HASH IS
EXPECTED-STAKE-POOL-KEY-HASH OF VOTE-REDEEMER THEN SCRIPT ACCEPTS`,
and reaches Blaster `Valid` under Lake. This adds strict proof
coverage for the stake-pool voter branch of voting script-purpose
preamble bindings.
`blaster_cert_tag_accepts_theorem_test` is the eighteenth strict
validator-backed predicate proof target: the certifying validator
extracts `CURRENT-CERTIFICATE`'s constructor tag with
`CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-CERTIFICATE
CONSTR-TAG IS EXPECTED-CERT-TAG OF CERT-REDEEMER THEN SCRIPT ACCEPTS`,
and reaches Blaster `Valid` under Lake. This adds strict proof
coverage for the current certificate's raw `Data` shape and tag
predicate.
`blaster_proposal_tag_accepts_theorem_test` is the nineteenth strict
validator-backed predicate proof target: the proposing validator
extracts `CURRENT-PROPOSAL`'s constructor tag with
`CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-PROPOSAL
CONSTR-TAG IS EXPECTED-PROPOSAL-TAG OF PROPOSAL-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for the current proposal's raw `Data` shape and tag
predicate.
`blaster_proposal_action_tag_accepts_theorem_test` is the twentieth
strict validator-backed predicate proof target: the proposing validator
projects `CURRENT-PROPOSAL` field 2 with
`CALL "data-constr-field-data"` to obtain the governance action,
extracts its constructor tag with `CALL "data-constr-tag"`, accepts
only when it equals the decoder-backed redeemer integer field, states
`CURRENT-PROPOSAL ACTION CONSTR-TAG IS EXPECTED-ACTION-TAG OF
PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This proves the typed Blaster governance-action predicate
matches the compiled raw `Data` proposal field projection.
`blaster_stake_credential_tag_accepts_theorem_test` is the
twenty-first strict validator-backed predicate proof target: the
rewarding validator extracts `CURRENT-STAKE-CRED`'s constructor tag
with `CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-STAKE-CRED
CONSTR-TAG IS EXPECTED-STAKE-CRED-TAG OF REWARD-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for the current stake credential's raw `Data` shape and
tag predicate.
`blaster_voter_tag_accepts_theorem_test` is the twenty-second strict
validator-backed predicate proof target: the voting validator extracts
`CURRENT-VOTER`'s constructor tag with `CALL "data-constr-tag"`,
accepts only when it equals the decoder-backed redeemer integer field,
states `CURRENT-VOTER CONSTR-TAG IS EXPECTED-VOTER-TAG OF
VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This adds strict proof coverage for the current voter's raw
`Data` shape and tag predicate.
`blaster_voter_data_field_accepts_theorem_test` is the twenty-third
strict validator-backed predicate proof target: the voting validator
extracts `CURRENT-VOTER` field 0 with
`CALL "data-constr-field-data"`, accepts only when `CALL "data-equals"`
reports that it equals the decoder-backed redeemer data field, states
`CURRENT-VOTER DATA-FIELD 0 EQUAL TO EXPECTED-VOTER-CREDENTIAL OF
VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This adds strict proof coverage for current-voter data-field
equality, not just its raw constructor tag.
`blaster_voter_data_field_compare_accepts_theorem_test` is the
thirty-seventh strict validator-backed predicate proof target: the
voting validator extracts `CURRENT-VOTER` field 0 with `CALL
"data-constr-field-int"`, accepts only when it is not less than the
decoder-backed redeemer integer field, states `CURRENT-VOTER
DATA-FIELD 0 IS NOT LESS THAN VOTER-CREDENTIAL-LOWER-BOUND OF
VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This adds strict proof coverage for current-voter data-field
integer-comparison predicates.
`blaster_proposal_data_field_accepts_theorem_test` is the
twenty-fourth strict validator-backed predicate proof target: the
proposing validator extracts `CURRENT-PROPOSAL` field 1 with
`CALL "data-constr-field-data"`, accepts only when `CALL "data-equals"`
reports that it equals the decoder-backed redeemer data field, states
`CURRENT-PROPOSAL DATA-FIELD 1 EQUAL TO EXPECTED-RETURN-ADDRESS OF
PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for current-proposal
data-field equality, complementing the current-proposal tag and
action-tag acceptance targets.
`blaster_proposal_data_field_compare_accepts_theorem_test` is the
thirty-fourth strict validator-backed predicate proof target: the
proposing validator extracts `CURRENT-PROPOSAL` field 1 with `CALL
"data-constr-field-int"`, accepts only when it is not greater than the
decoder-backed redeemer integer field, states `CURRENT-PROPOSAL
DATA-FIELD 1 IS NOT GREATER THAN PROPOSAL-UPPER-BOUND OF
PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for current-proposal
data-field integer-comparison predicates.
`blaster_proposal_action_data_field_accepts_theorem_test` is the
twenty-fifth strict validator-backed predicate proof target: the
proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
governance action, extracts that action's field 0 with
`CALL "data-constr-field-data"`, accepts only when `CALL "data-equals"`
reports that it equals the decoder-backed redeemer data field, states
`CURRENT-PROPOSAL ACTION DATA-FIELD 0 EQUAL TO
EXPECTED-ACTION-DESTINATION OF PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`,
and reaches Blaster `Valid` under Lake. This adds strict proof coverage
for current-proposal governance-action data-field equality.
`blaster_proposal_action_data_field_compare_accepts_theorem_test` is
the thirty-fifth strict validator-backed predicate proof target: the
proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
governance action, extracts that action's field 0 with `CALL
"data-constr-field-int"`, accepts only when it is greater than the
decoder-backed redeemer integer field, states `CURRENT-PROPOSAL ACTION
DATA-FIELD 0 IS GREATER THAN ACTION-LOWER-BOUND OF PROPOSAL-REDEEMER
THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for current-proposal governance-action data-field
integer-comparison predicates.
`blaster_proposal_action_data_field_tag_accepts_theorem_test` is the
twenty-sixth strict validator-backed predicate proof target: the
proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
governance action, extracts that action's field 0, extracts the nested
field's constructor tag with `CALL "data-constr-tag"`, accepts only
when it equals the decoder-backed redeemer integer field, states
`CURRENT-PROPOSAL ACTION DATA-FIELD 0 CONSTR-TAG IS
EXPECTED-ACTION-DESTINATION-TAG OF PROPOSAL-REDEEMER THEN SCRIPT
ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for current-proposal governance-action data-field
constructor-tag predicates.
`blaster_cert_data_field_accepts_theorem_test` is the twenty-seventh
strict validator-backed predicate proof target: the certifying validator
extracts `CURRENT-CERTIFICATE` field 0 with `CALL
"data-constr-field-data"`, accepts only when `CALL "data-equals"`
reports that it equals the decoder-backed redeemer data field, states
`CURRENT-CERTIFICATE DATA-FIELD 0 EQUAL TO EXPECTED-CERT-PAYLOAD OF
CERT-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This adds strict proof coverage for current-certificate data-field
equality, complementing the current-certificate constructor-tag
acceptance target.
`blaster_cert_data_field_compare_accepts_theorem_test` is the
thirty-third strict validator-backed predicate proof target: the
certifying validator extracts `CURRENT-CERTIFICATE` field 0 with `CALL
"data-constr-field-int"`, accepts only when it is not less than the
decoder-backed redeemer integer field, states `CURRENT-CERTIFICATE
DATA-FIELD 0 IS NOT LESS THAN MIN-CERT-VALUE OF CERT-REDEEMER THEN
SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for current-certificate data-field
integer-comparison predicates.
`blaster_cert_data_field_tag_accepts_theorem_test` is the twenty-eighth
strict validator-backed predicate proof target: the certifying validator
extracts `CURRENT-CERTIFICATE` field 0 with `CALL
"data-constr-field-data"`, extracts that nested field's constructor tag
with `CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-CERTIFICATE
DATA-FIELD 0 CONSTR-TAG IS EXPECTED-CERT-PAYLOAD-TAG OF CERT-REDEEMER
THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for current-certificate data-field constructor-tag
predicates.
`blaster_cert_current_certificate_accepts_theorem_test` is the
forty-first strict proof target: the certifying validator accepts, the
source theorem states `IF SCRIPT ACCEPTS THEN CURRENT-CERTIFICATE IS
CERT-CERTIFICATE`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for the top-level current-certificate linkage
binding itself. Keep this fixture focused on whole-current-certificate
equality; the broader
`blaster_cert_current_certificate_fields_theorem_test` remains a
generation/obligation fixture because its extra field/tag assertions
are not tautologies of the linkage binding.
`blaster_stake_credential_data_field_accepts_theorem_test` is the
twenty-ninth strict validator-backed predicate proof target: the
rewarding validator extracts `CURRENT-STAKE-CRED` field 0 with `CALL
"data-constr-field-data"`, accepts only when `CALL "data-equals"`
reports that it equals the decoder-backed redeemer data field, states
`CURRENT-STAKE-CRED DATA-FIELD 0 EQUAL TO EXPECTED-STAKE-CREDENTIAL OF
REWARD-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid` under
Lake. This adds strict proof coverage for current-stake-cred data-field
equality, complementing its key-hash, script-hash, and constructor-tag
acceptance targets.
`blaster_stake_credential_data_field_compare_accepts_theorem_test` is
the thirty-sixth strict validator-backed predicate proof target: the
rewarding validator extracts `CURRENT-STAKE-CRED` field 0 with `CALL
"data-constr-field-int"`, accepts only when it is greater than the
decoder-backed redeemer integer field, states `CURRENT-STAKE-CRED
DATA-FIELD 0 IS GREATER THAN STAKE-CREDENTIAL-LOWER-BOUND OF
REWARD-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for current-stake-cred
data-field integer-comparison predicates.
`blaster_proposal_data_field_tag_accepts_theorem_test` is the thirtieth
strict validator-backed predicate proof target: the proposing validator
extracts `CURRENT-PROPOSAL` field 1 with `CALL
"data-constr-field-data"`, extracts that nested field's constructor tag
with `CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-PROPOSAL
DATA-FIELD 1 CONSTR-TAG IS EXPECTED-RETURN-ADDRESS-TAG OF
PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for current-proposal
data-field constructor-tag predicates.
`blaster_proposal_current_proposal_accepts_theorem_test` is the
forty-second strict proof target: the proposing validator accepts, the
source theorem states `IF SCRIPT ACCEPTS THEN CURRENT-PROPOSAL IS
PROPOSAL`, and reaches Blaster `Valid` under Lake. This adds strict
proof coverage for the top-level current-proposal linkage binding.
`blaster_stake_credential_data_field_tag_accepts_theorem_test` is the
thirty-first strict validator-backed predicate proof target: the
rewarding validator extracts `CURRENT-STAKE-CRED` field 0 with `CALL
"data-constr-field-data"`, extracts that nested field's constructor tag
with `CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-STAKE-CRED
DATA-FIELD 0 CONSTR-TAG IS EXPECTED-STAKE-CREDENTIAL-TAG OF
REWARD-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
under Lake. This adds strict proof coverage for current-stake-cred
data-field constructor-tag predicates.
`blaster_stake_credential_current_stake_accepts_theorem_test` is the
forty-third strict proof target: the rewarding validator accepts, the
source theorem states `IF SCRIPT ACCEPTS THEN CURRENT-STAKE-CRED IS
REWARD-STAKE-CRED`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for the top-level current-stake-credential
linkage binding.
`blaster_voter_data_field_tag_accepts_theorem_test` is the
thirty-second strict validator-backed predicate proof target: the
voting validator extracts `CURRENT-VOTER` field 0 with `CALL
"data-constr-field-data"`, extracts that nested field's constructor tag
with `CALL "data-constr-tag"`, accepts only when it equals the
decoder-backed redeemer integer field, states `CURRENT-VOTER DATA-FIELD
0 CONSTR-TAG IS EXPECTED-VOTER-CREDENTIAL-TAG OF VOTE-REDEEMER THEN
SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
strict proof coverage for current-voter data-field constructor-tag
predicates.
`blaster_voter_current_voter_accepts_theorem_test` is the forty-fourth
strict proof target: the voting validator accepts, the source theorem
states `IF SCRIPT ACCEPTS THEN CURRENT-VOTER IS VOTE-VOTER`, and
reaches Blaster `Valid` under Lake. This adds strict proof coverage for
the top-level current-voter linkage binding.
The strict smoke script proves the
deadline/time-range acceptance, predicate-only validity-range antecedent
acceptance, function-derived public-key-hash signature predicate
acceptance, redeemer-tag acceptance,
redeemer-field-tag acceptance, redeemer-field-equality acceptance,
redeemer-field integer-comparison acceptance, whole-redeemer equality
safety, current-policy-id acceptance,
selected-policy mint asset-total predicate acceptance,
current-policy mint asset-count / total-quantity / asset-total
predicate acceptance, current-cert-index acceptance,
current-cert-index integer-comparison acceptance,
current-certificate tag acceptance, current-certificate data-field
equality acceptance, current-certificate data-field integer-comparison
acceptance, current-certificate data-field constructor-tag acceptance,
whole-current-certificate linkage equality, current-proposal-index acceptance,
current-proposal-index integer-comparison acceptance,
current-proposal tag acceptance, current-proposal action tag acceptance,
current-proposal action data-field equality acceptance,
current-proposal action data-field integer-comparison acceptance,
current-proposal action data-field constructor-tag acceptance,
current-proposal data-field equality acceptance, current-proposal
data-field integer-comparison acceptance, current-proposal data-field
constructor-tag acceptance, whole-current-proposal linkage equality,
current-stake-cred key-hash acceptance, current-stake-cred script-hash
acceptance, current-stake-cred tag acceptance, current-stake-cred
data-field equality acceptance, current-stake-cred data-field
constructor-tag acceptance, whole-current-stake-cred linkage equality,
value-spent-of-asset and value-paid-to-pubkey function predicate
acceptance, address-value function predicate acceptance, and current-voter
committee script-hash, committee key-hash, DRep script-hash, DRep
key-hash, stake-pool key-hash, and tag acceptance, plus current-voter
data-field equality, constructor-tag acceptance, and whole-current-voter
linkage equality theorems.
Generated theorem
obligations now always include the theorem's `FOR ...` script-purpose
guard plus purpose-specific script shape guards such as the spending
own-input / datum checks; `ASSUME VALID LEDGER CONTEXT` adds the wider
CABOL datum/redeemer linkage-shape assumptions instead of upstream
`validScriptContext`, and also exposes validity-range, signatory,
non-empty-input, spending-own-input, spending datum well-formedness,
current redeemer presence, script-info validity, and the non-balance
`validTxInfo` shape checks through generated wrappers including
`cabolValidInputs`, `cabolValidReferenceInputs`, `cabolValidOutputs`,
`cabolPositiveFee`, `cabolValidMintValue`, `cabolValidWithdrawals`,
`cabolValidRedeemerMap`, `cabolValidDatumMap`, `cabolValidVoterMap`,
`cabolValidTreasuryAmount`, `cabolValidTreasuryDonation`, and
`cabolValidScriptInfo`.
The generated datum/redeemer linkage-shape assumptions now keep broad
root constructor guards for CABOL record shape, but leaf field
presence/type guards are emitted only for fields referenced by theorem
operands or needed to synthesize `... WITH DATUM FROM ...` predicates.
This trims irrelevant filler field guards from obligations such as
output-count acceptance without dropping the root redeemer constructor
guard needed by current-redeemer field predicates; a targeted Lake
rerun of `blaster_redeemer_field_tag_accepts_theorem_test` still
reaches Blaster `Valid`.
The next blocker is proof-friendly transaction balance lowering:
direct `isBalanced`, fee-coverage, and order-based lovelace equality
helper experiments currently hit Blaster's unsupported `Eq` path. This
is separate from theorem-level integer count/total comparisons, which
now avoid direct Prop equality.
Validity-range endpoint theorem predicates now match CABOL's compiled
finite endpoint extraction for `VALIDATE TIME-RANGE`, so
`VALIDITY-RANGE START/END ...` no longer accepts infinite bounds in
generated proofs.
Single-signer and validity-range theorem predicates now read the same
serialized TxInfo fields the compiled UPLC reads: signatories from
TxInfo field 8 and validity range from TxInfo field 7.
The latest validator-backed predicate theorem spike shows that
`blaster_deadline_accepts_theorem_test` can falsify at
`CabolBlaster.Theorems` when generated with `--blaster-prep-fuel 200`,
but reaches `Valid` at prep fuel 10000 for the same source-level
obligation. Treat the 200-fuel counterexample as a CEK fuel-exhaustion
artifact unless it reproduces at a sufficient prep fuel. A 2026-06-15
post-split full proof probe of the richer
`blaster_accepts_from_predicates_theorem_test` at prep fuel 10000,
solver timeout 3, and `BLASTER_LAKE_TIMEOUT_SECONDS=1200` built
`CabolBlaster.Spec`, then timed out with status 124 while building
`CabolBlaster.Prepared`; keep it out of strict smoke until generated
UPLC preparation is reduced or Blaster handles this validator shape
faster.
Direct balance lowering remains deferred because `isBalanced`,
fee-coverage, and order-based lovelace equality helper experiments
still hit Blaster's unsupported `Eq` path, but it is not currently
proven to be the cause of this narrow lowered-fuel falsification.
A 2026-06-07 exploratory run of
`blaster_signature_accepts_theorem_test` with prep fuel 10000 and
solver timeout 3 now builds `CabolBlaster.Obligations` quickly after
the module split, but a full proof run spent several minutes in
`CabolBlaster.Prepared`. A 2026-06-14 rerun built `CabolBlaster.Spec`
but again remained in `CabolBlaster.Prepared` for several minutes;
keep this fixture out of the strict smoke set until preparation is
reduced or Blaster handles the generated validator shape faster.
`blaster_signature_predicate_accepts_theorem_test` is the strict proof
target for the signer predicate itself: the validator accepts
unconditionally, the theorem states
`TRANSACTION SIGNED BY BENEFICIARY-PKH THEN SCRIPT ACCEPTS`, the
generated UPLC is nonrecursive, and Lake/Blaster reports `Valid`. This
keeps strict coverage on the generated `cabolTxSignedBy` antecedent
lowering without reintroducing the runtime `VALIDATE SIGNATURE`
preparation bottleneck into routine proof smoke.
`blaster_signature_bool_function_predicate_theorem_test` is the strict
proof target for theorem-level signature verification function
predicates: the validator accepts unconditionally, the theorem combines
Ed25519, ECDSA secp256k1, and Schnorr secp256k1
`FUNCTION ... IS TRUE/FALSE` antecedents, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`. This keeps strict
coverage on the Prop-level `.ok` / `.error` lowering for Blaster's
signature verification functions without requiring the validator body
to execute signature verification during proof preparation.
`blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`
is the strict proof target for selected-policy mint asset-total
predicates: the minting validator accepts unconditionally, the theorem
states `MINT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET
TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS`, and a companion theorem states
`MINT CONTAINS EXPECTED-POLICY ASSET-COUNT AT LEAST 1 THEN SCRIPT
ACCEPTS`. The generated UPLC is nonrecursive, and Lake/Blaster reports
`Valid`. This keeps strict coverage on
`cabolMintAssetTotalQuantity` / `cabolIntegerEquals` and
`cabolMintPolicyAssetCount` / `cabolIntegerAtLeast` antecedent
lowering for `txInfoMint`.
`blaster_mint_current_policy_predicate_accepts_theorem_test` is the
strict proof target for current-policy mint predicates: the minting
validator accepts unconditionally, the theorems state
`MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT 1 THEN SCRIPT ACCEPTS`,
`MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT AT LEAST 1 THEN SCRIPT
ACCEPTS`,
`MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS`,
and `MINT CONTAINING ASSET CURRENT-POLICY-ID EXPECTED-ASSET
TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS`, the generated UPLC is
nonrecursive, and Lake/Blaster reports `Valid`. This keeps strict
coverage on `cabolMintCurrentPolicyAssetCount`,
`cabolMintCurrentPolicyTotalQuantity`, and
`cabolMintCurrentPolicyAssetTotalQuantity` antecedent lowering through
`ownCurrencySymbol`.
`make test-blaster-strict` now
requires a Lake build and, when `lake` is not on PATH, uses the
repository flake with `nix develop ... --command lake` if `nix` is
available. Plain `make test-blaster` keeps the fast artifact-only
default unless ambient `lake` exists or `USE_NIX_LAKE=1` is set; when
that flag is set, the manifest runner deliberately ignores ambient
`lake` and uses the flake command path.
`make test-blaster-smoke-strict` is the narrower proof gate: it
generates `blaster_true_theorem_test`,
`blaster_deadline_accepts_theorem_test`,
`blaster_range_accepts_theorem_test`, and
`blaster_signature_predicate_accepts_theorem_test`, and
`blaster_output_count_predicate_accepts_theorem_test`, and
`blaster_output_datum_field_predicate_accepts_theorem_test`, and
`blaster_output_datum_from_predicate_accepts_theorem_test`, and
`blaster_output_datum_hash_predicate_accepts_theorem_test`, and
`blaster_output_asset_predicate_accepts_theorem_test`, and
`blaster_transaction_fee_accepts_theorem_test`, and
`blaster_transaction_fee_compare_accepts_theorem_test`, and
`blaster_transaction_fee_upper_bound_accepts_theorem_test`, and
`blaster_redeemer_tag_accepts_theorem_test`, and
`blaster_redeemer_field_tag_accepts_theorem_test`, and
`blaster_redeemer_field_equals_accepts_theorem_test`, and
`blaster_redeemer_field_compare_accepts_theorem_test`, and
`blaster_redeemer_field_upper_bound_accepts_theorem_test`, and
`blaster_redeemer_equals_accepts_theorem_test`, and
`blaster_current_datum_accepts_theorem_test`, and
`blaster_current_datum_fields_accepts_theorem_test`, and
`blaster_policy_id_accepts_theorem_test`, and
`blaster_cert_index_accepts_theorem_test`, and
`blaster_cert_index_compare_accepts_theorem_test`, and
`blaster_cert_tag_accepts_theorem_test`, and
`blaster_cert_data_field_accepts_theorem_test`, and
`blaster_cert_data_field_compare_accepts_theorem_test`, and
`blaster_cert_data_field_tag_accepts_theorem_test`, and
`blaster_cert_current_certificate_accepts_theorem_test`, and
`blaster_proposal_index_accepts_theorem_test`, and
`blaster_proposal_tag_accepts_theorem_test`, and
`blaster_proposal_action_tag_accepts_theorem_test`, and
`blaster_proposal_action_data_field_accepts_theorem_test`, and
`blaster_proposal_action_data_field_compare_accepts_theorem_test`, and
`blaster_proposal_action_data_field_tag_accepts_theorem_test`, and
`blaster_proposal_data_field_accepts_theorem_test`, and
`blaster_proposal_data_field_compare_accepts_theorem_test`, and
`blaster_proposal_data_field_tag_accepts_theorem_test`, and
`blaster_proposal_current_proposal_accepts_theorem_test`, and
`blaster_stake_credential_key_hash_accepts_theorem_test`, and
`blaster_stake_credential_script_hash_accepts_theorem_test`, and
`blaster_stake_credential_tag_accepts_theorem_test`, and
`blaster_stake_credential_data_field_accepts_theorem_test`, and
`blaster_stake_credential_data_field_compare_accepts_theorem_test`, and
`blaster_stake_credential_data_field_tag_accepts_theorem_test`, and
`blaster_stake_credential_current_stake_accepts_theorem_test`, and
`blaster_voter_tag_accepts_theorem_test`, and
`blaster_voter_data_field_accepts_theorem_test`, and
`blaster_voter_data_field_compare_accepts_theorem_test`, and
`blaster_voter_data_field_tag_accepts_theorem_test`, and
`blaster_voter_current_voter_accepts_theorem_test`, and
`blaster_voter_committee_script_hash_accepts_theorem_test`, and
`blaster_voter_committee_key_hash_accepts_theorem_test`, and
`blaster_voter_drep_script_hash_accepts_theorem_test`, and
`blaster_voter_drep_key_hash_accepts_theorem_test`, and
`blaster_voter_stake_pool_key_hash_accepts_theorem_test`, and
`blaster_reference_input_utxo_predicate_accepts_theorem_test`, and
`blaster_input_utxo_predicate_accepts_theorem_test`, and
`blaster_input_asset_predicate_accepts_theorem_test`, and
`blaster_input_address_count_predicate_accepts_theorem_test`, and
`blaster_input_address_lovelace_total_predicate_accepts_theorem_test`, and
`blaster_input_address_asset_predicate_accepts_theorem_test`, and
`blaster_input_address_lovelace_predicate_accepts_theorem_test`, and
`blaster_output_address_asset_predicate_accepts_theorem_test`, and
`blaster_address_asset_total_predicate_accepts_theorem_test`, and
`blaster_address_datum_hash_predicate_accepts_theorem_test`, and
`blaster_address_datum_field_predicate_accepts_theorem_test`, and
`blaster_address_datum_from_predicate_accepts_theorem_test`, and
`blaster_script_hash_datum_from_predicate_accepts_theorem_test`, and
`blaster_script_hash_datum_hash_predicate_accepts_theorem_test`, and
`blaster_output_address_lovelace_predicate_accepts_theorem_test`, and
`blaster_output_address_count_predicate_accepts_theorem_test`, and
`blaster_output_address_lovelace_total_predicate_accepts_theorem_test`, and
`blaster_script_hash_asset_total_predicate_accepts_theorem_test`, and
`blaster_reference_input_asset_predicate_accepts_theorem_test`, and
`blaster_reference_input_address_count_predicate_accepts_theorem_test`, and
`blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`, and
`blaster_reference_input_address_asset_predicate_accepts_theorem_test`, and
`blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`, and
`blaster_script_hash_lovelace_predicate_accepts_theorem_test`, and
`blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`, and
`blaster_mint_current_policy_predicate_accepts_theorem_test`,
sets
`#prep_uplc` fuel to 10000, and requires Lake through the manifest
runner to build
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for all
120 projects, thereby validating one proof-pipeline smoke theorem
plus the current predicate-bearing theorem suite while reporting
whether failures occur in UPLC preparation, source obligations, theorem
proving, or diagnostics. Set
`BLASTER_SMOKE_CASES=deadline-accepts` or a comma-separated subset of
the 120 smoke labels for focused Lake runs during proof work.
Set `BLASTER_SMOKE_CASES=list` to print the generated strict-smoke
label list without requiring a built `cabol` executable or invoking
Lake. Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-lovelace-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all six input, reference-input, and output script-hash lovelace
threshold and total predicate antecedents. Evidence recorded
2026-06-14: a direct manifest run for
`blaster_true_theorem_test` with prep fuel 10000 and solver timeout 3
built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for the `SCRIPT ACCEPTS THEN TRUE`
proof-pipeline baseline. Evidence recorded 2026-06-14: a direct
manifest run for `blaster_signature_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a single-signer predicate antecedent
implying acceptance. Evidence recorded 2026-06-14: a direct manifest
run for `blaster_threshold_signatures_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a threshold-signer-count predicate
antecedent implying acceptance. Evidence recorded 2026-06-14: a direct manifest
run for `blaster_output_count_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for a
script-hash output-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-count-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics` for
`blaster_script_hash_count_predicate_accepts_theorem_test`; the theorem
build reported `✅ Valid` for all three input, reference-input, and
output script-hash count predicate antecedents implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_datum_field_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output datum-field count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_datum_from_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output datum-from count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-datum-from-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output script-hash datum-from
count predicate antecedents.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_datum_hash_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output datum-hash count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-datum-hash-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output script-hash datum-hash
count predicate antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-datum-field-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics` for
`blaster_script_hash_datum_field_predicate_accepts_theorem_test`; the
theorem build reported `✅ Valid` for all six input, reference-input,
and output script-hash datum-field equality/tag count predicate
antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-datum-field-compare-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics` for
`blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test`;
the theorem build reported `✅ Valid` for all six input, reference-input,
and output script-hash datum-field integer-comparison count predicate
antecedents.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_asset_predicate_accepts_theorem_test` with prep fuel
10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output asset-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=script-hash-asset-total-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output script-hash asset-total
predicate antecedents.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_address_asset_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for an
output-address asset-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=address-asset-total-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output address asset-total
predicate antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=address-datum-hash-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output address datum-hash count
predicate antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=address-datum-field-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all six input, reference-input, and output address datum-field
equality/tag count predicate antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=address-datum-field-compare-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics` for
`blaster_address_datum_field_compare_predicate_accepts_theorem_test`;
the theorem build reported `✅ Valid` for all six input, reference-input,
and output address datum-field integer-comparison count predicate
antecedents.
Evidence recorded 2026-06-14:
`BLASTER_SMOKE_CASES=address-datum-from-predicate-accepts
make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
all three input, reference-input, and output address datum-from count
predicate antecedents.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_address_lovelace_predicate_accepts_theorem_test` with
prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output-address lovelace-at-least count predicate antecedent implying
acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_address_count_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an output-address count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_output_address_lovelace_total_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for an output-address lovelace-total
predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_utxo_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for a
reference-input UTxO-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_utxo_predicate_accepts_theorem_test` with prep fuel 10000
and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for an
input UTxO-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_asset_predicate_accepts_theorem_test` with prep fuel
10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for an
input asset-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_address_count_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for an
input-address count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_address_lovelace_total_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for an input-address lovelace-total predicate
antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_address_asset_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for an
input-address asset-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_input_address_lovelace_predicate_accepts_theorem_test` with
prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for
an input-address lovelace-at-least count predicate antecedent implying
acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_asset_predicate_accepts_theorem_test` with prep
fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
`CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
`CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid` for a
reference-input asset-count predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_address_count_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a reference-input-address count predicate
antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a reference-input-address lovelace-total
predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_address_asset_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a reference-input-address asset-count
predicate antecedent implying acceptance.
Evidence recorded 2026-06-14: a direct manifest run for
`blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`
with prep fuel 10000 and solver timeout 3 built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a reference-input-address
lovelace-at-least count predicate antecedent implying acceptance.
Evidence
recorded 2026-06-07: with ambient `lake` absent, the Nix fallback built
`CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
`blaster_deadline_accepts_theorem_test`; the theorem build reported
`✅ Valid`. Evidence recorded 2026-06-14: a direct manifest run for
`blaster_range_accepts_theorem_test` with prep fuel 10000 and solver
timeout 3 built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
build reported `✅ Valid` for a predicate-only validity-range antecedent
implying acceptance. Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=redeemer-tag-accepts` built all four generated Lean
modules for `blaster_redeemer_tag_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-redeemer constructor-tag
acceptance theorem. Evidence recorded 2026-06-07: the same focused
command with `BLASTER_SMOKE_CASES=redeemer-field-tag-accepts` built all
four generated Lean modules for
`blaster_redeemer_field_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-redeemer data-field constructor-tag
acceptance theorem. Evidence recorded 2026-06-07: the same focused
command with `BLASTER_SMOKE_CASES=redeemer-field-equals-accepts` built
all four generated Lean modules for
`blaster_redeemer_field_equals_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-redeemer data-field equality
acceptance theorem. Evidence recorded 2026-06-07: the same focused
command with `BLASTER_SMOKE_CASES=redeemer-field-compare-accepts` built
all four generated Lean modules for
`blaster_redeemer_field_compare_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-redeemer data-field
integer-comparison acceptance theorem. Evidence recorded 2026-06-07:
the same focused command with
`BLASTER_SMOKE_CASES=redeemer-field-upper-bound-accepts` built all
four generated Lean modules for
`blaster_redeemer_field_upper_bound_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-redeemer data-field
upper-bound acceptance theorem. Evidence recorded 2026-06-07: a focused manifest run
built all four generated Lean modules for
`blaster_redeemer_equals_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the whole-current-redeemer equality safety
theorem. Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=policy-id-accepts` built all four generated Lean
modules for `blaster_policy_id_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-policy-id acceptance theorem.
Evidence recorded 2026-06-14: the same focused command with
`BLASTER_SMOKE_CASES=mint-selected-policy-asset-total-predicate-accepts`
built all four generated Lean modules for
`blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`;
the theorem build reported `✅ Valid` for the selected-policy mint
asset-total predicate acceptance theorem.
Evidence recorded 2026-06-14 and extended 2026-06-19: the same focused
command with `BLASTER_SMOKE_CASES=mint-current-policy-predicate-accepts`
built all four generated Lean modules for
`blaster_mint_current_policy_predicate_accepts_theorem_test`; the
theorem build reported `✅ Valid` for current-policy mint asset-count,
asset-count lower-bound, total-quantity, and asset-total predicate
acceptance theorems.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=spending-utxo-accepts` built all four generated
Lean modules for `blaster_spending_utxo_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-spending-UTxO
acceptance theorem. Evidence extended 2026-06-19: the same selector
also proves the function-derived `TxOutRef` theorem that constructs the
expected reference through `CONSTR-DATA` / `LIST-DATA` / `B-DATA` /
`I-DATA`.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=cert-index-accepts` built all four generated Lean
modules for `blaster_cert_index_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-cert-index acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=cert-index-compare-accepts` built all four
generated Lean modules for
`blaster_cert_index_compare_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-cert-index integer-comparison
acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=cert-tag-accepts` built all four generated Lean
modules for `blaster_cert_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-certificate constructor-tag
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=cert-data-field-accepts` built all four generated
Lean modules for `blaster_cert_data_field_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-certificate data-field
equality acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=cert-data-field-compare-accepts` built all four
generated Lean modules for
`blaster_cert_data_field_compare_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-certificate data-field
integer-comparison acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=cert-data-field-tag-accepts` built all four
generated Lean modules for
`blaster_cert_data_field_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-certificate data-field
constructor-tag acceptance theorem.
Evidence recorded 2026-06-14: the same focused command with
`BLASTER_SMOKE_CASES=cert-current-certificate-accepts` built all four
generated Lean modules for
`blaster_cert_current_certificate_accepts_theorem_test`; the theorem
build reported `✅ Valid` for whole-current-certificate linkage
equality. A broader attempt to promote
`blaster_cert_current_certificate_fields_theorem_test` built
`Prepared` and `Obligations` but was correctly falsified at
`CabolBlaster.Theorems`, because its additional field/tag assertions
are not implied by the top-level current-certificate linkage binding.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-index-accepts` built all four generated
Lean modules for `blaster_proposal_index_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-proposal-index
acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=proposal-index-compare-accepts` built all four
generated Lean modules for
`blaster_proposal_index_compare_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-proposal-index
integer-comparison acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-tag-accepts` built all four generated
Lean modules for `blaster_proposal_tag_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-proposal
constructor-tag acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-action-tag-accepts` built all four
generated Lean modules for
`blaster_proposal_action_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-proposal governance-action
constructor-tag acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-action-data-field-accepts` built all
four generated Lean modules for
`blaster_proposal_action_data_field_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-proposal governance-action
data-field equality acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-action-data-field-compare-accepts` built
all four generated Lean modules for
`blaster_proposal_action_data_field_compare_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-proposal
governance-action data-field integer-comparison acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=proposal-action-data-field-tag-accepts` built all
four generated Lean modules for
`blaster_proposal_action_data_field_tag_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-proposal governance-action
data-field constructor-tag acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=proposal-data-field-accepts` built all four
generated Lean modules for
`blaster_proposal_data_field_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-proposal data-field equality
acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=proposal-data-field-compare-accepts` built all
four generated Lean modules for
`blaster_proposal_data_field_compare_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-proposal data-field
integer-comparison acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=proposal-data-field-tag-accepts` built all four
generated Lean modules for
`blaster_proposal_data_field_tag_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-proposal data-field
constructor-tag acceptance theorem.
Evidence recorded 2026-06-14: the focused command with
`BLASTER_SMOKE_CASES=proposal-current-proposal-accepts` built all four
generated Lean modules for
`blaster_proposal_current_proposal_accepts_theorem_test`; the theorem
build reported `✅ Valid` for whole-current-proposal linkage equality.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-key-hash-accepts` built all four
generated Lean modules for
`blaster_stake_credential_key_hash_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-stake-cred key-hash
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-script-hash-accepts` built all
four generated Lean modules for
`blaster_stake_credential_script_hash_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-stake-cred
script-hash acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-tag-accepts` built all four
generated Lean modules for
`blaster_stake_credential_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-stake-cred constructor-tag
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-data-field-accepts` built all
four generated Lean modules for
`blaster_stake_credential_data_field_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-stake-cred data-field
equality acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-data-field-compare-accepts` built
all four generated Lean modules for
`blaster_stake_cred_data_field_compare_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-stake-cred data-field
integer-comparison acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=stake-credential-data-field-tag-accepts` built all
four generated Lean modules for
`blaster_stake_credential_data_field_tag_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-stake-cred data-field
constructor-tag acceptance theorem.
Evidence recorded 2026-06-14: the focused command with
`BLASTER_SMOKE_CASES=stake-credential-current-stake-accepts` built all
four generated Lean modules for
`blaster_stake_credential_current_stake_accepts_theorem_test`; the
theorem build reported `✅ Valid` for whole-current-stake-credential
linkage equality.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-committee-script-hash-accepts` built all
four generated Lean modules for
`blaster_voter_committee_script_hash_accepts_theorem_test`; the
theorem build reported `✅ Valid` for the current-voter committee
script-hash acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-committee-key-hash-accepts` built all four
generated Lean modules for
`blaster_voter_committee_key_hash_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-voter committee key-hash
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-drep-script-hash-accepts` built all four
generated Lean modules for
`blaster_voter_drep_script_hash_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-voter DRep script-hash
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-drep-key-hash-accepts` built all four
generated Lean modules for
`blaster_voter_drep_key_hash_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-voter DRep key-hash acceptance
theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-stake-pool-key-hash-accepts` built all four
generated Lean modules for
`blaster_voter_stake_pool_key_hash_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-voter stake-pool key-hash
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-tag-accepts` built all four generated Lean
modules for `blaster_voter_tag_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-voter constructor-tag
acceptance theorem.
Evidence recorded 2026-06-07: the same focused command with
`BLASTER_SMOKE_CASES=voter-data-field-accepts` built all four
generated Lean modules for
`blaster_voter_data_field_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-voter data-field equality
acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=voter-data-field-compare-accepts` built all four
generated Lean modules for
`blaster_voter_data_field_compare_accepts_theorem_test`; the theorem
build reported `✅ Valid` for the current-voter data-field
integer-comparison acceptance theorem.
Evidence recorded 2026-06-08: the same focused command with
`BLASTER_SMOKE_CASES=voter-data-field-tag-accepts` built all four
generated Lean modules for
`blaster_voter_data_field_tag_accepts_theorem_test`; the theorem build
reported `✅ Valid` for the current-voter data-field constructor-tag
acceptance theorem.
Evidence recorded 2026-06-14: the focused command with
`BLASTER_SMOKE_CASES=voter-current-voter-accepts` built all four
generated Lean modules for
`blaster_voter_current_voter_accepts_theorem_test`; the theorem build
reported `✅ Valid` for whole-current-voter linkage equality.
Use that target for
routine strict proof CI; reserve
`make test-blaster-strict` for the full generated spec/obligations
matrix once the Lake build is allowed to fetch the pinned proof
dependencies.

## Deferred items (multi-session, not blocking)

### Compiler ergonomics

- **DEBT-D2 — Desugaring pass refactor.** Major refactor, low
  value at current scale.

### Midnight property harness

- **Rotating-seed / sharded property CI leg.** The generated
  property runner's 119-scenario rotation is indexed by
  `(seed + iteration) mod 119`, and every standard (seed, count)
  window covers only a small slice — the R11
  `digestBinding.missingDigestFields` defect sat at scenario index 0,
  reachable from no default window (default seed 51888 needs
  iteration 115; the R10 seed 51984 is what surfaced it). A CI leg
  that rotates the seed per run (or shards the scenario space) would
  give full rotation coverage over time. Suggested by mus in the R11
  report; recorded by the controller 2026-09-29. The R11 preamble
  pin (`Static_readiness` executed explicitly, seed/count-independent)
  covers the demonstrated instance meanwhile.

### Recently shipped (was deferred)

- **CABOL syntax UX round.** Shipped in commits `112ba2b`,
  `2b6d921`, `97f0197`, and `298bc7e`: numeric separators,
  `USAGE DATA`, `USAGE BPS`, optional dummy context records,
  helper `FUNCTION` aliases, `ASSERT ... BECAUSE`,
  `ASSERT CONTINUING OUTPUT ...`, `VALIDATE SIGNATURES ... AT LEAST`,
  and ignored `EVALUATE MATCHING` binders.
- **EXT2 — threshold-sig helper CALL.** Shipped as
  `CALL "count-signatures-in" USING present signer ... RETURNING n`.
  The USING list is fixed-arity by pair count: each present flag
  of `1` requires the corresponding signer to appear in
  `txInfo.signatories`, then increments the returned count.
  `multisig_rotation` now uses the helper, and
  `test/contracts/count_signatures_in_test.cabol` covers the
  focused shape.
- **GAP-L10 repeated-use source-map distinction.** The source-map
  printer now receives split use-site locations and advances a
  per-name use-location queue for source-level `Var` spans. This
  fixes the old "same identifier in two statements maps to one
  statement forever" behavior without a full CPS AST location
  refactor. Intra-statement token-level distinction can still be
  improved later if an editor workflow needs it.
- **O0/O1/O3 execution-unit visibility.** `scripts/bench_opt_levels.sh`
  and `make bench-opt-levels` compile/evaluate representative
  contracts at O0, O1, and O3. `bench/opt-levels-baseline.txt`
  records the current table.
- **Parser conflict audit.** `docs/PARSER-CONFLICTS.md` now matches
  the current Menhir output: 3 shift/reduce states, 6
  reduce/reduce states, 162 reduce/reduce conflicts total, with
  8 representative explained blocks documented as intentional /
  benign under current tests.
- **Map iteration / Map lookup.** Shipped in commits
  `015042d` (MAP-OF + MAP-NAME(KEY) lookup), `3d1fa94`
  (PERFORM VARYING K, V IN MAP iteration), and `6b92777`
  (conway_treasury_propose demo). Self-documenting MAP-OF
  declaration form. Two equivalent iteration spellings:
    - `PERFORM VARYING K, V IN MAP ... END-PERFORM` — the
      preferred COBOL-native form (extends the existing
      PERFORM VARYING family).
    - `FOR EACH K, V IN MAP ... END-FOR` — modern-syntax
      alias added as a parser-level desugaring to the same
      `PerformVaryingMap` AST. Both produce identical UPLC.
  Per-iteration unwrap uses the declared key/value types.
  Conway treasury demo proves the end-to-end story.
- **Constr pattern matching.** Shipped in `ac674a9` as
  EVALUATE MATCHING WHEN CONSTR N (binds) — sugar over the
  data-constr-tag + data-constr-field-* CALL family with
  PIC-driven leaf-unwrap. multi_shape_vault demo lands a
  three-shape datum in one validator.
- **Bounded single-signer signature validation for Blaster.** Shipped
  2026-06-19: when a contract declares
  `FIELD-INDEX SIGNATORIES OCCURS n TIMES`, single-signer
  `VALIDATE SIGNATURE` lowers to a finite scan over that declared
  bound, and generated theorem predicates use
  `cabolTxSignedByBounded n`. This keeps CTF-02 nonrecursive while
  retaining the recursive fallback for unbounded contexts.
- **Source-map byte-literal preservation.** Shipped 2026-06-20: the
  span-based source-map printer now emits byte strings as interleaved
  lowercase hex, matching the normal UPLC printer. Compact
  `--source-map` output no longer corrupts script-hash literals by
  emitting all high nibbles before all low nibbles; `test_phase6`
  covers the regression.

### Deferred todo list

- **Batch `--parallel` (decision D-4, DEF-F-06).** Removed 2026-09-28:
  the flag was accepted by the CLI but nothing ever read
  `batch_options.parallel`, so `cabol batch --parallel` silently
  promised concurrency it never delivered. Re-implement only as real
  parallel batch compilation (worker pool over the discovered file
  list, per-file exit-code honesty preserved, output-collision check
  kept up front), and only with measured wall-clock value on this
  host — the controller scheduling law (`dune build -j 1`, serialized
  heavyweight gates) still governs when it may run.
- **DAO treasury workflow follow-ups.** The current product slice
  connects treasury-withdrawal proposal creation, token-gated DRep
  voting, and proposal-coupled treasury execution, with a shell
  walkthrough driver in `scripts/plutonomy_dao_treasury_walkthrough.sh`.
  Deferred follow-up: replace the hand-built shell Data fixtures with
  a reusable multi-script transaction harness once that harness exists.
- **Hydra fleshout.** See dedicated section below.
- **Compiler debt.** Keep DEBT-D2 and GAP-L10B deferred until the
  current architecture becomes a drag on real feature work.
- **Future contract categories.** Keep the backlog below as a source
  of representative production shapes, not as release blockers.
- **Invariant-0 Cardano CTF CABOL corpus status.** Treat
  `https://github.com/Invariant-0/cardano-ctf` as the source corpus
  for the CTF transcode track. Source checked 2026-06-15: the upstream
  repository currently lists the original challenge folders
  `00_hello_world` through `10_king_of_cardano` plus the bank-series
  folders `bank_00_core_invariant` through `bank_13_almost_there`.
  Status as of 2026-07-22: local CTF-01 through CTF-10 and bank-00
  through bank-13 transcriptions carry in-file Blaster defect theorems.
  CTF-01 through CTF-10 have strict focused/Nix `Valid` proof evidence.
  Bank manifests are fully in-source Blasterized and nonrecursive;
  bank-00, bank-02, bank-03, bank-06, bank-11, bank-12, and bank-13 are
  strict `Valid`; bank-01, bank-04, bank-05, and bank-07 through bank-10
  remain open for strict proof closure. Bank-00's earlier strict SMT
  `Falsified` replay is superseded by the tightened exploit theorem and
  2026-07-22 `Valid` proof evidence. A 2026-07-06
  fully indexed Bank-07 run builds `Spec`, prep-CEK `Prepared`, and
  `Obligations`, then times out only in `CabolBlaster.Theorems`, so keep
  Bank-07 classified as proof-search after source Blasterization. A
  fresh 2026-07-16 current-stack Bank-07 replay with the latest
  productized frame-list/environment/`runSteps`/Nat-literal support still
  times out only in `CabolBlaster.Theorems` after the full 1200s cap, and
  a trace-only copy leaves six final residual `isSuccessful` branches.
  A same-day optimizer-trace scratch identified the prepared prop as
  `cabolRunDataListOpResidual 9789 ... op=2` over the private
  `txInfoInputsToListData.go✝` worker; private-worker and known-term CEK
  destructuring patches compiled and reduced trace volume but did not
  close the theorem. Keep Bank-07 on deeper prepared CEK/value-output
  acceptance-bridge work, not source Blasterization or a narrow mapper
  patch. Keep
  `00_hello_world`
  skipped as the non-defect warmup, and keep the upstream folder audit as the
  guard for regressions and future upstream additions. Any newly-added
  upstream challenge folder still requires either a local CABOL
  transcription with an in-source Blaster defect theorem or a documented
  reason why that challenge is not yet representable.
  `make audit-cardano-ctf` checks that every local defect
  transcription carries an in-file `VERIFICATION DIVISION` /
  `BLASTER SECTION` theorem, closes it with `END-THEOREM`, uses the
  defect-proof direction `THEN SCRIPT ACCEPTS.`, is generated by
  `scripts/test_blaster.sh`, and compiles each transcription with
  `cabol compile --blaster`; the audit parses the generated
  `manifest.json` and verifies it records the same source file,
  theorem name, defect direction, `THEN SCRIPT ACCEPTS` conclusion,
  source location, Lean theorem metadata, declaration entry, and
  diagnostics entry.
  `make test-blaster-ctf-strict` is the dedicated strict proof driver
  for this corpus. It uses the same upstream-to-local mapping as the
  audit, accepts `BLASTER_CTF_CASES=list` or a comma-separated focused
  label list, compiles each selected `.cabol` file with `--blaster`,
  and asks the manifest runner to build `CabolBlaster.Prepared`,
  `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
  `CabolBlaster.Diagnostics`. Keep this as the authoritative proof
  gate for CTF defect theorems, while continuing to tune
  `BLASTER_CTF_PREP_FUEL`, `BLASTER_CTF_SOLVER_TIMEOUT`, and
  `BLASTER_LAKE_TIMEOUT_SECONDS` as Blaster preparation performance
  improves. Generated Blaster projects now also include
  `CabolBlaster.Optimize`, a non-proof diagnostic module that runs
  each theorem through Blaster's `only-optimize` pass so the prepared
  proof shape can be inspected without requiring solver closure. For
  lowerer/proof-shape triage, the driver also accepts
  `BLASTER_CTF_TARGETS` as a comma-separated Lake target override;
  for example, `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations`
  checks generated source obligations without requiring the slower
  prepared UPLC theorem target. `make test-blaster-ctf-obligations`
  is the named gate for that source-obligation subset, and
  `make test-blaster-ctf-optimize` builds only the optimization
  diagnostic target. The matching `*-nix` Make targets reuse the
  flake-built Lean dependency closure and proof tools. Set
  `BLASTER_CTF_CASES=...` for focused runs and
  `BLASTER_CTF_WORKDIR=...` when warming or reusing a generated Lake
  project. When a CTF Lake target fails, the strict driver now prints
  the CABOL source path, generated Blaster project path,
  `proofPreparation` profile, including UPLC byte/line/builtin counts,
  and source theorem name / location / conclusion from
  `manifest.json`; this keeps preparation timeouts and theorem-goal
  failures triageable from the failing CI log.
  `make test-blaster-ctf-prep-cek-nix` is the named local Blaster
  CEK/proof fast-path profile; it keeps the default CTF runner unchanged
  while setting `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a
  default 1200-second Lake timeout. `make test-blaster-ctf-01-nix`
  through `make test-blaster-ctf-10-nix`, plus
  `make test-blaster-bank-00-nix` through
  `make test-blaster-bank-13-nix`, are focused wrappers over that
  profile. The CTF wrappers and bank-00/bank-02/bank-03/bank-06/
  bank-11/bank-12/bank-13 currently have strict `Valid` prep-CEK
  evidence; the other bank wrappers make the remaining strict
  proof-closure probes directly runnable.
  `make test-blaster-ctf-nix` and
  `make test-blaster-ctf-obligations-nix` are the preferred CTF proof
  gates when using the flake-built Lean dependency closure: they build
  `.#blaster-lean-deps` and `.#blaster-proof-tools`, then pass
  `BLASTER_NIX_DEPS`, the pinned `lake` path, and the store-backed
  solver/tool `PATH` to the same CTF driver.
  The default target list remains the full strict proof gate.
  Historical CTF-02 pre-closure notes follow; they are superseded by the
  bounded-signatories strict `Valid` run at the end of this paragraph.
  A 2026-06-19 focused run of
  `BLASTER_CTF_CASES=ctf-02-vesting BLASTER_LAKE_TIMEOUT_SECONDS=300
  make test-blaster-ctf-obligations-nix` realized the Nix dependency
  closure, generated the CABOL Blaster project, and built both
  `CabolBlaster.Spec` and `CabolBlaster.Obligations`.
  A subsequent 2026-06-19 full strict run of the same CTF vesting case
  with `make test-blaster-ctf-nix` reached `CabolBlaster.Theorems`
  using Z3 4.16.0 from `.#blaster-proof-tools`, then failed with
  unsolved Blaster/Lean proof goals. At that time, this was classified
  as a proof-shape or tactic-strength blocker, not an environment,
  source-lowering, or dependency-cache blocker.
  Follow-up focused runs narrowed the blocker: the minimal
  `range-end-after-accepts` strict smoke fixture for `VALIDATE
  VALIDITY-RANGE END IS AFTER ...` built `CabolBlaster.Spec`,
  `Prepared`, `Obligations`, and `Theorems` under the same pinned proof
  tools and reported `Valid`, while a temporary
  minimal `VALIDATE SIGNATURE ...` accepts theorem timed out in
  `CabolBlaster.Prepared` after 240 seconds and a temporary
  signature-plus-end-after theorem reached `CabolBlaster.Theorems` but
  failed with unsolved goals. At that point, CTF-02 was classified as
  blocked on the signature/list-membership prepared-proof bridge or
  preparation cost, not on the end-after validity-range predicate.
  A later 2026-06-19 focused current-HEAD run, after the landed theorem
  syntax/cache work, generated `/tmp/cabol-ctf02-current.blaster` and
  built `CabolBlaster.Spec`, `CabolBlaster.Prepared`, and
  `CabolBlaster.Obligations` through the Nix-backed dependency closure;
  `CabolBlaster.Theorems` still failed with an unsolved Blaster goal.
  Temporary proof-shape experiments split the combined source/valid
  context hypothesis before invoking Blaster and added local definitional
  facts for TxInfo field 7 (`txInfoValidRange`) and field 8
  (`txInfoSignatories` serialized via `txInfoSignatoriesToListData`);
  neither discharged the prepared-program proof. CABOL now emits the
  corresponding projection and source-predicate-to-TxInfo-field bridge
  lemmas in generated `Spec.lean`, but that CTF-02 full
  `CabolBlaster.Theorems` target still failed, so the then-current gap
  was beyond simply naming those facts. Clearing
  `cabolValidSignatories` and `cabolValidTxRange` made Blaster falsify
  the reduced theorem, confirming those ledger-validity predicates are
  necessary bridge assumptions rather than removable context noise. That
  pre-closure CTF-02 gap was therefore a deeper bridge between the
  source-level signature/range predicates and Blaster's prepared UPLC
  data-walker/interval encoding, not a stale environment, missing Nix
  dependency, missing theorem arithmetic syntax, or simple theorem-script
  unfolding issue.
  Later 2026-06-19 signature theorem predicates were tightened from
  generic Lean `List.contains` to an explicit recursive `equalsData`
  list-membership helper so generated `TRANSACTION SIGNED BY ...`
  hypotheses mirror the validator's `VALIDATE SIGNATURE` data-list
  walk more closely. A focused CTF-02 scratch proof with that helper
  built `CabolBlaster.Spec`, `Prepared`, and `Obligations`, but
  `CabolBlaster.Theorems` still failed with unsolved proof goals; the
  then-current blocker was deriving the prepared validator path from the
  source-level recursive membership/range hypotheses.
  A follow-up 2026-06-19 pass generated projection lemmas in
  `CabolBlaster.Obligations` for bundled theorem hypotheses, individual
  valid-context assumptions, and individual source predicates. The
  CTF-02 generated `CabolBlaster.Obligations` target typechecks under
  the Nix-backed Blaster toolchain with those lemmas, so manual proof
  work can now cite named theorem hypotheses directly. This did not
  discharge the strict CTF-02 theorem; the then-current gap was still the
  prepared UPLC data-walker/interval proof bridge, not theorem
  hypothesis bundling.
  The runtime single-signer `VALIDATE SIGNATURE` lowering now delegates
  membership to the shared `PListContains` CPS primitive instead of
  hand-emitting its own fix-combinator walker, so ordinary list
  membership expressions and signature validation use the same lowering
  hook. Generated signature validators still classify as
  `recursive-list-walker` because `PListContains` expands to recursive
  UPLC with `nullList`/`headList`/`tailList`/`equalsData`; this is a
  semantics-preserving consolidation, not a proof-preparation fix.
  A 2026-06-19 strict Nix rerun of `ctf-02-vesting` after this
  consolidation built `CabolBlaster.Prepared` and
  `CabolBlaster.Obligations`, then failed in `CabolBlaster.Theorems`
  with unsolved goals and `proofPreparation:
  phase=recursive-list-walker, recursiveUplc=True,
  recursiveListWalker=True`.
  A 2026-06-19 regenerated CTF-02 Blaster project also built the new
  `CabolBlaster.Optimize` target through the Nix-backed dependency
  closure. The target completed successfully and reported Blaster's
  expected `Undetermined` optimization diagnostic for
  `EARLY-WINDOW-CAN-UNLOCK`; use it to inspect the prepared theorem
  shape while treating `CabolBlaster.Theorems` as the authoritative
  proof gate.
  A later 2026-06-19 generator cleanup made source-level Blaster
  predicates read typed `TxInfo` fields directly where possible:
  `TRANSACTION SIGNED BY ...` now applies the recursive
  `cabolDataListContains` helper to
  `txInfoSignatoriesToListData ctx.scriptContextTxInfo.txInfoSignatories`,
  and validity-range predicates / `FUNCTION TX-VALID-FROM/TO()` read
  `ctx.scriptContextTxInfo.txInfoValidRange` directly. Generated
  `Spec.lean` also includes nil/cons simp lemmas for the CABOL Data
  membership helper and signatory Data-list encoding. Focused scratch
  proof-shape attempts with explicit signatory-list induction,
  `by_cases` empty-list splits, and context destructuring still left
  at least one CTF-02 theorem branch unsolved. The strict Nix gate
  again built `Prepared` and `Obligations`, then failed in
  `CabolBlaster.Theorems` with the same `recursive-list-walker`
  preparation profile. The remaining work is a real reusable bridge
  from source-level recursive membership hypotheses to the prepared
  validator path, not another source-field extraction cleanup.
  A follow-up 2026-06-19 bounded-signatories pass closed this path for
  single-signer contracts that declare
  `FIELD-INDEX SIGNATORIES OCCURS n TIMES`. Runtime
  `VALIDATE SIGNATURE` now lowers to an unrolled
  `PNullList` / `PHeadList` / `PEqualsData` / `PTailList` scan over
  the declared bound, and generated Blaster predicates use
  `cabolTxSignedByBounded n` so the source hypothesis and prepared
  validator shape match. Regenerating `ctf_02_vesting_defect.cabol`
  with prep fuel 10000 and solver timeout 3 produces a nonrecursive
  proof-preparation profile, and the Nix-backed manifest runner builds
  `CabolBlaster.Spec`, `CabolBlaster.Prepared`,
  `CabolBlaster.Obligations`, and `CabolBlaster.Theorems`; the theorem
  build reports `Valid`. Keep threshold signatures and no-OCCURS
  signature validation on the deferred recursive-list proof-preparation
  track; they are no longer blockers for the CTF-02 vesting defect
  proof.
  A 2026-06-19 follow-up added a bounded
  `FIELD-INDEX INPUTS OCCURS 1 TIMES` context field to
  `bank_06_free_mint_extra_account_token_defect.cabol`, letting the
  runtime bank-input check and source theorem predicate share
  `cabolInputsAtScriptHashCountBounded 1`. Regenerating
  `bank-06-free-mint` now produces a nonrecursive proof-preparation
  profile, and the focused strict Nix gate builds
  `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
  build reports `Valid`. `make test-blaster-bank-06-nix` is the focused
  wrapper for this gate. Bank 06 is therefore no longer on the
  recursive-list preparation blocker track.
  A 2026-07-01 bank proof pass added explicit bounded witness metadata
  to the remaining bank fixtures. All bank-00 through bank-13 manifests
  now report `proofPreparation: phase=nonrecursive,
  recursiveUplc=False, recursiveListWalker=False`. Bank 03 was then
  tightened with direct account input/output count and output-balance
  comparison premises and proved strict `Valid` under
  `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`, and the normal
  1200s Lake timeout; `make test-blaster-bank-03-nix` is the focused
  wrapper for that gate. Bank 00, bank 01, bank 05, bank 07, bank 08, and
  bank 09 are nonrecursive and now build `Prepared`, `Obligations`, and
  `Diagnostics` under the residualized prep profile, but
  `CabolBlaster.Theorems` times out after 1200s for each case.
  Bank 04 and bank 05 now carry the runtime account-balance transition
  equation in their theorem witnesses by adding bank input lovelace and
  the expected zero account continuation balance relation. Fresh
  non-theorem targets build with nonrecursive profiles, but warmed
  `CabolBlaster.Theorems` runs still time out after 300s for both.
  Bank 01 now additionally carries the validator's real
  balance-transition witnesses in its source theorem: account input
  balance, bank input/output lovelace, updated-account equality, and
  non-negative updated balance. A later source pass kept exact account
  input/output counts but lowered the four account datum-field witnesses
  to `COUNT AT LEAST 1`, matching the exploit witness shape without
  unnecessary exact field cardinality. Fresh generated non-theorem
  targets build for a nonrecursive 83,567-byte / 1,027-line /
  151-builtin profile, but warmed `CabolBlaster.Theorems` still times
  out after 300s. Scratch generated-theorem probes that simplified the
  arithmetic facts and cleared owner-change witness facts before final
  `blaster` also timed out after 300s, so keep bank 01 classified as
  theorem-side proof-search/bridge work rather than missing
  Blasterization. A later current-HEAD residual-list reducer rerun at
  `/tmp/cabol-bank01-current-residual-list` rebuilt `Prepared`,
  `Obligations`, and `Diagnostics` for the same nonrecursive profile,
  but `CabolBlaster.Optimize` timed out after 1200s before theorem
  replay. The next Bank 01 pass should start with optimizer/proof-shape
  diagnostics under the current reducer. A fresh
  `/tmp/cabol-bank01-opt-trace` run with `BLASTER_LAKE_OPT_TRACE=1`
  rebuilt the traced local Blaster checkout, then a warmed direct
  pinned-Lake `CabolBlaster.Optimize` replay timed out after 600s. The
  last complete profile snapshot reached `progress@32349000`, with
  about 9.65M implicit-argument app visits, 9.58M explicit-argument app
  visits, 5.96M function-propagation calls / 5.43M misses, and 2.97M
  opaque-recursive fallback visits. The next implementation pass should
  target optimizer cache behavior or repeated opaque-fallback traversal
  for this bounded datum/value-read shape. Do not promote a naive global
  Expr-key `funPropagation?` result cache: a scratch generated-checkout
  prototype compiled, but after 128s of Lean time it reached only
  `progress@1636000` on the same Bank 01 optimize path and was slower
  than the uncached baseline. A follow-up head-sampler patch to
  `BLASTER_LAKE_OPT_TRACE` writes `cabol-opaque-fallback.log`; a 240s
  Bank 01 scratch run reached `progress@14722000` with 1.35M
  opaque-fallback visits. The 335 sampled fallback events were mixed:
  `List.cons` (53), `<fvar>` (41), `Data.Constr` (19), `Nat.add` /
  `Environment.NonEmptyEnvironment` / `Not` (16 each), `Data.List`
  (14), and `Eq` / `Nat.sub` (13 each). Treat the next pass as
  structural CEK/data constructor traversal work, not a one-head
  CABOL-helper fast path. A later scratch theorem module that inserted
  `try simp_all` before final `blaster` still timed out after 300s.
  Inspecting the prepared constant showed the Bank 01 proof starts as
  `cabolRunDataListOpResidual ... 2` over the V3
  `txInfoInputsToListData` worker, with full `ctx` / `txInfo` data
  captured in the CEK environment. A public mapper-list split scratch
  was not promotable: the internal worker name is not stable source
  syntax, and splitting the public mapper before generated input/output
  destructors broke the later generated variable names. A scratch
  positive-result cache for CABOL `toData` reductions in the generated
  Blaster checkout compiled and improved optimizer throughput, but
  `CabolBlaster.Optimize` still timed out after 240s at about
  `progress@26715000`, and after a fresh 600s run at about
  `progress@49794000` with 4.56M opaque-fallback visits. Final samples
  still hit CEK environment frames, `Data.Constr` / `Data.List`, and
  full-`TxInfo` field mappers such as signatories, withdrawals,
  proposals, and input/output list mappers. Do not promote the `toData`
  cache alone; target structural CEK-environment/data-constructor
  compaction or a mapper residual bridge next. A 2026-07-03 scratch
  public TxInfo mapper bridge then added local Blaster proof-fastpath
  recognition for V1/V2/V3 public mapper families covering inputs,
  outputs, certs, withdrawals, datum maps, signatories, and proposals.
  A fresh `/tmp/cabol-bank01-txinfo-mapper-bridge` run confirmed the
  expanded patch compiles in `OptimizeApp` and builds generated
  `Spec`, `Prepared`, and `Obligations`, but generated
  `CabolBlaster.Optimize` still timed out after 1200s. Do not spend the
  next Bank-01 pass on another public mapper-name expansion.
  A 2026-07-03 scratch
  continuation-reducer probe in `/tmp/cabol-bank01-continuation-scratch`
  recognized direct `cabolContinueValue` states whose top stack is the
  concrete lazy `IfThenElse` pattern and whose selected branch is a
  delayed constant. It compiled, but `CabolBlaster.Optimize` still timed
  out: a 300s direct run reached `progress@29034000`, and a warmed 600s
  direct run also timed out after the profile log rolled through
  multiple optimizer phases, with the final saved phase ending near
  `progress@17841000`. Saved profile samples show `opaqueFallback=0` and
  remaining cost in broad application traversal, so do not promote that
  shallow continuation reducer by itself.
  A later `BLASTER_LAKE_OPT_TRACE=1` diagnostic now samples
  `InitOptimizeExpr`, implicit-app, and explicit-app traversal heads into
  `cabol-app-traversal.log`. A preserved
  `/tmp/cabol-bank01-app-trace` workspace reached generated
  `CabolBlaster.Optimize` and timed out after 600s at
  `progress@28825000` with 9.00M init visits, 8.60M implicit app visits,
  8.53M explicit app visits, 5.32M function-propagation calls / 4.84M
  misses, and 2.65M opaque fallback visits. The 2,181 app samples were
  dominated by concrete `List.cons`, CEK environment, and `Data.*`
  constructor/list/map/value heads; TxInfo mapper workers were present
  but much lower. Keep the next Bank-01 implementation pass focused on
  structural CEK-environment / concrete Data constructor compaction, not
  another public mapper-name bridge.
  A later compact-app probe kept exact `IsData.toData` applications over
  unused V3 `TxInfo` tail projections compact before explicit-argument
  traversal. It still timed out in `CabolBlaster.Optimize` after 2400s
  at `progress@73989000`, with samples led by `List.cons`, CEK
  `Environment.NonEmptyEnvironment`, and `Data.Constr`; `toData` was no
  longer dominant. A second CEK-frame/environment compact experiment was
  reverted because it pushed the optimizer into generic `runSteps` /
  `step.match_3` fuel reduction. Do not promote either scratch patch;
  keep the next Bank-01 implementation pass on structural Data/list/CEK
  environment traversal without re-entering generic CEK execution.
  A later scratch pair-list mapper bridge in
  `/tmp/cabol-bank01-app-trace` extended the local Blaster
  proof-fastpath to V2/V3 `...ToListPairData` mapper families and
  compiled, but `CabolBlaster.Optimize` still timed out after 600s:
  the final saved profile reached about `progress@49493000`, with
  samples still led by `List.cons`, CEK environments, `Data.Constr`,
  and lower-count TxInfo mapper workers. A follow-up
  mapper-preserves-null fastpath recognized the
  `cabolRunDataListOpResidual ... 2` null-test shape over known mapper
  applications and case-split on the mapper's source list; it also
  compiled, but a 600s replay still timed out at about
  `progress@47964000` (`List.cons`, CEK environment, and `Data.Constr`
  remained dominant). Do not promote either mapper bridge or null-only
  fastpath by itself; keep the next Bank-01 pass on structural
  Data/list/CEK traversal.
  A later broad structural compact scratch patch in the same workdir
  skipped recursive optimization of already-built `List.cons`, Data
  constructors, CEK values, environments, and selected CEK frames before
  application-argument traversal. The patch compiled and made
  `CabolBlaster.Optimize` fail quickly instead of timing out, but the
  optimized shape was invalid for Blaster's downstream constant
  translator: `mkCstLet` rejected preserved `OfNat.ofNat Int 2`, and a
  follow-up literal-normalizing variant still rejected preserved
  `OfNat.ofNat Nat 2`. Do not promote broad early structural compaction
  without a complete literal/constant normalization story; the next
  Bank-01 pass should either compact a narrower proven-safe payload or
  normalize structural payloads to the forms Blaster's translator expects.
  A 2026-07-04 mapper-residual bridge probe in
  `/tmp/cabol-bank01-mapper-residual` extended the local Blaster monadic
  residual hook for `cabolRunDataListOpResidual` op 0/1 over known TxInfo
  data-list mapper applications. It preserved the original mapper for
  tail reconstruction, synthesized `IsData.toData` from the explicit
  source element type, and compiled `Blaster.Optimize.Rewriting.OptimizeApp`,
  but a warmed generated `CabolBlaster.Optimize` replay still timed out
  after 600s after rebuilding `Spec` and `Obligations`. The replay was
  not opt-traced and copied `cabol-*.log` files in the workspace are
  stale. Do not promote the op 0/1 mapper residual bridge alone; keep the
  next Bank-01 pass on structural CEK/data-constructor/app-traversal
  scale, not source Blasterization.
  A fresh 2026-07-04 strict/prep-CEK Bank-01 recheck in
  `/tmp/cabol-bank01-current-proof/bank-01-deposit.blaster` rebuilt the
  current nonrecursive 83,567-byte / 1,027-line / 151-builtin profile
  through `Spec`, `Prepared`, and `Obligations`; strict
  `CabolBlaster.Theorems` timed out after the full 1200s Lake cap, and
  direct warmed `CabolBlaster.Optimize` timed out under a 900s shell cap
  with no `Optimize.olean`. Keep Bank-01 on structural optimizer /
  proof-shape scale after preparation, not generated source,
  CEK-preparation, or final-SMT-only work. A fresh 2026-07-08
  current-stack focused run in
  `/tmp/cabol-bank01-current-20260708/bank-01-deposit.blaster` rebuilt the
  86,899-byte / 1,069-line / 157-builtin profile through `Spec`, prep-CEK
  `Prepared`, and `Obligations`; strict `Theorems` still timed out after
  the full 1200s Lake cap, and a warmed direct `Optimize` split timed out
  under 300s with no `.olean`. Do not spend the next Bank-01 pass on a
  plain fresh replay; target structural optimizer/proof-shape reduction.
  A same-workspace 2026-07-08 retry of broad early structural compaction
  under the current `OfNat` literal support compiled the patched
  `OptimizeApp`/`Basic` modules, but direct `CabolBlaster.Optimize` still
  timed out under a 300s cap after rebuilding through `Spec`, prep-CEK
  `Prepared`, and `Obligations`, again with no `Optimize.olean`. The old
  immediate `mkCstLet` rejection is gone, but the broad constructor-head
  skip still is not enough; the next implementation pass should be narrower
  than global structural app compaction or should introduce explicit
  structural sharing/normalization that preserves downstream translator
  expectations. A fresh 2026-07-15 current-stack Bank-01 optimize trace in
  `/private/tmp/cabol-bank01-current-trace-20260715/bank-01-deposit.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the
  nonrecursive 86,899-byte / 1,069-line / 157-builtin profile, then
  timed out in generated `CabolBlaster.Optimize` after 300s. The last
  complete profile reached `progress@29971000` and is dominated by
  `List.cons`, Data constructor/list/map wrappers, CEK
  environments/frames, and TxInfo projection payloads. Keep Bank-01 on
  the same structural optimizer/proof-shape track as Bank-04/05/10; do
  not spend the next pass on source Blasterization, broad constructor-head
  skipping, public mapper-name recognition, or a plain replay. A
  same-workspace 2026-07-15 scratch added a frame-list-only compact guard
  for `List.cons`/`List.nil` over `PlutusCore.UPLC.CekMachine.Frame`; it
  compiled and improved the 300s profile to `progress@45118000` but still
  produced no `Optimize.olean`. A runner follow-up productized the
  frame-list guard as reusable optimizer support and a fresh generated
  Bank-01 replay compiled the patched Blaster optimizer plus `Spec`,
  prep-CEK `Prepared`, and `Obligations`, but still timed out in
  `CabolBlaster.Optimize` under a 180s cap. Adding a symbolic TxInfo
  serializer pre-recursion guard to the known-case/projection sweeps also
  compiled in scratch, but the combined scratch timed out at
  `progress@41582000`, below the frame-list-only run. Treat the
  frame-list guard as support and the TxInfo pre-recursion guard as a
  negative control; the next implementation pass needs broader structural
  sharing or a representation-level reduction that avoids repeatedly
  traversing full Data/list/CEK/TxInfo payloads.
  A fresh non-reused current-run Bank-01 workspace
  `/private/tmp/cabol-bank01-next-20260715/bank-01-deposit.blaster`
  compiled patched Blaster dependencies but timed out in
  `CabolBlaster.Prepared` under a 180s cap; a direct replay of
  `CabolBlaster.Prepared` under a 300s cap also timed out with no
  `Prepared.olean`. Keep Bank-01 on prep/optimizer structural scale; do
  not route it to final-theorem work until that structural payload is
  reduced.
  A later fresh current-run replay in
  `/private/tmp/cabol-bank01-current-run-20260715b/bank-01-deposit.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
  in generated `CabolBlaster.Optimize` under 300s at
  `progress@35159000`. The current hot heads are CEK execution shapes
  (`step.match_3`, `evaluateBuiltinFunction.match_1`,
  `ifBoundOtherwiseError`, `runSteps`, and `runSteps.match_1`), not the
  older broad Data-list lead. A scratch exact
  `ifBoundOtherwiseError.match_1` / direct-app reducer compiled with an
  `optimizeAppAux` hook but still timed out under 300s; do not promote it
  alone. The next Bank-01 pass should design a broader CEK
  step/builtin/runSteps residual strategy.
  Bank 07 now carries the corresponding deposit-flow/account-balance
  runtime guards in its theorem witness: bank input/output lovelace,
  non-negative bank delta, updated-account equality, and non-negative
  account balance. Its fresh non-theorem targets build with a
  nonrecursive profile, but warmed `CabolBlaster.Theorems` still times
  out after 300s. A later bank-07 source-pruning pass removed proof-only
  config reference-input, owner-datum, and zero-mint assumptions plus
  matching unused metadata; fresh `Prepared`, `Obligations`, and
  `Diagnostics` still build for its nonrecursive 132,205-byte /
  1,606-line / 235-builtin profile. A later source pass kept the exact
  account input/output counts but lowered both account datum-field
  witnesses to `COUNT AT LEAST 1`; warmed `CabolBlaster.Theorems` still
  times out after 300s. A fresh `/tmp/cabol-bank07-opt-current`
  current-HEAD run rebuilt `Spec`, `Prepared`, and `Obligations` for the
  same profile, but `CabolBlaster.Optimize` timed out after 600s before
  theorem replay. Classify Bank 07 with the Bank 01-style optimizer-scale
  queue before spending another pass on theorem replay. A later
  `/tmp/cabol-bank07-datum-current` bounded split scratch probe confirmed
  the current theorem already emits input/output datum splits, then tried
  splitting the second input, second/third outputs, their addresses, and
  their inline datums before final proof search. The branch-wide
  `rename_i` variant failed with "too many variable names provided"; the
  `rcases` variant hit Lean's 200k-heartbeat `whnf` limit; and a scratch
  `set_option maxHeartbeats 0` rerun still timed out under 300s. Do not
  retry broad bounded-spine splitting without a lighter branch-local lemma
  or a materially different residual shape. A later fresh
  `/private/tmp/cabol-bank07-opt-trace-next` optimizer trace rebuilt
  non-theorem targets for the same profile, then timed out in
  `CabolBlaster.Optimize` after 600s. The final complete profile reached
  `progress@15004000` with 4.70M init visits, 4.47M implicit app visits,
  4.43M explicit app visits, 2.78M function-propagation calls / 2.50M
  misses, and 1.38M opaque fallbacks; app samples are led by `List.cons`,
  CEK `NonEmptyEnvironment`, and `Data.Constr`. Keep Bank 07 on
  structural CEK/data-constructor optimizer scale.
  A 2026-07-06 fully indexed Bank-07 run in
  `/tmp/cabol-bank07-fully-indexed-20260706` removed the aggregate
  script-count, asset-total, and datum-count source witnesses from the
  exploit theorem. It built `Spec`, prep-CEK `Prepared`, and
  `Obligations` for the same nonrecursive 132,205-byte / 1,606-line /
  235-builtin profile, then timed out in `CabolBlaster.Theorems` after
  the full 1200s Lake cap. Treat Bank 07 as final theorem/proof-search
  work after indexed source Blasterization.
  A later 2026-07-06 Bank 07 source repair restored the exact
  bank/account output-count witnesses while preserving the indexed
  asset, datum, and lovelace witnesses. The fresh
  `/tmp/cabol-bank07-indexed-counts-20260706` run still built `Spec`,
  prep-CEK `Prepared`, and `Obligations`, then timed out only in
  `CabolBlaster.Theorems` after the full 1200s cap. A residual trace
  leaves six final branches, and a manual redeemer-field split scratch
  also timed out under 240s, so keep the next Bank 07 pass focused on a
  smaller branch-local proof bridge rather than broad redeemer splitting.
  A follow-up scratch pass in the same preserved workspace tried
  count-disjunction projection around the indexed output facts, targeted
  redeemer accessor simplification, and indexed-script rewrites through
  the final goal. These variants compiled or reached final proof search,
  but all real theorem attempts still timed out under 300s. Do not
  promote those theorem-prelude variants; the next Bank 07 step should be
  a prepared-residual/acceptance bridge for the remaining `isSuccessful`
  tail. A 2026-07-08 list-normalized trace in
  `/tmp/cabol-bank07-codex-20260707` removed direct
  `cabolRunDataListOpResidual` terms but still leaves six
  `isSuccessful` branches below twelve
  `cabolContinueValue 9789 ... Bool false` continuations. Scratch
  one-step `RightApplicationOfValue` and delayed-`ifThenElse`
  continuation bridges both compiled, rebuilt through `Spec`,
  prep-CEK `Prepared`, and `Obligations`, and still timed out under a
  300s theorem cap with no `.olean`; do not spend the next Bank 07 pass
  on shallow continuation-frame stepping. Target the broader prepared
  CEK/value-output tail instead. A fresh 2026-07-15 env-compaction replay
  in
  `/private/tmp/cabol-bank07-env-runner-20260715/bank-07-no-mint-no-problem.blaster`
  built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, then timed out only in `CabolBlaster.Theorems` after
  300s with no theorem/optimize `.olean`; the trace still reached
  `progress@38848000` and 1254 `runSteps.match_1` reduce-match samples.
  Keep the next Bank 07 pass on a prepared CEK/value-output semantic
  bridge, not another plain env-compaction replay. A follow-up
  2026-07-16 guarded `runSteps.match_1` / `Bool.ifThenElse` CEK-state
  distribution helper compiled and built `CabolBlaster.Optimize` in
  `/tmp/cabol-bank07-ifmatch2-20260716` with `Optimize.olean` present,
  lowering the optimize-only profile to `total=148314`, but warmed
  `CabolBlaster.Theorems` still exited 124 after the full 1200s cap
  with no `Theorems.olean` and a final theorem profile at
  `progress@50039000`. Treat that helper as reusable normalization, not
  strict Bank 07 proof closure.
  Bank 08 now carries bank input lovelace, updated-account equality, and
  non-negative account balance in its theorem witness. Its fresh
  non-theorem targets build with a nonrecursive profile, but warmed
  `CabolBlaster.Theorems` still times out after 300s. A later bank-08
  source-pruning pass removed proof-only config reference-input,
  owner-datum, and zero-mint assumptions plus matching unused metadata;
  a later output-field pass kept the two-account-input datum witness
  exact but lowered the single account-output datum-field witness to
  `COUNT AT LEAST 1`. Fresh
  `/tmp/cabol-bank08-lower-bound-field` non-theorem targets build for
  its nonrecursive 194,591-byte / 2,348-line / 335-builtin profile, with
  a 13-source-hypothesis / 28-valid-context-hypothesis / 257-line
  generated theorem, but warmed `CabolBlaster.Theorems` still times out
  after 300s.
  A later current-HEAD Bank-08 optimizer check rebuilt `Spec`,
  `Prepared`, and `Obligations`; the warm rerun replayed `Prepared`
  quickly, but `CabolBlaster.Optimize` timed out under 180s. A source
  variant that lowered the exact account-input datum-field witness to
  `COUNT AT LEAST 1` rebuilt `Obligations` but still timed out in warm
  `Optimize`, so keep Bank-08 on optimizer/proof-shape work rather than
  promoting that input-datum lower-bound as a standalone fix.
  A later fresh Bank-08 optimizer trace with `BLASTER_LAKE_PREP_CEK=1`,
  `BLASTER_LAKE_OPT_TRACE=1`, and a 600s Lake timeout rebuilt `Spec`,
  `Prepared`, and `Obligations`, then timed out in
  `CabolBlaster.Optimize` at `progress@23978000`. The samples are led by
  `List.cons`, CEK environment constructors, and Plutus data
  constructors, matching the structural optimizer-scale class already
  seen in Bank 04 and Bank 07. A theorem-tail scratch that cleared the
  unused attacker-address token equality still timed out in warmed
  `CabolBlaster.Theorems` under 600s. Keep Bank-08 on structural
  optimizer/proof-shape work.
  A 2026-07-06 source pass rewrote Bank 08 to the same indexed
  asset-total predicate family as Bank 07, removing the remaining
  aggregate asset-total and datum-count theorem witnesses. No fresh full
  strict Bank-08 proof run has been promoted from that rewrite yet, so
  keep it on strict proof closure rather than source Blasterization.
  A fresh `/tmp/cabol-bank08-fully-indexed-20260706` run after that
  rewrite built `Spec`, prep-CEK `Prepared`, and `Obligations`, then
  timed out only in `CabolBlaster.Theorems` after the full 1200s Lake
  cap. Bank 08 now also carries the exact bank/account output-count
  witnesses for validator alignment. A fresh post-count-restoration
  strict run in `/tmp/cabol-bank08-counts-proof-20260706` rebuilt
  generated source, prep-CEK `Prepared`, and `Obligations` for the same
  nonrecursive 194,591-byte / 2,348-line / 335-builtin profile, then
  timed out only in `CabolBlaster.Theorems` after the full 1200s cap.
  A trace-only theorem copy leaves six residual branches, and an adapted
  count-projection scratch also timed out under 300s. Treat Bank 08 like
  Bank 07: prepared-residual/acceptance-bridge work after source-witness
  repair, not missing Blasterization or another theorem-prelude count
  projection. A later productized `LessThanInteger` CEK builtin fast path
  compiled in the generated Blaster checkout, and a fresh
  `/tmp/cabol-bank08-less-than-fastpath/bank-08-self-collision.blaster`
  run rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the
  199,928-byte / 2,413-line / 341-builtin nonrecursive profile, but
  `CabolBlaster.Theorems` still timed out after 1200s with no
  `Theorems.olean`. Keep that patch as reusable CEK proof support, not
  Bank 08 closure. A 2026-07-08 explicit list-normalized trace in the
  current-run workspace removes direct `cabolRunDataListOpResidual`
  terms but still leaves six `isSuccessful` branches below twelve
  `cabolContinueValue 9785` anchors; the matching normalized theorem
  timed out under a 300s cap with no `.olean`. Do not spend the next
  Bank 08 pass on mapper/list normalization; target the broader prepared
  CEK/value-output continuation tail shared with Bank 07. A same-workspace
  op-2 nonempty residual success-proposition helper compiled in
  `OptimizeApp`, but copied theorem target
  `CabolBlaster.TheoremsOp2Success` still timed out under a 300s cap after
  `Prepared` with no `.olean`, so do not promote that shallow residual
  helper either. A later exact `.prop` / `dsimp` trace in
  `/tmp/cabol-bank08-exact-dsimp-trace-20260716d.log` exposes six
  `isSuccessful` goals over op-2 `cabolRunDataListOpResidual 9785` and
  the private V3 `txInfoInputsToListData.go` worker. A guarded
  generated-runner helper now normalizes recognized TxInfo data-list
  mapper/worker arguments in `cabolRunDataListOpResidual` states, but a
  fresh `/tmp/cabol-bank08-residual-norm2-20260716` replay still times
  out in warmed `CabolBlaster.Theorems` after the full 1200s cap with no
  `Theorems.olean`, despite `CabolBlaster.Optimize` building. Do not
  promote shallow mapper/residual normalization as the Bank 08 bridge.
  A fresh 2026-07-15 env-compaction replay in
  `/private/tmp/cabol-bank08-env-runner-20260715/bank-08-self-collision.blaster`
  built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, then timed out only in `CabolBlaster.Theorems` after
  300s with no theorem/optimize `.olean`; the trace still reached
  `progress@41364000` and 1167 `runSteps.match_1` reduce-match samples.
  Keep Bank 08 on the same prepared CEK/value-output bridge as Bank 07,
  not another plain env-compaction replay.
  Bank 02 now keeps exact account input and account output counts while
  using lower-bound account datum-field hypotheses (`COUNT AT LEAST 1`).
  The exact account-output count is intentional because
  `read-output-datum-field-*` reads the first matching script output;
  allowing extra account outputs can make the source theorem weaker
  than the validator path. A later source-pruning pass removed the
  redundant whole-datum continuation witness; the bank total and
  attacker-payment witnesses remain present. It builds `Prepared`,
  `Obligations`, and `Diagnostics`, but `CabolBlaster.Theorems` still
  times out. After the later payout lower-bound pass,
  `/tmp/cabol-bank02-lower-bound-input-field` builds `Prepared`,
  `Obligations`, and `Diagnostics` for a nonrecursive 83,895-byte /
  1,030-line / 159-builtin profile, with a 9-source-hypothesis /
  32-valid-context-hypothesis / 271-line generated theorem, but warmed
  `CabolBlaster.Theorems` still times out after 300s. A scratch
  generated theorem probe that cleared
  non-runtime branch/input/bank/payout facts before `blaster` also
  timed out after 300s. A fresh `/tmp/cabol-bank02-exact-output` run
  with the exact account-output count builds the same nonrecursive
  profile through `Prepared`, `Obligations`, and `Diagnostics`; warmed
  `CabolBlaster.Theorems` still timed out after 300s. A later
  `/tmp/cabol-bank02-pruned-whole-datum` run after whole-datum pruning
  also builds non-theorem targets for the same profile and shrinks the
  generated theorem to 8 source hypotheses / 240 lines, but warmed
  `CabolBlaster.Theorems` still times out after 300s. A later
  positive-only bounded `COUNT AT LEAST` lowering probe shrank Bank-02
  and Bank-00 source hypotheses and kept non-theorem targets passing,
  but both bank theorem targets still timed out after 300s, and closed
  CTF-08 regressed to a 1200s `CabolBlaster.Theorems` timeout. Do not
  promote that lowering unless the CTF-08 strict proof remains `Valid`.
  A Bank-02 exact datum-field/whole-datum `COUNT 1` source probe also
  rebuilt non-theorem targets but still timed out in `Theorems`, so keep
  datum-field witnesses lower-bound.
  A 2026-07-03 current-HEAD Bank-02 recheck in
  `/tmp/cabol-bank02-next-proof` rebuilds the same nonrecursive
  83,895-byte / 1,030-line / 159-builtin profile; warmed
  `CabolBlaster.Optimize` completes in 1.3s with `Undetermined`, while
  warmed `CabolBlaster.Theorems` still times out under 180s. Scratch
  generated-theorem edits that unfold script-address helpers and split
  output datum-field cases prune simple impossible branches, but the
  patched theorem still times out, and a naive deeper output-tail split
  hits Lean tactic naming errors. Do not promote those edits alone; at
  that checkpoint, Bank-02 remained theorem/proof-shape work, not
  optimizer-build scale or missing source Blasterization.
  A later fresh `/tmp/cabol-bank02-clean-head` HEAD regeneration rebuilt
  `Spec`, `Prepared`, `Obligations`, and `Optimize`; `Optimize` completed
  in 3.9s with `Undetermined`. A scratch theorem edit that only split the
  current redeemer still timed out under 240s. Moving the split after the
  existing input/output/datum splits and exposing the redeemer
  `Data.Constr` field spine for fields 0 through 3 hit Lean's
  200k-heartbeat `whnf` limit, and a `set_option maxHeartbeats 0`
  scratch rerun still timed out under 240s. Do not promote broad
  redeemer field-spine splitting as a standalone Bank-02 fix. A later
  selected-output bridge copied the exact account-output selector into the
  lower-bound datum-field witnesses after the existing splits; it first
  failed on unsupported multi-hypothesis `split at`, then with the split
  narrowed and local address/datum helper unfolding it left large residual
  selector branches and hit Lean max recursion depth in branch
  simplification. Do not promote the selected-output bridge as a
  standalone generator fix. A clean regenerated long-baseline rerun of
  `/tmp/cabol-bank02-clean-head` replayed the warm non-theorem targets in
  6.6s (`Optimize`: `Undetermined`), then timed out in clean
  `CabolBlaster.Theorems` under a 900s shell cap after replaying
  `Prepared` and without Lean tactic errors. Keep Bank-02 classified as
  proof-shape/search, not a short-timeout artifact.
  A later output-0 bridge in
  `/tmp/cabol-bank02-theorem-trace/bank-02-mutual-exclusion.blaster`
  forced output 0 to be the account-script continuation with matching
  balance and owner datum fields. The direct theorem proved the five
  non-spending script-purpose branches but still left `SpendingScript`
  unsolved after optimizer `total=12062801`; a generated-prelude variant
  carrying the same witnesses through the main theorem simplification
  timed out under a 600s shell cap before any Blaster proof marker. Do
  not promote indexed output-0 witnesses as a standalone Bank-02 fix.
  A later fresh current-HEAD `/tmp/cabol-bank02-current-probe`
  regeneration rebuilds `Spec`, `Obligations`, `Diagnostics`, and fast
  `Optimize` under `BLASTER_LAKE_PREP_CEK=1`, then tests three bounded
  output-tail theorem variants. Guarded `rename_i` tail splitting still
  fails with Lean naming errors and a deterministic `whnf` heartbeat;
  explicit length alternatives expose branch-local unsolved goals before
  the shared proof tail; and a `case cons` version reaches the shared
  proof tail but times out under a 600s shell cap before any Blaster
  proof marker. Keep Bank-02 off the bounded-output-tail-splitting track
  unless paired with a materially different spending-path bridge.
  A later scratch owner-datum bridge in
  `/tmp/cabol-bank02-clean-head/bank-02-mutual-exclusion.blaster`
  unfolded `cabolData_owner_pkh_of_account_datum`,
  `cabolDatumBytesPathField`, `cabolDatumPathField`, and
  `cabolDataPathField` around the existing `ownDatum` split. A stronger
  variant also split `cabolDatumPathField [1] ctx` before destructuring
  `ctx`, using the bytes-field validity hypothesis to force the owner
  datum field branch. Both variants elaborated into the proof path, but
  the first timed out under 240s and the direct field split also timed
  out under 240s. Do not promote the owner-datum bridge alone; Bank-02
  still needs a materially different theorem-side proof-shape bridge.
  A later fresh `/tmp/cabol-bank02-next-strict` focused strict run with
  `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
  timeout rebuilt `Spec`, `Prepared`, and `Obligations`, then timed out
  in `CabolBlaster.Theorems`; the manifest remained nonrecursive at
  83,895 bytes / 1,030 lines / 159 builtins. A scratch finite
  selected-output lemma in `/tmp/cabol-bank02-clean-head` compiled and
  derives a combined selected account-output field witness from the
  exact account-output selector plus the two lower-bound field
  witnesses. Importing that lemma into the theorem and carrying the
  combined witness through the generated simplification path still timed
  out under a 600s theorem cap. Do not promote the finite
  selected-output lemma alone. A follow-up
  `/tmp/cabol-bank02-selected-clear` scratch copy tested the
  generator-level variant by deriving the compact selected-output
  witness, clearing the three broad output source hypotheses, and
  simplifying later splits with only the compact witness plus
  bank/payment facts. The helper module compiled and direct Lake replayed
  `Prepared`, but `CabolBlaster.Theorems` again timed out under a 600s
  cap while compiling the theorem module. Do not promote selected-output
  clearing as a standalone generator change; Bank-02 still needs a
  materially different spending-path theorem layout or proof bridge.
  A later recheck in
  `/tmp/cabol-bank02-helper-unfold/bank-02-mutual-exclusion.blaster`
  proved the finite selected-output helper and cleared the broad output
  source hypotheses before structural simplification, but the
  trace-only final-tail run broadened the residual trace to 27
  post-split branches versus the 11-branch helper-unfold baseline. Do
  not promote selected-output witness/clearing as a standalone bridge;
  it increases the residual proof surface without proving progress.
  A later generated contradiction-pruning pass adds `try contradiction`
  immediately after the output/own/input datum structural splits. In
  `/tmp/cabol-bank02-current-codex/bank-02-mutual-exclusion.blaster`
  this reduces the trace-only residual from 11 branches to 2. The real
  final `blaster` tail still times out under 600s, a branch-local split
  of the exact account-output count fact widens the trace to 4 branches,
  and late clearing of the bank-output/payment facts times out before
  trace output. Keep the contradiction pruning, but target the remaining
  two multi-output spending branches with a stronger bridge. A
  follow-up timeout probe with `blaster (timeout: 30)` still timed out
  under a 900s shell cap, and a fresh exact-field source probe changed
  the two account-output datum-field witnesses to `COUNT 1` without
  reducing the trace below 2 branches or closing the real theorem under
  600s. Keep the datum-field witnesses lower-bound; do not spend the next
  pass on solver-budget tuning or exact field counts. A later
  ABI-preserving literal exploit-witness probe kept the redeemer fields
  declared but changed only the theorem-side bank-output and
  attacker-payout witnesses to `TOTAL-QUANTITY 0` and
  `WITH LOVELACE AT LEAST 1000000`; warmed non-theorem targets built
  (`Spec` 22s, `Prepared` 8.0s, `Obligations` 9.1s, `Optimize` 14s /
  `Undetermined`), but the direct `CabolBlaster.Theorems` run still
  timed out under a 900s cap after replaying `Prepared`. Do not promote
  literal exploit witnesses alone.
  A fresh 2026-07-04 strict recheck in
  `/tmp/cabol-bank02-current-proof/bank-02-mutual-exclusion.blaster`
  rebuilt `Spec`, `Prepared`, and `Obligations`; warmed
  `CabolBlaster.Optimize` completed in 6.1s with `Undetermined`, while
  strict `CabolBlaster.Theorems` still timed out after the full 1200s
  Lake cap. Keep Bank-02 classified as theorem/SMT proof-search work
  after optimization. A later `/tmp/cabol-bank02-natmatch` rerun with the
  productized Nat-literal direct matcher kept `Spec`/`Obligations` green
  and warmed `CabolBlaster.Optimize` fast (`Undetermined` in 3.9s), but
  warmed `CabolBlaster.Theorems` still timed out under a 300s shell cap.
  A later `/private/tmp/cabol-bank02-bridge-codex` scratch pass extracted
  the two account-output datum-field source facts into local conjuncts
  before final proof search, but the theorem still timed out under a 300s
  shell cap. A
  `/private/tmp/cabol-bank02-helper-test/bank-02-mutual-exclusion.blaster`
  runtime-facts helper proved the finite bridge from
  `hSource4`/`hSource5`/`hSource6` to bounded account-output count plus
  first-account-output field facts, but wiring those facts into the
  theorem still timed out under a 600s shell cap after replaying
  `Prepared`. Trace-only helper output stayed at 3 residual branches, and
  splitting the helper `if` facts with `omega` widened the trace to 11
  branches. Do not promote simple source-field extraction, the
  Bank-02-specific runtime-facts helper, or helper-fact splitting alone.
  A later indexed-output predicate pass added singular output witnesses
  plus generated inline-datum field splitting; Bank-02 now pins output 0
  account continuation, output 1 bank script output, and output 2
  attacker payout with indexed predicates. Fresh
  `/tmp/cabol-bank02-indexed-field-split/bank-02-mutual-exclusion.blaster`
  built `Spec`, `Prepared`, and `Obligations`, then strict
  `CabolBlaster.Theorems` timed out after the full 1200s cap. The next
  Bank-02 attempt needs a stronger spending-path bridge or materially
  different theorem layout, not more source Blasterization.
  A later `/tmp/cabol-bank02-codex-next` scratch reducer targeted the
  lower-level CEK residual suggested by optimizer traces: direct
  `cabolContinueValue` frames whose stack head is
  `RightApplicationOfValue (VBuiltin ...)` at the final `ArgV` position.
  The local `OptimizeApp` patch reduced final-argument `HeadList`,
  `TailList`, `SndPair`, and `UnConstrData` over known `VCon`
  list/pair/data values. The patch compiled and kept warmed
  `CabolBlaster.Optimize` fast (`Undetermined` in 3.5s), but warmed
  `CabolBlaster.Theorems` still timed out under a 240s shell cap. Do not
  promote the direct builtin-return frame reducer alone; the next Bank-02
  pass needs a deeper theorem/proof-shape bridge than this local CEK-frame
  simplification.
  A 2026-07-02 proof-lowering pass made bounded theorem FUNCTION
  operands use finite helpers when matching context `OCCURS` metadata is
  present: `COUNT-TX-INPUTS/OUTPUTS-AT-SCRIPT`,
  `SUM-INPUT/OUTPUT-VALUE-AT-SCRIPT`, and
  `COUNT-TX-INPUTS/OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST` now lower
  to `...Bounded n` helper definitions for bounded contexts. A bank-00
  guard-function theorem probe using that shape still timed out in
  `CabolBlaster.Theorems` after 300s, so keep bank-00 on the strict
  proof-closure list. A later bank-00 source-pruning pass removed the
  proof-only account-owner datum assumption and matching unused redeemer
  field while keeping the runtime owner signature, bank continuation
  lovelace, account negative-balance output, and attacker payout shape.
  Fresh non-theorem targets build for its nonrecursive 61,848-byte /
  763-line / 99-builtin profile, but warmed `CabolBlaster.Theorems`
  still times out after 300s.
  A later fresh `/tmp/cabol-bank00-current-head` current-HEAD run
  confirmed the warm non-theorem baseline (`Prepared` 11s,
  `Obligations` 12s, `Optimize` 9.7s / `Undetermined`) and a direct
  `CabolBlaster.Theorems` timeout under 180s. A scratch-only Blaster
  continuation bridge consumed shallow concrete `cabolContinueValue`
  return frames and kept `CabolBlaster.Optimize` green (`Undetermined`,
  5.7s warm), but `CabolBlaster.Theorems` still timed out under 240s.
  Do not promote that shallow continuation-frame reducer alone; the next
  Bank-00 pass needs a deeper CEK/Data residual proof-shape bridge.
  Earlier payout lower-bound probes tested attacker/cheque payout
  witnesses as `COUNT AT LEAST 1`, preserving the exploit signal while
  dropping unnecessary non-match obligations. The fresh
  `/tmp/cabol-bank00-lower-bound` run still builds `Prepared`,
  `Obligations`, and `Diagnostics` with the same nonrecursive Bank-00
  profile, but warmed `CabolBlaster.Theorems` still times out after
  300s. A scratch generated theorem probe that also cleared the
  exploit-only negative-balance datum witness before `blaster` still
  timed out after 300s. A later Bank-00 source pass kept the exact
  account output count but lowered the negative-balance account output
  datum witness to `COUNT AT LEAST 1`; fresh non-theorem targets still
  build for the same 61,848-byte / 763-line / 99-builtin profile, while
  warmed `CabolBlaster.Theorems` still times out after 300s. A later
  current-HEAD Bank-00 probe also rebuilt non-theorem targets and showed
  that output-only output/address splitting, reduced-hypothesis clearing,
  and `CabolBlaster.Optimize` still time out after 300s. A later
  Bank-00 LT-negative source probe replaced the proof-only account datum
  scan with a direct `FUNCTION LT-INTEGER(NEGATIVE-BALANCE, 0) IS TRUE`
  premise; fresh non-theorem targets still build for the same
  nonrecursive profile, while warmed `CabolBlaster.Theorems` still times
  out after 300s. Generated-theorem scratch variants that added explicit
  bank/account output-count equalities plus an attacker-payment lower
  bound, unfolded residual list-operation helpers before `blaster`, or
  retained all valid-context facts also timed out. A later bounded
  structural-split probe destructured `ctx`, `txInfo`, `scriptInfo`,
  signatories, and the `OUTPUTS OCCURS 3` spine before
  `simp_all; blaster`; it still timed out after 300s. A later
  residual-list success-state reducer in the local Blaster proof
  fastpath keeps the same nonrecursive Bank-00 profile building through
  `Prepared`, `Obligations`, and `Diagnostics`, and moves
  `CabolBlaster.Optimize` from a 300s timeout to a 3.5s
  `Undetermined` diagnostic. The warmed theorem target still times out
  after 300s, and a branch-local generated-theorem output split under
  the same reducer also timed out after 300s. Adding an explicit
  signatory-list split from the `cabolTxSignedByBounded 1` source
  hypothesis before that output split also timed out after 300s. A
  current-stack 2026-07-08 `TheoremsSignerSplitSimp` scratch then
  simplified the source signer fact plus `cabolRunDataListOpResidual` /
  `cabolContinueValue` / `isSuccessful` helpers before final `blaster`;
  it still timed out under a 300s cap after prep-CEK `Prepared`, with no
  theorem artifact. A same-workspace scratch optimizer-side
  `cabolNormalizeKnownSignatoryDataList?` helper that rewrites known
  `txInfoSignatoriesToListData.go (head :: tail)` applications to
  `Data.B head :: ...` also compiled, kept `CabolBlaster.Optimize` fast
  at 4.3s with `Undetermined`, and still left
  `CabolBlaster.TheoremsSignerSplitSimp` timing out under 300s after
  `Spec`, prep-CEK `Prepared`, and `Obligations`, with no theorem
  artifact. Treat
  the next Bank-00 step as the remaining solver-side branch proof or a
  materially deeper `cabolContinueValue` / `State.Return` continuation
  bridge: a scratch bounded CEK reducer for concrete lazy `IfThenElse`
  return stacks compiled, kept Bank-00 `Prepared` / `Obligations` /
  `Diagnostics` green, and reduced `CabolBlaster.Optimize` to 1.9s, but
  warmed `CabolBlaster.Theorems` still timed out after 300s. A later
  `BLASTER_LAKE_PREP_CEK_TRACE=1` pass in
  `/tmp/cabol-bank00-inspect` confirmed that current specialized CEK
  preparation terminates: warmed `CabolBlaster.Prepared` completed in
  79.954s after rebuilding the traced `PreProcess.lean`, the trace ended
  at a compact `cabolDataCaseState` residual, `Diagnostics` completed in
  12.212s, `Optimize` completed in 7.391s with `Undetermined`, and
  warmed `Theorems` still timed out after 300.232s. Do not spend the
  next pass on another source pruning, residual-list reducer, signatory
  emptiness split, signatory-mapper recognition, shallow signatory mapper
  normalization, symbolic signatory list-case splitting, shallow
  `IfThenElse` continuation reducer, generated
  structural split pass, or prep-CEK termination RCA.
  A fresh 2026-07-15 current-stack scratch in
  `/private/tmp/cabol-bank00-current-20260715/bank-00-core-invariant.blaster`
  added private `txInfoSignatoriesToListData.go✝` worker recognition,
  including generated worker components whose names start with `go`.
  That patch rebuilt `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, but the real signatory-split theorem still timed out
  under a 360s shell cap with no `.olean`. A second scratch theorem that
  cleared unused validity/source facts before final `blaster` timed out
  the same way. Do not spend the next pass on private-worker
  name-prefix recognition or local hypothesis clearing as standalone
  Bank-00 closure. A same-workspace direct CEK `NullList` known-mapped
  Data/PairData list scratch rebuilt `OptimizeApp`,
  `CabolBlaster.Optimize`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, but the signatory-split theorem again produced no
  `.olean` under a 360s shell cap, so do not promote direct `NullList`
  known-mapped emptiness as Bank-00 closure either.
  A same-workspace theorem-local output-tail simp bridge over
  `txInfoOutputsToListData`, `IsData.toData`, output helper predicates,
  `lovelaceOf`, and `equalsData` replayed `Spec` and `Obligations`, but
  `CabolBlaster.TheoremsOutputTailBridgeScratch` still timed out after a
  300s Lake cap with no theorem `.olean`. Keep the next Bank-00 pass off
  shallow output-tail simp blocks too; it needs a semantic bridge for the
  exact signatory/output continuation or a more direct prepared-CEK tail
  reduction.
  A trace-only signer-split copy confirmed `hSource1` reduces to a direct
  owner-public-key equals first-signatory-head fact, but a theorem scratch
  that rewrote that head before final `blaster` still timed out after a
  300s Lake cap with no `.olean`. Do not spend the next pass on the direct
  signer-head rewrite alone.
  A fresh 2026-07-03 `/tmp/cabol-bank00-theorem-scratch` current-HEAD
  rerun rebuilt non-theorem targets; warmed `Optimize` completed in 1.9s
  with `Undetermined`, but warmed baseline `Theorems` timed out under a
  180s shell cap. Scratch `TheoremsSolver30.lean` (`blaster` timeout 30)
  and `TheoremsSimpOmega.lean` (`try simp_all`; `try omega`; final
  `blaster`) both timed out under 240s, so do not chase simple solver
  timeout increases or pre-Blaster arithmetic cleanup next.
  A later typed-signatory residual probe in the same scratch workspace
  changed bounded `cabolTxSignedByBounded` to walk typed
  `ctx.scriptContextTxInfo.txInfoSignatories` rather than serialized
  `txInfoSignatoriesToListData`. `Spec`, `Prepared`, and `Obligations`
  rebuilt cleanly, warmed `Optimize` completed in 2.3s with
  `Undetermined`, and warmed `Theorems` still timed out under 180s; do
  not promote this helper as a standalone Bank-00 fix. A later Bank-00
  output script-hash contradiction scratch in the same workspace added
  concrete bank/account script-hash disjointness and cheaply closed
  same-output bank/account branches: a trace-only checkpoint after the
  split printed `after output contradiction split` and exited with
  `exit=0`. The full theorem still timed out under a 300s wall cap
  (`exit=124`), so the remaining blocker is downstream
  output/address/datum/final proof-search scale; do not retry output
  script-hash contradiction alone as Bank-00 closure. A later
  `TheoremsBranchCanonical.lean` scratch split the bounded output tail
  to exact two/three-output cases and destructured bank/account
  output-count role witnesses so same-slot role collisions also close
  for the third output. It replayed `Prepared` and entered
  `CabolBlaster.TheoremsBranchCanonical`, but still timed out under a
  300s wall cap (`exit=124`). Do not promote exact tail/role splitting
  alone; the next Bank-00 proof needs a smaller branch-local theorem or
  deeper CEK/Data residual bridge. A later signer-boundary CEK scratch in
  `/tmp/cabol-bank00-opaque-payout-tail-proof/bank-00-core-invariant.blaster`
  showed the one-signatory membership branch can be replayed with narrow
  `expectedArgs` / `HeadList` / `tryCatchSome` / `Except.pure`
  reductions, reducing the trace from a raw 2,212-line signer boundary to
  a 2,184-line output/datum/value residual. The matching strict
  reduced-boundary theorem still timed out under 300s, so the next
  Bank-00 proof step should target the output/value CEK branch rather
  than raw signer-boundary Blaster. A follow-up data/integer CEK-tail
  scratch lowered that residual below the initial `ForceFrame` /
  `IfThenElse` frames to a direct `EqualsInteger` output/data-count CEK
  application, but the trace still had one residual over 2,296 lines and
  the strict theorem timed out under 300s. Do not retry broad builtin
  unfolding alone; isolate the lowered equality/count tail or add a
  prepared CEK helper that avoids full serialized `TxOut` traversal. A
  2026-07-07 follow-up added the already-derived output 2 data-level
  address/lovelace facts and cheap lowered-boundary `simp_all`; the trace
  only trimmed to 2,172 lines and the real
  `TheoremsSignerRedeemerPayoutFactsSimpAll` proof still timed out under
  a 180s direct Lean cap. Keep Bank-00 on a local output/data-count CEK
  equality helper, not more generic final simplification. A
  fresh 2026-07-04 strict recheck in
  `/tmp/cabol-bank00-current-proof/bank-00-core-invariant.blaster`
  rebuilt `Spec`, `Prepared`, and `Obligations`; warmed
  `CabolBlaster.Optimize` completed in 7.0s with `Undetermined`, while
  strict `CabolBlaster.Theorems` still timed out after the full 1200s
  Lake cap. Keep Bank-00 classified as theorem/SMT proof-search work
  after optimization. A fresh 2026-07-05 indexed-output recheck in
  `/tmp/cabol-bank00-indexed-output-proof/bank-00-core-invariant.blaster`
  kept exact bank/account output counts, used indexed output witnesses for
  the bank continuation, account datum field, and attacker payout, and
  generated output-only splitting plus indexed source-fact projections.
  `Spec`, `Prepared`, and `Obligations` built for the same 61,848-byte /
  763-line / 99-builtin nonrecursive profile, but strict
  `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
  Treat this as proof-search work, not missing indexed-output
  Blasterization. A fresh 2026-07-06 scratch source probe in
  `/tmp/cabol-bank00-count-atleast-proof/bank-00-core-invariant.blaster`
  replaced only the attacker payout witness with
  `OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT AT LEAST 1`.
  Warmed `Spec`, `Prepared`, and `Obligations` built for the same
  nonrecursive 61,848-byte / 763-line / 99-builtin profile, but strict
  `CabolBlaster.Theorems` timed out under the full 1200s cap and left no
  `Theorems.olean`. Do not promote the payout count-at-least rewrite as
  Bank-00 closure. A later redeemer-split guard keeps deep redeemer field
  destructuring restricted to theorem source predicates that explicitly
  mention the current redeemer; regenerated Bank-00 keeps the indexed-output
  prelude without `cases redeemer`, and the warmed theorem build returns to
  a 180s theorem-search timeout instead of a deterministic `whnf` heartbeat
  and stack overflow. A fresh 2026-07-05 Bank-02 indexed-projection recheck
  in
  `/tmp/cabol-bank02-current-projection-proof/bank-02-mutual-exclusion.blaster`
  used the same current indexed-output prelude, including projections for
  the output 0 account continuation, output 1 bank lovelace, and output 2
  attacker payout facts. `Spec`, `Prepared`, and `Obligations` built for
  the same 83,895-byte / 1,030-line / 159-builtin nonrecursive profile,
  but strict `CabolBlaster.Theorems` still timed out after the full 1200s
  Lake cap. Keep Bank-02 classified as theorem/SMT proof-search, not
  missing indexed-output source-fact projection. Scratch theorem modules
  in that preserved workspace show the current generated prelude leaves
  exactly four residual spending goals before the final solver. Adding
  `try simp_all; try omega` before the final solver did not build under a
  300s shell cap, and lowering the final solver to
  `blaster (timeout: 1)` still timed out under a 180s shell cap. A later
  transparent-datum contradiction split cases the valid-context fact
  tying `inputData1.txInInfoResolved.txOutDatum` to the spending input
  datum after the generated own/input datum split; a scratch trace
  reduced the residual Bank-02 spending goals from four to two. A fresh
  strict
  `/tmp/cabol-bank02-transparent-proof/bank-02-mutual-exclusion.blaster`
  run with `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a
  1200s Lake timeout still built `Spec`, `Prepared`, and `Obligations`,
  but strict `CabolBlaster.Theorems` timed out after the full cap. The
  next Bank-02 pass should be a smaller residual theorem or a deeper
  prepared residual bridge, not source count witnesses, generic
  pre-solver simplification, solver-timeout tuning, or transparent-datum
  contradiction splitting. A later bounded-context-tail theorem
  generator pass now splits input/output list spines through the declared
  `FIELD-INDEX ... OCCURS` bounds instead of stopping at the highest
  indexed source predicate. A fresh
  `/tmp/cabol-bank02-bound-tail/bank-02-mutual-exclusion.blaster` run
  generated the expected finite `outputRest3` tail contradiction split and
  rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
  `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
  Treat the symbolic output-tail issue as closed; at that checkpoint,
  Bank-02 was still final
  theorem/SMT proof-search work.
  A later redeemer/tag theorem generator pass now splits the current
  redeemer payload, unfolds `cabolCurrentRedeemerConstrTagIs` once, and
  splits the top-level declared redeemer fields used by Bank-02. A fresh
  `/tmp/cabol-bank02-redeemer-tag-proof/bank-02-mutual-exclusion.blaster`
  run rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
  `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
  A scratch spending-datum payload split is ruled out as a standalone
  fix: that generated theorem failed earlier with a deterministic `whnf`
  heartbeat and stack overflow at `CabolBlaster/Theorems.lean:14`.
  A 2026-07-06 opaque-output-tail theorem-shape pass supersedes that
  Bank-02 open classification. The generator now keeps later outputs
  opaque for the Bank-02 indexed-output shape, omits projections for
  opaque tail outputs, skips redundant tail splitting when only output 0
  is exposed, imports `PlutusCore.Data.Lemmas`, and simplifies projected
  `equalsData` facts before the final solver. A fresh non-reused
  prep-CEK gate in
  `/tmp/cabol-bank02-final-proof/bank-02-mutual-exclusion.blaster` built
  `Spec`, `Prepared`, `Obligations`, and `CabolBlaster.Theorems`; the
  theorem target built in 270s and reported `Valid`. Bank-02 is now
  strict focused/Nix Blaster `Valid`.
  Later cheque probes added
  explicit source hypotheses for successful `VERIFY-ED25519-SIGNATURE`
  and extended the local prep-CEK patch with compact residual handling
  for `SerializeData`, `VerifyEd25519Signature`, and `Blake2b_224`, then
  residualized symbolic `DataList` and `PairDataList` list operations to
  avoid specialized CEK constructor-case recursion during preparation.
  At the 2026-07-04 checkpoint, Bank-11 built `Prepared`, `Obligations`,
  and `Diagnostics`, but `CabolBlaster.Theorems` timed out after 1200s.
  That strict recheck in
  `/tmp/cabol-bank11-current-proof/bank-11-cheques.blaster` rebuilt
  `Spec`, prep-CEK `Prepared`, and `Obligations` for the same
  nonrecursive 94,262-byte / 1,152-line / 181-builtin profile; strict
  `Theorems` timed out after 1200s, and direct warmed
  `CabolBlaster.Optimize` timed out under 900s with no `Optimize.olean`.
  A 2026-07-06 redeemer-tag bridge plus generated-theorem heartbeat
  budget superseded that open status: a fresh
  `/tmp/cabol-bank11-tag-conflict-proof2/bank-11-cheques.blaster`
  prep-CEK run built `Prepared`, `Obligations`, `Theorems` (46s), and
  `Diagnostics`, so Bank-11 is now strict focused/Nix `Valid`. The same
  redeemer-tag bridge later closed Bank-12 and Bank-13 after fresh
  non-reused prep-CEK regeneration:
  `/tmp/cabol-bank12-post-bank11-proof/bank-12-free-pass.blaster` built
  `Prepared`, `Obligations`, `Theorems` (54s), and `Diagnostics`, and
  `/tmp/cabol-bank13-post-bank11-proof/bank-13-almost-there.blaster`
  built the same strict targets with `Theorems` in 284s. Both strict
  drivers reported all targets complete, so Bank-12 and Bank-13 are now
  strict focused/Nix `Valid`.
  Bank-04 and bank-10
  now build `Prepared`, `Obligations`, and `Diagnostics`, but
  `CabolBlaster.Theorems` times out after 1200s. A later 2026-07-02
  witness-alignment pass added bank-09's non-negative account-output
  balance premise, bank-10's bank input lovelace premise, the
  bank-11..13 cheque balance-transition equations, and the bank-12/13
  `BLAKE2B-224(CHEQUE-KEY) = OWNER-PKH` owner-binding premises. A
  focused bank-12 `Spec`/`Obligations` build verifies that new shape, but
  a post-witness `Prepared` scratch probe still timed out after 600s, so
  strict proof closure remains open for the remaining non-Valid bank
  cases. A later bank-09 source-pruning pass removed proof-only
  config/reference-UTxO, current-spending-UTxO,
  owner-datum, bank-lovelace-output, and zero-mint assumptions plus
  matching unused metadata. A later source pass kept the exact account
  input/output counts but lowered the input/output account datum-field
  witnesses to `COUNT AT LEAST 1`; fresh `Prepared`, `Obligations`, and
  `Diagnostics` build for its nonrecursive 176,912-byte / 2,134-line /
  305-builtin profile, but warmed `CabolBlaster.Theorems` still times out
  after 300s. A later current-HEAD Bank-09 probe rebuilt `Spec`,
  `Prepared`, and `Obligations` quickly, while warmed
  `CabolBlaster.Optimize` timed out under 180s. Scratch three-slot
  bounded input/output destructuring reached Blaster and still timed out
  under 180s; changing the bank-input premise to `COUNT AT LEAST 2`
  preserved the twin-bank witness but still timed out in warm
  `Optimize`, so do not promote that source variant as a standalone fix.
  A later input-disjointness theorem probe split the input tail enough
  to close the impossible exactly-two-input branch by bank/account
  script-hash contradiction; the trace checkpoint exits with `exit=0`,
  but the full theorem still times out under 300s (`exit=124`), so do
  not promote that branch shortcut as a standalone Bank-09 fix. A later
  output-disjointness scratch in the same workspace confirmed the
  one-output branch has both bank and account script-address facts on
  `outputData1`; the post-output-contradiction checkpoint exits with
  `exit=0`, but the full scratch theorem still times out under 180s
  (`exit=124`). Do not promote output same-slot contradiction alone. A
  follow-up role-dispatch scratch kept both contradiction splits, split
  bounded input/output tails to concrete role cases, and destructured
  bank/account input/output count witnesses before final simplification.
  It replayed `Prepared` and entered
  `CabolBlaster.TheoremsRoleDispatch`, but still timed out under a 600s
  wall cap (`exit=124`). Do not promote role dispatch alone. A fresh
  2026-07-06 indexed-role source scratch in
  `/tmp/cabol-bank09-indexed-role-proof/bank-09-twin-bank.blaster`
  added concrete bank/account input/output slot witnesses while keeping
  the exact count witnesses. Warmed `Spec`, `Prepared`, and
  `Obligations` built for the same 176,912-byte / 2,134-line /
  305-builtin nonrecursive profile, but strict `CabolBlaster.Theorems`
  timed out under a 420s cap with no `Theorems.olean`; the trace-only
  module still had six residual `isSuccessful` goals and grew to 6,924
  log lines. Do not promote indexed role witnesses alone; Bank-09 needs
  a deeper optimizer/proof-shape or residual theorem bridge. A same-day
  patch in that preserved workspace combined the indexed-role witnesses
  with broad redeemer constructor/field splitting and accessor
  simplification; direct `lake env lean CabolBlaster/Theorems.lean` still
  timed out under a 420s cap with no Lean type error and no
  `Theorems.olean`, so do not promote the combined split either.
  A later preserved-workspace residual-shape probe combined the bounded
  input/output-tail record split with branch-local bank/account
  disjointness bridges and final `dsimp`. The trace-only module reduced
  Bank-09 to two direct `isSuccessful` residuals in 2,292 lines, and
  adding `simp_all` trimmed it to 2,236 lines, but both matching strict
  theorem modules timed out under 300s direct Lean caps. Treat this as
  the current best residual layout for a future helper/extractor pass,
  not as closure or a generator-promotion candidate.
  A same-workspace attacker-count bridge probe then proved standalone
  two-output and three-output lemmas that convert the surviving `hSource9`
  attacker-payout disjunction into the executable
  `cabolOutputsAtAddressLovelaceAtLeastCount >= 1` fact. The bridge
  builds and appears as `hAttackerCount` in a 2,418-line trace, but the
  final direct `isSuccessful` residuals remain and the strict theorem
  still times out under a 300s cap. Shallow prepared-term exposure also
  does not unlock the branch: `unfold applied_bank_09...` fails at the
  generated field projection, and `simp [applied_bank_09...]` keeps the
  same two residuals. The next Bank-09 pass should target the prepared
  `prop`/CEK residual bridge itself, not more source witness facts.
  A follow-up exact-projection probe confirms the right boundary:
  `dsimp [applied_bank_09_twin_bank_double_satisfaction_defect.prop]`
  exposes `cabolRunDataListOpResidual 9776` and a narrowed theorem trace
  builds in 5,765 lines, but the matching strict theorem still times out
  under 300s. Do not retry wrapper unfolding; write a branch-local helper
  for the exposed CEK frame/environment residual below `.prop`.
  A later txInfo-list NullList residual probe taught the local Blaster
  proof-fastpath scratch to consume `cabolRunDataListOpResidual` operation
  `2` when its `txInfo...ToListData` source list is visibly empty or
  nonempty. The patch compiled in a fresh generated Bank-09 checkout and
  rebuilt `Prepared` plus `Obligations`, but `CabolBlaster.Optimize` still
  timed out after 600s and a warmed direct `CabolBlaster.Theorems` build
  in the same workdir also timed out after 600s with no `Theorems.olean`.
  Do not promote or retry that shallow known-list/null-list bridge alone;
  the later residual-error probe below supersedes the earlier
  branch-local CEK-success-bridge classification. A direct
  residual-unfold scratch
  that added final `.prop` `dsimp`, unfolded `cabolRunDataListOpResidual`,
  and simplified `txInfoInputsToListData` also timed out under a 300s
  direct Lean cap, so direct residual unfolding is ruled out too.
  A later residual-error probe in
  `/private/tmp/cabol-bank09-lower-bound-fields/bank-09-twin-bank.blaster`
  builds `CabolBlaster.Bank09ResidualErrorProbe` and proves the exact
  exposed three-input `IfThenElse` stack reduces
  `cabolRunDataListOpResidual 9776 ... 2
  (txInfoInputsToListData [i1, i2, i3])` to `State.Error`, not
  `isSuccessful`. A Bool bridge over the surviving source facts still
  leaves the same private `txInfoInputsToListData.go✝` residual. The next
  Bank-09 step is therefore to resolve the theorem/source/compiled-branch
  alignment before retrying strict proof closure.
  A later proof-fastpath follow-up made operation-2 nonempty
  `cabolRunDataListOpResidual` branches recurse through
  `cabolContinueValueSuccess`, matching the nil-branch behavior and
  covered by `make test-blaster-manifest-runner`. The patched
  `OptimizeApp` module built in the preserved indexed Bank-09 workspace,
  but a clean `CabolBlaster.TheoremsIndexedTrace` rebuild still timed out
  under 420s with no fresh theorem artifact, and direct
  `CabolBlaster.Optimize` still timed out under 180s. Treat this as
  support progress only; Bank-09 still needs a deeper mapped-input CEK
  continuation bridge or smaller branch-local proof.
  A follow-up fresh non-reused Bank-09 run in
  `/tmp/cabol-bank09-normalized-residual/bank-09-twin-bank.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, but strict
  `CabolBlaster.Theorems` still timed out after 1200s and
  `CabolBlaster.Optimize` timed out after a 300s direct cap. A scratch
  `TheoremsTrace` showed six branch-local `isSuccessful (prop ctx)`
  goals. Printing the prepared prop showed the earlier residual-error
  proof is only a negative control over a hand-isolated three-frame stack,
  not the full prepared continuation; a tiny isolated lazy
  `ifThenElse`/`nullList` prep repro reduces correctly for empty and
  nonempty lists. A runner-side residual-list normalization probe compiled
  but did not improve Bank-09 and was reverted. Keep the next pass on the
  full prepared CEK continuation / optimizer proof shape over mapped
  `txInfoInputsToListData`, not source Blasterization or a generic
  lazy-`IfThenElse` prep bug. A 2026-07-07 current-normalized repro
  confirmed the same boundary: branch cleanup leaves two direct residuals
  in 2,292 lines, and the `.prop`/attacker-count trace ends at the
  private `txInfoInputsToListData.go✝` CEK state in 5,657 lines with the
  attacker-count and balance booleans already simplified. Target that
  private mapped-input continuation next. A current indexed-slot replay
  made the theorem concrete over bank inputs 0/2, account input/output 1,
  bank output 0, and attacker output 2; fresh non-theorem prep-CEK
  targets built in `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster`,
  but direct `CabolBlaster.Theorems` still timed out under 600s and a
  trace-only `trace_state; admit` copy timed out before reaching the trace
  under 300s. The scratch source rewrite was reverted, so do not spend the
  next Bank-09 pass on the current indexed-slot rewrite unless paired with
  a materially different private-continuation bridge.
  A fresh 2026-07-08 non-reused Bank-09 run in
  `/tmp/cabol-bank09-next-bridge/bank-09-twin-bank.blaster` again rebuilt
  `Spec`, prep-CEK `Prepared`, and `Obligations` for the 187,522-byte /
  2,263-line / 317-builtin nonrecursive profile, then timed out only in
  `CabolBlaster.Theorems` after the 1200s Lake cap. Trace-only replay
  shows six `cabolRunDataListOpResidual 9776` branches over V3
  `txInfoInputsToListData.go`, zero output-mapper anchors, twelve
  `UnMapData` occurrences, and concrete output data at `dbi_13`. Do not
  spend another cycle on a plain full Bank-09 replay; the next work is a
  mapped-input CEK continuation bridge or smaller branch-local proof. A
  same-day explicit list-normalized trace in the current-run workspace
  removes direct `cabolRunDataListOpResidual` terms but still leaves six
  `isSuccessful` branches below twelve `cabolContinueValue 9776`
  anchors; the matching normalized theorem timed out under a 300s cap
  with no `.olean`. A 2026-07-15 current-workdir output-credential split
  probe also failed to close: trace cleanup reduced the split trace to ten
  residual branches, still above the six-branch baseline, and the matching
  full proof timed out under 300s with no theorem `.olean`. Do not spend
  the next Bank-09 pass on mapper/list normalization or output-address
  splitting.
  A fresh post-witness bank-10
  generated-project run builds `Prepared`, `Obligations`, and
  `Diagnostics`, but warmed `CabolBlaster.Theorems` still times out after
  300s; deeper scratch bounded-list splitting plus broad simplification
  also timed out. A later bank-10 source-pruning pass removed the unused
  config reference-input, owner/inflated redeemer fields, reference-input
  context bound, mint value-map bounds, and proof-only owner/inflated /
  zero-mint assumptions; fresh `Prepared`, `Obligations`, and
  `Diagnostics` still build. A later source pass lowered the
  negative-balance output datum witness to `COUNT AT LEAST 1`; warmed
  `CabolBlaster.Theorems` still times out after 300s. A later
  current-HEAD Bank-10 optimizer check rebuilt `Spec`, `Prepared`, and
  `Obligations`; the warm rerun replayed `Prepared` quickly, but
  `CabolBlaster.Optimize` timed out under 180s, so keep Bank-10 on the
  optimizer/proof-shape track rather than only final SMT search. A later
  traced Bank-10 optimizer run preserved
  `/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster`; direct
  `Optimize` timed out after 600s after `Prepared` built in 18s and
  `Obligations` in 24s. The trace reached `progress@21640000` with
  about 4.0M function-property checks, 3.6M misses, and 2.0M opaque
  fallbacks, dominated by generic CEK/list heads plus Cardano API repr
  matchers. Keep Bank-10 classified as generic optimizer scale over the
  finite profile, not missing source Blasterization. A later scratch-only
  inert-constructor-app fast path compiled in the local Blaster checkout,
  but direct `CabolBlaster.Optimize` still timed out after 600s with app
  traversal reaching `event=24340000`, 235 opaque-fallback samples, and
  CEK `runSteps.match_1` reduce-match diagnostics; do not promote that
  broad compaction as the Bank-10 fix. A later scratch Nat-literal match
  probe in `OptimizeMatch.lean` compiled and made direct match reduction
  treat Lean Nat literals as `Nat.zero` / `Nat.succ`; the direct Bank-10
  optimizer replay still timed out after 600s, but the final profile
  reached about `progress@22382000` with `reduceMatch.miss=0`,
  `reduceMatch.hit=70882`, and `opaqueFallback=268976`. This narrow
  Nat-literal branch is now productized in `patch_match_fastpath()`, with
  a fresh `/tmp/cabol-bank02-natmatch` Bank-02 `Spec`/`Obligations`
  rebuild and warmed `CabolBlaster.Optimize` check still fast
  (`Undetermined` in 3.9s). Keep this as a useful reducer improvement,
  but the remaining Bank-10 track is CEK state/step residual traversal
  after direct match reduction, not the old Nat-pattern miss alone. A
  later scratch CEK-step reducer in
  `OptimizeApp.lean` compiled and reduced obvious `CekMachine.step` /
  `ifBoundOtherwiseError` states, but direct Bank-10 `Optimize` still
  timed out after 300s at `progress@16417000`; traversal shifted to
  `CekMachine.step.match_3` as the top head while `ifBoundOtherwiseError`
  dropped out of the top heads. Do not promote that shallow reducer as
  closure; the next Bank-10 work should target a principled
  `step.match_3` / builtin-return residual strategy. A later scratch
  early direct-match probe exposed a direct-only matcher reducer in
  `OptimizeMatch.lean` and called it from `Basic.lean` before implicit
  traversal walks large matcher alternatives. The touched Blaster modules
  compiled, but direct Bank-10 `Optimize` still timed out after 900s at
  `progress@38878000`; traversal shifted from `step.match_3` dominance
  to `runSteps`, `runSteps.match_1`, and CEK state heads. Treat the
  early hook as useful local evidence, not closure; the remaining
  Bank-10 track is broader `runSteps` / CEK-state residual strategy. A
  later scratch `runSteps` reducer plus early `Basic.lean` init-app hook
  compiled and reduced literal-fuel `runSteps` when the next `step` was
  syntactically reducible, but direct Bank-10 `Optimize` still timed out
  after 300s at `progress@11981000`. A follow-up CEK builtin-frame
  reducer covered `RightApplicationOfValue`, `LeftApplicationToValue`,
  `ForceFrame`, and known `ifArgV/Q`; it also compiled and still timed out
  after 300s at `progress@12016000`, narrowing traversal to `runSteps`,
  `runSteps.match_1`, `evalBuiltin.match_1`, `step.match_3`, and a much
  smaller `ifArgVOtherwiseError.match_1` tail. A later direct
  `evalBuiltin` reducer for concrete integer, `IfThenElse`, data/list/pair
  wrappers and unwrappers compiled, but a warm 300s Bank-10 `Optimize`
  replay still timed out at `progress@13035000` with `evalBuiltin`,
  `evaluateBuiltinFunction`, `tryCatchSome`, and `Option.some` residuals.
  An init-app known-case hook improved the 300s profile to
  `progress@14975000`, but did not close; a bounded 16-step `runSteps`
  chunking probe regressed to `progress@13706000`. The next Bank-10 track
  is direct handling of remaining `runSteps.match_1` / `step.match_3`
  residuals around CEK `State.Return` builtin frames and list/data builtin
  wrappers, not direct `evalBuiltin` alone. A later return-frame fastpath
  probe for `runSteps` / CEK `State.Return` with
  `RightApplicationOfValue (VBuiltin UnConstrData [])` compiled in the
  generated Blaster dependency checkout, but warm Bank-10 `Optimize`
  still timed out after 900s at `progress@12042000`; the trace did not
  show the recognizer firing, and the lone `RightApplicationOfValue`
  sample was a large `List.cons` CEK stack argument. Do not promote or
  retry that hook as the next Bank-10 fix. The next track is avoiding or
  summarizing traversal of full `ScriptContext` / ledger serialization
  paths and large CEK stack `LeftApplicationToTerm` frames. A later
  2026-07-06 runner follow-up productized the safe part of the mapper
  evidence by extending `BLASTER_LAKE_PROOF_FASTPATH` to reduce V2/V3
  TxInfo `...ToListPairData` mapper applications over known concrete
  list spines, and a fresh CTF-01 obligations Nix smoke compiled the
  patched Blaster optimizer stack. A fresh focused Bank-10 replay in
  `/tmp/cabol-bank10-pairdata-opt/bank-10-transfer.blaster` then rebuilt
  `Spec`, `Prepared`, and `Obligations`, but `CabolBlaster.Optimize`
  timed out after the full 1200s Lake cap with no `Optimize.olean`; the
  final traced profile reached `progress@48291000`,
  `funProp.miss=8150825`, and `opaqueFallback=4447295`, with symbolic
  TxInfo/ScriptContext serializers and CEK stack frames still dominating.
  A 2026-07-15 runner follow-up also productized a narrow CEK environment
  compact guard for exact `EmptyEnvironment` / `NonEmptyEnvironment` apps.
  A fresh generated Bank-10 replay in
  `/private/tmp/cabol-bank10-env-runner-20260715b/bank-10-transfer.blaster`
  compiled patched `OptimizeApp`/`Basic`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
  180s Lake cap. The last complete profile reached `progress@36324000`,
  and the reduce-match trace still had 338 `runSteps.match_1` samples over
  literal fuel and concrete CEK `State.Eval` / `State.Return` tails. Keep
  the wrapper/frame/environment compactions as reusable support, but do not
  classify them as closure. A same-workspace shallow `runSteps` /
  `cabolRunStepsDefault` success-state recognizer compiled `OptimizeApp`
  and `Basic`, but a warmed 180s `CabolBlaster.Theorems` replay still
  timed out with no theorem/optimize `.olean`, ending near
  `progress@37079000` with 343 `runSteps.match_1` samples. Do not promote
  that recognizer as-is. A follow-up exact `runSteps.match_1` early
  app/match reducer for `Halt`, `Error`, zero-fuel, and successor-fuel
  concrete `State.Eval` / `State.Return` cases rebuilt `OptimizeApp` and
  `Basic`, but `CabolBlaster.Theorems` still timed out after 240s with no
  theorem/optimize `.olean`; do not promote that reducer as a standalone
  fix. Keep the next Bank-10 work on repeated full
  `ScriptContext` / ledger
  serialization and CEK stack traversal, not concrete pair-data mapper
  recognition. The same env-compaction support does not change the
  Bank-09 conclusion either: a fresh 2026-07-15 replay in
  `/private/tmp/cabol-bank09-env-runner-20260715/bank-09-twin-bank.blaster`
  built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
  `Obligations`, then timed out only in `CabolBlaster.Theorems` after 300s
  with no theorem/optimize `.olean`. The trace still reached
  `progress@40984000` and 946 `runSteps.match_1` reduce-match samples, so
  the next Bank-09 step remains a mapped-input CEK/value continuation
  bridge or smaller branch-local proof, not another plain env-compaction
  replay. A later 2026-07-07 theorem-prelude normalization
  productized indexed script-hash rewrites into broad input/output
  script-hash aggregate hypotheses and selected script-hash simplification;
  the traced theorem residual shrank to the single exploit branch, but a
  stronger source-equality probe still timed out under 600s. Keep the
  next Bank-10 pass on the residual native-asset/value-map proof shape or
  a branch-local proof bridge, not source Blasterization. A fresh
  indexed-script-normalized replay in
  `/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
  in `CabolBlaster.Theorems` after 1200s; trace-only replay leaves one
  residual branch with `hSource7Eq` / `hSource9Eq` native-token aggregate
  equalities, and a post-unfold rewrite probe still timed out under 300s
  because those source equalities do not syntactically bridge the compiled
  `applied_...prop` goal. A theorem-local aggregate bridge probe that
  derived `Eq.trans hSource7Eq hSource9Eq.symm` after the indexed-script
  rewrites also timed out under 300s
  (`/tmp/cabol-bank10-agg-bridge-probe.log`), so the next Bank-10 pass
  should stay on compiled CEK/native-asset value-map reduction. A
  runner-side `OptimizeApp.lean` Value normalizer was then productized:
  whnf `List (Data × Data)` `IsData.toData` applications reduce to
  `Data.Map value`, and the patched optimizer compiles, but the focused
  Bank-10 theorem still timed out under 300s. Continue with
  continuation/value-map CEK replay rather than source aggregate
  theorem bridges. A later productized theorem-prelude follow-up now
  rewrites the generated indexed asset facts into the aggregate
  `hSource7Eq` / `hSource11Eq` value facts before `blaster`, but the
  preserved Bank-10 theorem still timed out under a 300s cap after
  prep-CEK `Prepared`; keep this as proof-shape support, not closure. A
  later scratch direct CEK bridge copied the traced
  theorem and unfolded the prepared `.prop` plus data-list, pair-list,
  unConstr, unMap, and continue-value residual helpers after source
  rewrites; it timed out before `trace_state` under 300s
  (`/tmp/cabol-bank10-cek-bridge-trace.log`). A projection-spine-only
  local Blaster normalizer compiled, but `CabolBlaster.Optimize` still
  timed out under 600s
  (`/tmp/cabol-bank10-projection-spine-optimize.log`). Do not promote
  either path as Bank-10 closure; keep the next pass on a deeper
  compiled CEK/native-asset value-map continuation bridge or a smaller
  semantic helper. A later productized `UnMapData` /
  `cabolRunUnMapDataResidual` proof-fastpath reduces concrete
  `Data.Map xs` to `ConstPairDataList xs` and has manifest-runner
  coverage. An earlier focused optimize run in
  `/tmp/cabol-bank10-unmap-fastpath/bank-10-transfer.blaster` still
  timed out after 1200s after rebuilding `Spec`, prep-CEK `Prepared`,
  and `Obligations`, but a fresh current-stack strict replay in
  `/tmp/cabol-bank10-current-run/bank-10-transfer.blaster` now reaches
  `CabolBlaster.Theorems` and times out there after the full 1200s Lake
  cap; treat that as reusable CEK proof support and theorem/proof-shape
  progress, not Bank-10 closure. A later current-run list-normalized
  theorem trace removes direct `cabolRunDataListOpResidual` terms but
  still leaves one `isSuccessful` branch below two `cabolContinueValue
  9790` anchors, four `UnMapData` occurrences, and the `hSource7Eq` /
  `hSource9Eq` value equalities; the matching normalized theorem times
  out under a 300s cap after `Prepared` replay with no `.olean`. A
  follow-up equality-simp scratch in
  `/tmp/cabol-bank10-valuemap-bridge-codex` fed `hSource7Eq` /
  `hSource9Eq` into the reduced tail before `blaster`, but it still
  timed out after `Prepared` (`EXIT:124` under a warmed 60s cap, no
  `.olean`; earlier 300s run also left no artifact). A fresh current-run
  replay with the latest op-2 success-proposition fastpath in
  `/tmp/cabol-bank10-current-prop-run/bank-10-transfer.blaster` still
  timed out in `CabolBlaster.Theorems` after the full 1200s cap, and a
  scratch `Frame.CaseScrutinee` continuation step in
  `/tmp/cabol-bank10-case-scrutinee-codex` compiled but also timed out
  under a warmed 1200s theorem replay. A CEK `AddInteger` /
  `SubtractInteger` helper in `/tmp/cabol-bank10-addinteger-codex`, and
  the combined Add/Subtract plus CaseScrutinee helper in
  `/tmp/cabol-bank10-case-add-codex`, also compile but time out under
  warmed 1200s theorem replays. Keep the next Bank-10 pass on the
  prepared CEK/native-asset value-map continuation or a smaller semantic
  bridge, not mapper/list normalization, source Blasterization, a
  shallow source-total equality rewrite, op-2 proposition rewriting,
  CaseScrutinee stepping alone, CEK Add/Subtract stepping alone, or the
  combined CaseScrutinee/AddInteger helper. A later
  bank-04
  source-pruning pass removed
  proof-only config-reference, attacker-signature, and owner-datum
  assumptions plus matching unused metadata, while keeping the forged
  account transition, bank lovelace relation, and attacker payout that
  define the exploit. Fresh non-theorem targets build for its
  nonrecursive 116,159-byte / 1,417-line / 208-builtin profile. A later
  source pass kept the exact account input/output counts but lowered both
  account datum-field witnesses to `COUNT AT LEAST 1`; warmed
  `CabolBlaster.Theorems` still times out after 300s. A fresh
  2026-07-06 strict Bank-04 run in
  `/tmp/cabol-bank04-current-proof-20260706` rebuilt generated source,
  prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
  116,159-byte / 1,417-line / 208-builtin profile, then timed out only in
  `CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
  theorem copy leaves six residual `isSuccessful` branches with exact
  input/output count facts and indexed datum/lovelace/output projections
  still visible. A 2026-07-03
  Bank-04 optimizer check rebuilt fresh non-theorem targets, replayed
  warmed `Prepared` in 1.1s, and timed out warmed raw
  `CabolBlaster.Optimize` under 120s; treat Bank-04 as
  optimizer/proof-shape work under the current reducer before another
  theorem replay. A later bounded-tail split probe grouped
  `try (rename_i ...; cases ... <;> simp ...)` for the second input tail
  and second/third output tails; it reached Blaster but still timed out
  under a 180s warmed theorem cap, so do not promote structural tail
  splitting as a standalone Bank-04 fix. A guarded extra destructuring
  variant for the second input and second/third output
  records/credentials also reached Blaster and timed out under the same
  cap. A later `/tmp/cabol-bank04-opt-trace-next` run traced raw
  `CabolBlaster.Optimize` for the same nonrecursive profile to a 600s
  timeout at about 35.0M optimizer steps, with broad app traversal and
  opaque fallbacks over `List.cons`, CEK environments, `Data.Constr`, and
  TxInfo/Data serializers. A scratch projected-theorem
  `OptimizeReduced.lean` probe still timed out under 240s after about
  12.24M steps with the same traversal family. Keep Bank-04 on the
  Bank-01/05 optimizer-scale track, not another source-Blasterization or
  bounded-tail-splitting pass. A later current-HEAD
  `/tmp/cabol-bank04-reduced-opt` run rebuilt `Spec`, `Prepared`, and
  `Obligations`, then showed both candidate reduced optimizer shapes
  still timing out: `CabolBlaster.OptimizeReduced` reused the theorem
  prelude and hit a 600s cap, while `CabolBlaster.OptimizeProjected`
  kept only projected/cleared facts and hit a 300s cap. A traced 180s
  projected rerun emitted no optimizer log files. Do not promote the
  simple Optimize/Theorems projection-sharing refactor as a standalone
  Bank-04 closure. A later fresh
  `/tmp/cabol-bank04-structural-ctor-compact` retry tested
  structural-only constructor compaction after implicit-argument
  processing and before explicit-argument traversal; the Blaster
  `OptimizeApp`/`Basic` modules compiled, but generated
  `CabolBlaster.Optimize` failed after 117.512s with the same
  `mkCstLet` / `OfNat.ofNat Int 2` match-normalizer error. Do not retry
  direct constructor-shell compaction without a real literal/constant
  normalization fix; a follow-up scratch-only `NormalizeMatch.mkCstLet`
  literal-wrapper patch compiled and got past that crash, but
  `CabolBlaster.Optimize` still timed out under a 300.203s cap. A later
  runner patch productized the narrow `OfNat.ofNat` `Nat`/`Int`
  literal-wrapper support in `BLASTER_LAKE_PROOF_FASTPATH` (and
  therefore `BLASTER_LAKE_PREP_CEK=1`); the patched `NormalizeMatch`
  module compiled in the preserved Bank-04 scratch, and a fresh CTF-01
  generated project built the real patched optimizer/SMT stack plus
  generated `Spec`/`Obligations` after warm direct Lake replay. Literal
  support alone is not closure; it is only a prerequisite for future,
  narrower constructor-compaction work. A fresh 2026-07-15 current-stack
  Bank-04 optimize trace in
  `/private/tmp/cabol-bank04-current-trace-20260715/bank-04-lifecycle.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the
  nonrecursive 126,806-byte / 1,547-line / 220-builtin profile, then
  timed out in generated `CabolBlaster.Optimize` after 300s. The trace
  reached `progress@27427000` and is still dominated by
  `List.cons`, Data constructor/list/map wrappers, CEK
  environments/frames, and TxInfo serializer workers. Keep the next
  Bank-04 work on structural optimizer/proof-shape reduction shared with
  Bank-01/05/10, not source-Blasterization or another bounded-tail
  theorem split. A later fresh current-run replay in
  `/private/tmp/cabol-bank04-current-run-20260715b/bank-04-lifecycle.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
  in generated `CabolBlaster.Optimize` under 300s at
  `progress@25204000`, with hot heads now led by `step.match_3`,
  `ifBoundOtherwiseError`, `evaluateBuiltinFunction.match_1`,
  `runSteps.match_1`, and `runSteps`. Treat this as the same CEK
  step/builtin/runSteps residual class as Bank-01 rather than another
  shallow Data-list or source-Blasterization pass. A 2026-07-17
  current-stack trace in
  `/tmp/cabol-bank04-e28fff39/bank-04-lifecycle.blaster` built both the
  unsimplified and final-`simp` trace modules. The `simp` trace leaves
  six direct `isSuccessful` goals, and the real
  `CabolBlaster.TheoremsCurrentSimpProof` copy still timed out under the
  300s cap after prep-CEK `Prepared`, so final theorem wrapper cleanup
  is not Bank-04 closure. A later Nat-literal
  match-gate runner follow-up lets literal `Nat` discriminants pass the
  existing direct constructor match fast path. Bank-01 traced optimize now
  builds `CabolBlaster.Optimize` in
  `/private/tmp/cabol-bank01-natmatch-trace-20260715/bank-01-deposit.blaster`,
  but strict Bank-01 still times out in `CabolBlaster.Theorems` and a
  fresh Bank-04 optimize replay in
  `/private/tmp/cabol-bank04-natmatch-20260715/bank-04-lifecycle.blaster`
  still times out in `CabolBlaster.Optimize`. Keep Bank-04 on structural
  CEK optimizer work, not source Blasterization. A later generated
  Bank-04 `runSteps.match_1` matcher-bridge prototype compiled but still
  timed out in `CabolBlaster.Optimize` after 300s with no
  `Optimize.olean`, so do not promote that bridge alone. A later Bank-01
  theorem trace reduced the final branch set from three bank-input-datum
  constructor branches to one symbolic branch, but the matching
  one-branch proof still timed out under 300s; keep Bank-01 on final
  residual `isSuccessful` proof-bridge work, not simple datum-branch
  pruning. A later bank-05
  source-pruning pass removed
  proof-only attacker-signature and owner-datum assumptions plus matching
  unused signatory/owner metadata, while keeping the fake-config
  reference input, account transition, bank lovelace relation, and
  attacker payout that define the exploit. Fresh non-theorem targets
  build for its nonrecursive 131,429-byte / 1,596-line / 234-builtin
  profile. A later source pass kept the exact fake-account input/output
  counts but lowered both fake-account datum-field witnesses to
  `COUNT AT LEAST 1`; warmed `CabolBlaster.Theorems` still times out
  after 300s. A 2026-07-03 Bank-05 optimizer RCA rebuilt fresh
  non-theorem targets, showed warmed raw `CabolBlaster.Optimize` timing
  out under 120s, and traced a fresh optimize run to fallback event
  1,590,000 with samples concentrated in `List.cons`, `Data.Constr`,
  `Environment.NonEmptyEnvironment`, and the internal V2
  `txInfoOutputsToListData.go` mapper. A trace-instrumented theorem
  scratch reached about 16.95M optimizer steps before a 300s cap, mostly
  broad application traversal with `opaqueFallback=0`; do not spend the
  next Bank-05 pass on another source-pruning or plain theorem replay.
  A later local Blaster proof-fastpath pass added recognition for the V3
  `txInfoReferenceInputsToListData` and `txInfoOutputsToListData` mapper
  families. A fresh `/tmp/cabol-bank05-v3-output-mapper` run confirmed
  the patch applies and rebuilds `Spec`, `Prepared`, and `Obligations`,
  but generated `CabolBlaster.Optimize` still timed out after 1200s.
  Do not promote the V3 mapper-name bridge as a standalone Bank-05
  closure.
  A later reference-input structural split probe in
  `/tmp/cabol-bank05-ref-split` found a Lean-valid linear split that
  unfolds `cabolReferenceInputUtxoCount`/`utxoConsumed`, closes the empty
  reference branch, introduces the singleton reference input, and lets the
  bounded reference-input guard close the too-long branch before the
  existing input/output continuation. It replayed `Prepared` in 1.9s and
  reached the final theorem/Blaster phase, but warmed
  `CabolBlaster.Theorems` still timed out under 180s; do not promote
  reference-input splitting as a standalone Bank-05 fix.
  A fresh 2026-07-06 strict Bank-05 run in
  `/tmp/cabol-bank05-current-proof-20260706` rebuilt generated source,
  prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
  131,429-byte / 1,596-line / 234-builtin profile, then timed out only in
  `CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
  theorem copy leaves 12 residual `isSuccessful` branches in a
  14,212-line trace with exact reference-input/token count facts,
  indexed script/datum/lovelace/output projections, redeemer arithmetic,
  and prepared tail still visible. Keep the next Bank-05 pass on
  prepared-residual/proof-shape work, not source Blasterization. A fresh
  2026-07-15 current-stack Bank-05 optimize trace in
  `/private/tmp/cabol-bank05-current-trace-20260715/bank-05-misconfiguration.blaster`
  rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the
  nonrecursive 142,163-byte / 1,726-line / 246-builtin profile, then
  timed out in generated `CabolBlaster.Optimize` after 300s. The last
  complete profile reached `progress@41288000` and is dominated by
  `List.cons`, Data constructor/list/map wrappers, CEK
  environments/frames, and TxInfo projection / serializer payloads. Keep
  Bank-05 on the same structural optimizer/proof-shape track as Bank-04
  and Bank-10; do not spend the next pass on source Blasterization,
  V3-mapper name recognition, reference-input splitting alone, or a plain
  theorem replay.
  A later 2026-07-16 current-stack Bank-05 replay in
  `/tmp/cabol-bank05-current-20260716/bank-05-misconfiguration.blaster`
  supersedes the optimizer-timeout classification. With
  `BLASTER_LAKE_OPT_TRACE=1`, patched `OptimizeApp` / `Basic`, `Spec`,
  prep-CEK `Prepared`, and `Obligations` rebuilt, and
  `CabolBlaster.Optimize` built in 2.3s with `Undetermined`.
  `Optimize.olean` is present. The current profile is 142,163 UPLC text
  bytes / 1,725 lines with a 391-line theorem; optimizer counters finish
  at `total=148505`, `appImplicit=44628`, `appExplicit=41555`,
  `funProp.calls=21244`, `opaqueFallback=10651`, and
  `structCache.store=7980`. A warmed
  `timeout 1200 lake build CabolBlaster.Theorems` replay in the same
  workspace still timed out with no `Theorems.olean`. Keep the next
  Bank-05 pass on final theorem/proof-search or a residual-changing proof
  bridge, not generated optimizer build scale. A 2026-07-17
  `CabolBlaster.TheoremsBank05SimpAllProof` scratch kept the same final
  `simp`/`simp_all` prelude as the admitted trace modules and ran the
  real `blaster (timeout: 10)` tail. It timed out under the 300s shell
  cap after replaying `Prepared`; the trace shape remains six
  `match applied_bank_05_misconfiguration_fake_config_defect.prop ...`
  goals. Keep Bank-05 on deeper final theorem/proof-search work, not
  final pre-normalization. A later redeemer-field split scratch in the
  same preserved workspace built `CabolBlaster.TheoremsBank05RedeemerTrace`
  and produced `TheoremsBank05RedeemerTrace.olean`, but the matching
  `CabolBlaster.TheoremsBank05RedeemerProof` strict copy exited 124
  under a 420s cap after replaying `Prepared`, with no proof `.olean`.
  Do not promote redeemer-field splitting alone as Bank-05 closure; the
  next useful path needs a smaller residual theorem/proof bridge.
  A later bank-11 source-pruning pass removed proof-only
  config-reference, victim-owner mirror, attacker-key mirror, and
  bank-continuation-lovelace assumptions plus matching unused metadata,
  while keeping the runtime cheque amount/key/signature, bank input
  presence, account balance transition, owner preservation, and attacker
  payout shape. Fresh non-theorem targets build for its nonrecursive
  94,262-byte / 1,152-line / 181-builtin profile. A later source pass
  kept exact account input/output counts but lowered the account
  datum-field witnesses to `COUNT AT LEAST 1`; warmed
  `CabolBlaster.Theorems` still times out after 300s. A later Bank-11
  bank-input witness pass changed the bank input premise from exact
  `COUNT 1` to `COUNT AT LEAST 1`, matching the runtime
  `WS-BANK-INPUTS < 1` guard; fresh non-theorem targets still build for
  the same nonrecursive profile and the generated theorem remains 12
  source hypotheses / 250 lines, while warmed `CabolBlaster.Theorems`
  still times out after 300s. A later Bank-11 cheque/source
  simplification probe added post-structural-split `try simp` over the
  current-redeemer, datum-field, signature, and account-balance-equation
  facts; it elaborated and replayed `Prepared`, but warmed `Theorems`
  still timed out under 180s. The same generated obligations timed out in
  warmed `CabolBlaster.Optimize` under 120s, so do not promote that
  source-fact simplification as a standalone fix. A later Bank-11
  witness-join probe regenerated a fresh
  `/private/tmp/cabol-bank11-witness-join` workspace with `PREP_CEK=1`;
  non-theorem targets all built, and a trace-only theorem copy showed
  four broad post-split branches with disjunctive input/output datum
  witnesses. A scratch theorem that destructured copies of `hSource7`,
  `hSource9`, and `hSource10` before the generated structural tail still
  timed out under a 600s wall cap after disabling Lean heartbeats, with a
  30s pipefail rerun returning `exit=124`; do not retry broad
  witness-copy joining as a standalone Bank-11 fix. A later Bank-11
  input/output proof-shape probe split bank/account input role
  contradictions, cleared proof-only account-input datum and
  attacker-payout witnesses, and timed out in
  `CabolBlaster.TheoremsInputContradictionClearUnused` under a 600s wall
  cap after replaying `Prepared`. A second selected-output probe drove
  the output side from the exact account-output count (`hSource8`) and
  only copied/destructured the account-output balance/owner datum
  witnesses (`hSource9`, `hSource10`) after output-list splitting; it
  timed out in `CabolBlaster.TheoremsOutputSlot` under a 600s wall cap.
  Do not promote input-role contradiction, unused-source clearing, or
  selected account-output co-location alone as the Bank-11 fix. A fresh
  2026-07-04 Bank-11 strict/prep-CEK recheck in
  `/tmp/cabol-bank11-current-proof/bank-11-cheques.blaster` rebuilt the
  current nonrecursive 94,262-byte / 1,152-line / 181-builtin profile
  through `Spec`, `Prepared`, and `Obligations`; strict `Theorems` timed
  out after 1200s, and direct warmed `Optimize` timed out under 900s
  with no `Optimize.olean`. At that checkpoint Bank-11 was grouped with
  the cheque optimizer/proof-shape scale work rather than source theorem
  tweaks or final-SMT-only work. A later 2026-07-06 final-goal `dsimp` scratch in
  `/tmp/cabol-bank11-redeemer-narrow/bank-11-cheques.blaster` removed
  the generated `have x := ctx` wrapper but left the same six residual
  `isSuccessful` goals, and the matching high-heartbeat strict theorem
  still timed out under a 360s shell cap with no `TheoremsHighHB.olean`;
  do not promote `dsimp` alone. A later Bank-11 script-hash disjointness
  scratch added a helper proving one `TxOut` cannot match both fixed bank
  and account script hashes; splicing it before first-input destructuring
  reduced the trace to three two-input residual `isSuccessful` goals
  (2,662 lines, down from six goals / 4,646 lines), but the matching
  strict `CabolBlaster.TheoremsDisjoint` run still timed out under a
  300s shell cap with no `.olean`, so treat it as branch-reduction
  evidence from that checkpoint, not closure. A later Bank-11
  redeemer-tag bridge plus generated-theorem heartbeat budget superseded
  the open status: the fresh
  `/tmp/cabol-bank11-tag-conflict-proof2/bank-11-cheques.blaster`
  prep-CEK run built `Prepared`, `Obligations`, `Theorems` (46s), and
  `Diagnostics`, so Bank-11 is now strict focused/Nix `Valid`. A later
  bank-12
  source-pruning pass removed proof-only config-reference, owner mirror,
  and bank-continuation-lovelace assumptions plus matching unused
  metadata, while keeping the runtime cheque amount/key/signature,
  owner-hash binding, account balance transition, owner preservation,
  and attacker payout shape. A later source pass kept exact account
  input/output counts but lowered the three account datum-field
  witnesses to `COUNT AT LEAST 1`; fresh
  `/tmp/cabol-bank12-lower-bound-fields` non-theorem targets build for
  its nonrecursive 95,551-byte / 1,167-line / 185-builtin profile, with
  a 13-source-hypothesis / 30-valid-context-hypothesis / 254-line
  generated theorem, but warmed `CabolBlaster.Theorems` still times out
  after 300s. A later Bank-12 bank-input witness pass changed the bank
  input premise from exact `COUNT 1` to `COUNT AT LEAST 1`, matching the
  runtime `WS-BANK-INPUTS < 1` guard; fresh non-theorem targets still
  build for the same profile and 13-source-hypothesis / 254-line theorem,
  while warmed `CabolBlaster.Theorems` still times out after 300s. A
  later Bank-12 hash-binding theorem probe exposed a generated
  `Theorems.lean` well-formedness gap: post-split simplification of the
  `EQ-BYTES(BLAKE2B-224(...), ...)` fact referenced `equalsByteString`
  without opening `PlutusCore.ByteString`. The generator now emits the
  same ByteString comparison open in `Theorems.lean` that obligations
  already used; regenerated Bank-12 theorem text confirms the open, and
  scratch theorem replay gets past name resolution but still times out
  under 180s. At that checkpoint, Bank-12 stayed
  proof-search/optimizer-shape work after the theorem-module import fix.
  A fresh 2026-07-03
  current-HEAD recheck in `/tmp/cabol-bank12-next-proof` rebuilds
  `Spec`, `Prepared`, and `Obligations` for the same nonrecursive
  95,551-byte / 1,167-line / 185-builtin profile, but warmed
  `CabolBlaster.Optimize` times out under 180s. Scratch generated-theorem
  edits that unfold script-address helpers and split input/output datum
  cases expose concrete unequal bank/account script-hash equalities, but
  a localized `simp_all` probe hits Lean's 200k-heartbeat `whnf` limit
  before Blaster. Do not promote that scratch simplification alone; at
  that checkpoint the Bank-12 track was optimizer/proof-shape scale rather
  than ByteString imports, source facts, or plain post-split `simp_all`. A
  later theorem-generator follow-up promotes datum-case splits for
  bounded input/output hypotheses that use `cabolOutputInlineDatumEquals`
  or `cabolOutputInlineDatumFieldEquals`; regenerated
  `/tmp/cabol-bank12-datum-split-proof` theorem text confirms both
  `cases outputDatum` and `cases inputDatum`, but warmed
  `CabolBlaster.Theorems` still times out under 180s. Treat that split as
  proof-shape cleanup, not Bank-12 closure. A later Bank-12
  branch-local contradiction scratch closes the one-input same-script
  branch plus the two-input same-position bank/account cases before
  output splitting, but the full scratch theorem still times out under a
  300s wall cap (`exit=124`). A trace-only checkpoint immediately after
  that input split exits cleanly (`exit=0`), so the split is cheap and at
  that checkpoint the remaining blocker was downstream output/final
  proof-search scale; do not retry early input contradiction alone as
  Bank-12 closure. A
  later payout-hypothesis clearing scratch keeps the input split, clears
  the attacker-output/lovelace premise before output splitting, and
  replays `Prepared`, but
  `CabolBlaster.TheoremsInputContradictionClearPayout` still times out
  under a 600s wall cap (`exit=124`). Do not promote payout relevance
  clearing alone; at that checkpoint Bank-12 still needed a broader
  output/final theorem bridge. A later output-witness co-location scratch
  keeps the input
  contradiction split, copies/destructures the exact account-output count
  witness (`hSource8`) plus account-output balance/owner datum witnesses
  (`hSource9`, `hSource10`) after output-list splitting, leaves the
  attacker-payout premise intact, and replays `Prepared`, but
  `CabolBlaster.TheoremsOutputCoLocate` still times out under a 600s wall
  cap (`exit=124`). Do not promote output witness co-location alone as
  Bank-12 closure. A later bank-13
  source-pruning pass removed proof-only config-reference, owner
  mirror, and bank-continuation-lovelace assumptions plus matching unused
  metadata, while keeping the runtime cheque amount/key/signature,
  owner-hash binding, account balance transition, owner preservation,
  valid-cheque-id before/after witnesses, and attacker payout shape.
  A later source pass kept exact account input/output counts but lowered
  all five account datum-field witnesses to `COUNT AT LEAST 1`; fresh
  `/tmp/cabol-bank13-lower-bound-fields` non-theorem targets build for
  its nonrecursive 136,161-byte / 1,654-line / 245-builtin profile, with
  a 16-source-hypothesis / 33-valid-context-hypothesis / 278-line
  generated theorem, but warmed `CabolBlaster.Theorems` still times out
  after 300s. A later Bank-13 bank-input witness pass changed the bank
  input premise from exact `COUNT 1` to `COUNT AT LEAST 1`, matching the
  runtime `WS-BANK-INPUTS < 1` guard; fresh non-theorem targets still
  build for the same profile and 16-source-hypothesis / 278-line theorem,
  while warmed `CabolBlaster.Theorems` still times out after 300s. A
  later Bank-13 regeneration confirmed the theorem-module ByteString
  comparison open is now present next to the `equalsByteString`
  owner-hash hypothesis; a warm 180s theorem rerun built `Spec` and
  `Obligations`, then timed out in `Theorems`. At that checkpoint,
  Bank-13 was past the theorem-module well-formedness issue and stayed
  proof-search/optimizer shape work. A follow-up Bank-13 scratch theorem added
  post-address-split `try simp` over the current-redeemer, signature,
  balance-equation, owner-hash binding, and matching valid-context facts;
  it elaborated but still timed out in warmed `Theorems` under 180s, so
  do not promote that simplification as a standalone fix. A fresh
  2026-07-03 current-HEAD recheck in `/tmp/cabol-bank13-next-proof`
  rebuilds `Spec`, `Prepared`, and `Obligations` for the same
  nonrecursive 136,161-byte / 1,654-line / 245-builtin profile, but
  warmed `CabolBlaster.Optimize` times out under 180s. At that
  checkpoint Bank-13 stayed on cheque optimizer/proof-shape scale work
  rather than ByteString import cleanup or source Blasterization. A fresh
  2026-07-04 strict recheck in
  `/tmp/cabol-bank13-current-proof/bank-13-almost-there.blaster`: `Spec`,
  `Prepared`, and `Obligations` build for the current nonrecursive
  136,161-byte / 1,654-line / 245-builtin profile; strict
  `CabolBlaster.Theorems` fails with a deterministic `whnf` heartbeat at
  `CabolBlaster/Theorems.lean:14`, and direct warmed
  `CabolBlaster.Optimize` times out under a 900s shell cap with no
  `Optimize.olean`. At that checkpoint Bank-13 stayed on
  optimizer/proof-shape scale after preparation. A later
  input-disjointness theorem probe closes the
  one-input and same-position two-input bank/account
  script-hash contradiction branches with a cheap trace checkpoint
  (`exit=0`), but the full theorem still times out under 300s
  (`exit=124`), so do not promote early input contradiction as a
  standalone Bank-13 fix. A later prune-unused scratch kept that input
  split and cleared the account-input datum witnesses plus
  attacker-output/lovelace premise before output splitting; it replayed
  `Prepared` and entered
  `CabolBlaster.TheoremsInputContradictionPruneUnused`, but still timed
  out under a 600s wall cap (`exit=124`). Do not promote relevance
  pruning alone; at that checkpoint Bank-13 still needed a broader
  output/final theorem or optimizer residual bridge. A later
  output-witness co-location scratch
  keeps the input split, copies/destructures the exact account-output
  count witness (`hSource10`) plus account-output balance, owner, and
  valid-cheque-id-after datum witnesses (`hSource11`..`hSource13`) after
  output-list splitting, leaves the attacker-payout premise intact, and
  replays `Prepared`, but `CabolBlaster.TheoremsOutputCoLocate` still
  times out under a 600s wall cap (`exit=124`). Do not promote output
  witness co-location alone as Bank-13 closure. The later redeemer-tag
  bridge supersedes the Bank-12/13 open status above; treat bank-01,
  bank-04..05, and bank-07..10 as strict proof-closure work over
  nonrecursive generated profiles, and treat Bank-00 as theorem/source
  predicate refinement after its strict SMT counterexample. None of these
  are missing in-source Blaster sections.
  A 2026-06-19 follow-up closed the earlier `ctf-01-sell-nft`
  preparation timeout by adding bounded
  `FIELD-INDEX OUTPUTS OCCURS 1 TIMES` context metadata and a
  proof-friendly lovelace lookup for
  `count-tx-outputs-at-address-with-lovelace-at-least`: the runtime
  helper now avoids the recursive output walker when `OUTPUTS` is
  bounded and uses a finite canonical ADA map lookup instead of the
  generic recursive asset lookup. Generated Blaster predicates use
  `cabolOutputsAtAddressLovelaceAtLeastCountBounded n` for bounded
  `OUTPUTS` contexts. The focused strict Nix gate for
  `ctf-01-sell-nft` builds `CabolBlaster.Prepared`,
  `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
  `CabolBlaster.Diagnostics`; the theorem build reports `Valid`.
  A 2026-06-19 follow-up closed the CTF 03 multisig-treasury
  forged-multisig proof path by extending bounded theorem predicates
  for `INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD ... EQUAL TO ...`
  and `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD ... EQUAL TO ...`
  to use finite serialized-Data scans whenever the contract declares
  matching `FIELD-INDEX INPUTS/OUTPUTS OCCURS n TIMES` linkage
  metadata. The same lowering is available for bounded
  `REFERENCE-INPUTS` datum-field equality. This keeps bounded theorem
  premises aligned with prepared validator shape; do not move these
  bounded datum-field predicates back to recursive typed TxInfo helpers
  without new proof evidence. CTF 03 now declares one input and one
  output in its context shape, so its runtime datum reads, output
  payment check, and source theorem predicates all use bounded scans.
  Regenerating `ctf-03-multisig-treasury` records
  `proofPreparation: phase=nonrecursive, recursiveUplc=False,
  recursiveListWalker=False` with 36,809 UPLC text bytes, 469 manifest
  lines, and 87 manifest-counted builtins. The focused strict Nix gate
  builds `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
  build reports `Valid`.
  A 2026-06-20 pass closed the CTF 04 tipjar unbounded-message proof
  path. Runtime `sum-input-value-at-script` / `sum-output-value-at-script`
  and `ASSERT CONTINUING ... HAS-VALUE "" ""` now use bounded finite
  lovelace scans when the contract declares matching
  `FIELD-INDEX INPUTS/OUTPUTS OCCURS n TIMES` metadata and the asset is
  ADA (`"" ""`), while preserving the recursive generic asset fallback
  for unbounded or non-ADA calls. The CTF-04 theorem uses
  `INPUTS/OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET "" ""
  TOTAL-QUANTITY ...` plus
  `OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM TIP-DATUM REPLACING
  MESSAGES BY UPDATED-MESSAGES COUNT 1`; generated source predicates
  read typed `TxInfo` fields for script-count and lovelace totals and
  serialized Data only for datum equality. The focused strict Nix gate
  `BLASTER_CTF_CASES=ctf-04-tipjar make test-blaster-ctf-nix` builds
  `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
  build reports `Valid`.
  A 2026-06-20 follow-up added bounded `FIELD-INDEX OUTPUTS OCCURS
  1 TIMES` context metadata to
  `ctf_05_purchase_offer_shared_sale_defect.cabol` and made runtime
  `sum-output-value-at-address` finite-scan declared bounded outputs
  before using the exact generic value-map lookup on matching outputs.
  Regenerating `ctf-05-purchase-offer` at `-O 3` reduced the profile
  from 10,435 bytes / 150 lines / 26 builtins to 9,487 bytes /
  138 lines / 26 builtins. The generated project still records a
  `recursive-list-walker` profile and a focused strict Nix probe was
  still in `CabolBlaster.Prepared` after several minutes, so the next
  CTF-05 proof step is native-asset `Value` map proof preparation,
  not output-list bounding or theorem syntax.
  A 2026-06-20 follow-up closed that step: CTF-05 now declares bounded
  output `Value` map metadata
  (`SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES` and
  `SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES`), runtime
  `sum-output-value-at-address` lowers both the output scan and nested
  value-map lookup without recursive walkers when those bounds are
  present, and generated Blaster output-address asset predicates use a
  serialized bounded `TxOut`/`Data.Map` scan instead of the recursive
  typed helper. The same pass fixed nested linkage field codegen by
  retaining intermediate group field positions during field-analysis,
  so operands such as
  `SOLD-POLICY-ID OF SOLD-ASSET OF OFFER-REDEEMER` extract through the
  nested `Data.Constr` chain instead of collapsing to the top-level
  field position. Generated theorem proofs also promote
  `cabolIntegerEquals actual expected` source hypotheses to `actual =
  expected` facts before invoking Blaster, avoiding the previous
  `normMVar` failure on the bounded serialized predicate. Verified
  2026-06-20:
  `BLASTER_CTF_CASES=ctf-05-purchase-offer
  BLASTER_CTF_WORKDIR=/tmp/cabol-ctf05-eq-strict
  BLASTER_CTF_KEEP_WORKDIR=1 make test-blaster-ctf-nix`
  built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
  build reported `✅ Valid` with a nonrecursive profile.
  A 2026-06-20 CTF-06 tipjar-v2 pass added bounded script-hash
  native-asset support without reopening theorem syntax. Runtime
  `sum-input-value-at-script` / `sum-output-value-at-script` now finite
  scan declared `FIELD-INDEX INPUTS/OUTPUTS OCCURS n TIMES` lists and
  use declared `SCR-INPUT-VALUE-*` / `SCR-OUTPUT-VALUE-*` map bounds for
  non-ADA assets; missing value-map bounds retain the recursive map
  walker fallback. Generated Blaster
  `INPUTS/OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... TOTAL-QUANTITY
  ...` predicates likewise use bounded serialized `TxInInfo`/`TxOut`
  `Data.Map` scans when both the outer list and nested value map bounds
  are present. `ASSERT CONTINUING OUTPUT n ... HAS-VALUE ...` now reads
  output `n` directly after the `AT SCRIPT-HASH` check instead of
  aggregating every output at the script again, matching the syntax and
  avoiding duplicated output scans. The CTF-06 fixture declares the
  exploit shape as one script input, one script output, two total input
  value policies (ADA plus the selected native policy), and two total
  output value policies with one token each; redundant value/count
  clauses were removed from the final continuation assertion because
  the procedure already checks those values before the datum assertion.
  A 2026-06-25 correctness follow-up changed the input policy bound
  from one to two after review showed that bounded indexed asset
  lookups scan total serialized `Value` map policy entries, so a
  one-policy input bound could miss the selected native policy when ADA
  occupies the first slot. The corrected CTF-06 profile was 35,859 bytes
  / 451 lines / 62 builtins; a follow-up elides a dead final
  `ASSERT CONTINUING OUTPUT` sequence binder, reducing that profile to
  35,685 bytes / 449 lines / 62 builtins. A subsequent follow-up shares
  the bounded non-lovelace asset lookup function when the same already
  bound policy/token operands and map bounds are used more than once,
  reducing the current CTF-06 profile to 28,553 bytes / 363 lines / 54
  builtins. A follow-up
  replaced the fixture's aggregate single-script value reads with indexed
  `value-of-input-asset` / `value-of-output-asset` calls, relying on
  the existing exact script input/output count guards and declared
  value-map bounds. A later
  follow-up fuses discarded single-destination `COMPUTE` temporaries
  into immediate reject guards; it applies to the CTF-06 minimum-tip
  guard and changes the emitted artifact control shape. A subsequent
  2026-06-27 correctness follow-up fixed that fused
  `COMPUTE ...` / `IF computed < ... REJECT` polarity so the emitted
  validator rejects when the source reject condition is true; the
  focused `compute_reject_guard_test` covers both accept and reject
  under `pluc` and is included in O3 correctness coverage. A subsequent
  follow-up routes literal `"" ""` indexed ADA reads through the direct
  lovelace lookup instead of the generic native-asset bounded map path,
  and the CTF-06 fixture uses that literal form for its input/output
  lovelace reads. A 2026-06-25 follow-up caches the one-slot
  `txInfo.inputs` field and bounded `txInfo.outputs` field once in the
  V3 preamble, so helper and assertion lowerings reuse the same field
  decode. Another 2026-06-25 follow-up caches repeated indexed
  `inputs[n].resolved.value` / `outputs[n].value` pair-list decodes at
  first use, which keeps later indexed lovelace/native-asset reads at
  the same slot from re-navigating the same `TxOut.value` map while
  preserving the original guard ordering. A further 2026-06-25
  follow-up caches indexed `outputs[n]`/`inputs[n]` `TxOut` field lists
  at first value/assertion use, so later output assertions can reuse the
  field list already decoded by the indexed value read without moving
  reads before the original program point. A later 2026-06-25 UPLC
  optimizer follow-up keeps multi-use non-total decoder bindings shared
  instead of inlining and duplicating partial `UnListData` /
  `UnConstrData` work. Another 2026-06-25 follow-up caches repeated
  linkage leaf asset-key operands at their first value-lookup use, so
  the CTF-06 `JUNK-POLICY-ID` and `JUNK-ASSET-NAME` redeemer fields are
  decoded once and shared by both input/output indexed asset checks.
  Another 2026-06-25 follow-up caches repeated linkage record field
  lists at the first simple statement that reads a sibling field, so the
  CTF-06 redeemer field list is decoded once for `REQUIRED-LOVELACE`,
  `JUNK-*`, and `UPDATED-MESSAGES` field reads without hoisting that
  partial decode ahead of the first redeemer-field guard. Another
  2026-06-25 refinement lets those record/leaf caches wrap immediate
  fused bounded value-sum guards and builds leaf caches from an in-scope
  record field-list cache when available. Another 2026-06-25 follow-up
  decodes cached bounded `txInfo.outputs` once in the V3 preamble and
  reuses that list across output scans and indexed `outputs[n]` access.
  Another 2026-06-25 follow-up constructs the expected
  `ScriptCredential` once per bounded script-hash scan and compares
  ledger-origin credentials directly with `equalsData` instead of
  destructuring each credential. Another follow-up reuses that selected
  `ScriptCredential` cache for repeated indexed output script-hash
  assertions, so `ASSERT OUTPUT ... AT SCRIPT-HASH ...` can compare the
  whole payment credential directly instead of re-destructuring the
  credential tag and hash. A later follow-up threads the exact bounded
  output-count guard fact through straight-line CPS, so with
  `OUTPUTS OCCURS 1` a preceding `count-tx-outputs-at-script == 1`
  over an immutable selected script hash proves a later
  `ASSERT OUTPUT 0 AT SCRIPT-HASH ...` check and the continuing
  assertion only emits its remaining datum/value clauses. Another
  refinement binds the output 0 TxOut field list decoded by that
  exact-count guard in the guard success branch, so later indexed
  output value/datum clauses reuse it without moving partial list access
  ahead of the guard's `nullList`. A matching input-side refinement
  binds the `inputs[0].resolved` TxOut field list decoded by an exact
  `count-tx-inputs-at-script == 1` guard in the guard success branch,
  so later indexed input value clauses reuse it without moving partial
  list access ahead of the guard's `nullList`. A direct reject-guard
  lowering now handles single-branch `IF ... IS NOT EQUAL ... REJECT`
  by branching on the positive equality check instead of materializing
  a negated boolean, removing the two CTF-06 theorem witness-mismatch
  inversions. The CTF-06 theorem now carries the input lovelace and
  input junk quantity facts directly as source predicates, using
  grouped theorem arithmetic for `REQUIRED-LOVELACE - 5000000`; the
  validator no longer emits runtime-only theorem witness mismatch
  guards.
  Regenerating
  `ctf-06-tipjar-v2` at
  `-O 3` now records `proofPreparation:
  phase=nonrecursive, recursiveUplc=False, recursiveListWalker=False`
  with 28,553 UPLC text bytes, 363 manifest lines, and 54
  manifest-counted builtins. Verified 2026-06-20:
  direct Nix-backed
  `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations`
  builds both targets for CTF-06. A prior focused
  `BLASTER_CTF_TARGETS=CabolBlaster.Prepared` run with
  `BLASTER_LAKE_TIMEOUT_SECONDS=300` timed out in
  `CabolBlaster.Prepared` against the previous larger nonrecursive
  profile. After the Nix-built Blaster dependency closure was realized
  locally, a 2026-06-25 rerun against the earlier 46,031-byte /
  578-line / 104-builtin profile also timed out after 300 seconds.
  A follow-up 2026-06-25 rerun against the then-current 43,769-byte /
  551-line / 93-builtin profile still timed out in
  `CabolBlaster.Prepared` after 300 seconds. A later 2026-06-25 focused
  Nix rerun against the then-current 43,275-byte / 545-line / 83-builtin
  profile still timed out in `CabolBlaster.Prepared` after 300 seconds.
  A 2026-06-25 focused Nix rerun against the then-current 41,853-byte /
  525-line / 77-builtin profile still timed out in
  `CabolBlaster.Prepared` after 300 seconds. A focused Nix rerun against
  the then-current 38,078-byte / 480-line / 68-builtin profile still
  timed out in `CabolBlaster.Prepared` after 300 seconds. A focused Nix
  rerun against the then-current 36,910-byte / 466-line / 66-builtin
  profile still timed out in `CabolBlaster.Prepared` after 300 seconds. A
  focused Nix rerun against the then-current 36,204-byte / 457-line /
  65-builtin profile still timed out in `CabolBlaster.Prepared` after
  300 seconds. A focused Nix rerun against the then-current
  35,329-byte / 445-line / 62-builtin profile still timed out in
  `CabolBlaster.Prepared` after 300 seconds. A focused Nix rerun
  against the then-current 34,369-byte / 433-line / 62-builtin profile
  still timed out in `CabolBlaster.Prepared` after 300 seconds. A
  focused Nix rerun against the then-current 31,930-byte / 404-line /
  58-builtin profile still timed out in `CabolBlaster.Prepared` after
  300 seconds. After the input `Value` policy bound was corrected from
  one total policy slot to two, a focused Nix rerun against the
  35,859-byte / 451-line / 62-builtin profile also timed out in
  `CabolBlaster.Prepared` after 300 seconds. A focused Nix rerun against
  the then-current 35,685-byte / 449-line / 62-builtin profile also
  timed out in `CabolBlaster.Prepared` after 300 seconds. A focused Nix
  rerun against the then-current 28,553-byte / 363-line / 54-builtin
  profile also timed out in `CabolBlaster.Prepared` after 300 seconds.
  The current CTF-06 profile gets through `Prepared` and `Obligations`
  with `BLASTER_LAKE_PREP_CEK=1`, but current-HEAD proof closure needs
  the legacy list-case prep flag. The focused full CTF-06 proof gate
  passes with the normal 1200s timeout under:
  `BLASTER_CTF_CASES=ctf-06-tipjar-v2 BLASTER_LAKE_REUSE=0 BLASTER_LAKE_PREP_CEK=1 BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200 make test-blaster-ctf-nix`.
  It builds `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; preserved
  evidence reports `Valid` in `/tmp/cabol-ctf06-legacy-target`.
  `make test-blaster-ctf-06-nix` wraps that invocation. CTF-06 is
  therefore no longer blocked on Blaster
  preparation scale, source syntax, value-map lowering,
  cold dependency-cache setup, or a recursive UPLC list walker.
  The 2026-06-27 Blaster stuck RCA added opt-in runner probes:
  `BLASTER_LAKE_PREP_TRACE=1` for `#prep_uplc` phase markers,
  `BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=N` for experimental fuel-chunked
  `#prep_uplc` CEK preparation in non-shared generated workspaces, and
  `BLASTER_LAKE_OPT_TRACE=1` for optimizer counters around
  `Optimize.main`, `optimizeExprAux`, match reduction, constant-match
  propagation, and function propagation, plus
  `cabol-opt-profile.log`, `cabol-reduce-match.log`, and the
  single-line `cabol-reduce-match-current.log` in traced workspaces so
  future probes are not dependent on Lake relaying Lean stdout/stderr.
  Decision recorded 2026-06-27: use opt-in checkpointing as the
  least-invasive Blaster-side first mitigation; it must stay disabled
  unless explicitly requested and must not patch the shared Lake
  workspace cache.
  A warm CTF-06 probe had `lake update` at 22.161s, built
  `CabolBlaster.Spec` in 7.3s, and timed out in
  `CabolBlaster.Prepared` after 300.167s; a later
  optimizer-instrumented run rebuilt the patched dependencies, built
  `Spec` in 4.5s, and timed out in `Prepared` after 600.192s. Neither
  run produced `Prepared.olean`, `Prepared.ilean`, or generated C.
  Live stack samples supply the current investigative counters: sample
  1 had 3,250 samples in `Blaster.Optimize.Optimize_main`, 773 in
  `optimizeExprAux`, 681 in `OptimizeMatch.reduceMatch?`, 419 in
  `reduceMatch?.tryReduction?`, and 406 in Lean WHNF; sample 2 had
  3,807 / 1,285 / 1,132 / 750 / 713 for the same stack; the
  lower-overhead v3 counter build still had 3,445 / 932 / 846 / 566 /
  539, with counter overhead no longer hot and `FunPropagation` only a
  secondary frame.

  The v6/v8 candidate logger made the active site concrete. A warm 180s
  `CabolBlaster.Prepared` probe timed out with
  `cabol-reduce-match-current.log` at
  `PlutusCore.UPLC.CekMachine.runSteps.match_1`, phase `before-whnf`,
  fuel literal `8984`, and `State.Eval` depth 82. Periodic
  `runSteps` samples ranged from fuel 8795 to 9918, so the 10,000-fuel
  preparation was still around the first 10-12% of bounded CEK
  execution when it timed out. A later v8 trace resolved CEK
  environment bindings and timed out at fuel 9057 with `runSteps` before
  WHNF on an `Eval` state whose active term was `Var(dbi_22)` under an
  `EqualsData` argument frame; `dbi_22` resolved to `VCon(Const.Data)`.
  Nearby periodic samples show `SndPair (UnConstrData data)`,
  `HeadList`, `IfThenElse`, and `LessThanInteger` frames, which ties the
  hot path to decoded datum/value evaluation in the continuing-output
  assertion/value checks. Calibration targets in the same disposable
  workspace showed a 1,000-fuel variant timing out after 120s with final
  fuel 90, while a 100-fuel variant completed in 11.971s after
  1,334,443 optimizer iterations, 19,704 `reduceMatch?` calls, and
  15,982 successful reduce-match WHNF cache entries. The first
  checkpointing prototype validation rebuilt a disposable CTF-06
  workspace with `BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=50` and built
  `CabolBlaster.PreparedFuel100`, but that build was not proof progress:
  the prototype used `cekExecuteProgram` at chunk boundaries, and
  PlutusCore's `runSteps` returns `State.Error` when fuel reaches zero,
  so an unfinished intermediate chunk collapsed the prepared proposition
  to `fun _ => State.Error`. The corrected checkpoint path starts from
  the initial CEK state, uses a resumable intermediate runner whose
  zero-fuel case returns the current state, and reserves normal
  `runSteps` exhaustion for the final chunk.

  Focused 2026-06-28 probes with the corrected path show the remaining
  scale problem rather than a theorem mismatch: 51 fuel with chunk 50
  built `Prepared` in 5.5s and printed constant `State.Error`, 501 fuel
  with chunk 50 built in 171s after 15,598,844 optimizer stack steps and
  also printed constant `State.Error`, full 10,000 fuel with chunk 50
  was still CPU-bound in Lean when killed after 627.719s, and full
  10,000 fuel with chunk 500 was still CPU-bound when killed after
  768.586s. At that historical checkpoint, the blocker was Blaster
  `#prep_uplc`
  CEK-preparation scale over the whole imported CTF-06 UPLC program,
  with `runSteps` / `step` match reduction and WHNF as the hot
  mechanism. It is not `#import_uplc`, missing CABOL syntax/lowering,
  cold Lake dependency cache, SMT solving, recursive UPLC walkers,
  textual builtin count, or one isolated CABOL/UPLC source span. The
  CTF-06 theorem had been tightened to include the runtime one-input
  guard and whole-datum replacement predicate, but proof was still
  blocked before theorem solving. The then-next mitigation work was to
  make
  Blaster checkpointing cheap on real preserved CEK states, likely by
  combining checkpointing with memoized CEK state normalization or
  stronger `runSteps` / `step` match-reduction caches upstream.
  Source-map correlation remains useful for user-facing attribution
  (`lov_*`, `voab_*`, `link_*`, and theorem lines 60-86), but the
  optimizer's active expression is the whole-program CEK state.
  A 2026-06-29 RCA follow-up opened upstream Lean-blaster issue #138
  and validated the next local mitigation: checkpoint chunks now thread
  a sanitized optimizer `TranslateEnv` so reusable global / WHNF /
  matcher / function caches survive, while local rewrite cache,
  hypothesis context, match context, visited-recursion state, options,
  restart flag, local context, and SMT state are reset at chunk
  boundaries. On the 501-fuel / chunk-50 CTF-06 profile this reduced
  optimizer stack steps from 15,598,844 to 12,995,851 and preserved a
  154,236-entry WHNF cache, but the build still took 354.723s and
  remained dominated by CEK-state match reduction. The proper upstream
  fix for #138 is therefore not cache reuse alone; it is a
  CEK-specialized `#prep_uplc` preparer that evaluates `State` / `Term`
  / `Frame` constructors in a fuel-bounded meta-level loop, residualizes
  only genuinely symbolic ledger-data computations, and emits the
  prepared state directly instead of presenting `runSteps` / `step` as a
  giant expression to the generic optimizer. A real fuel-51 / chunk-50
  smoke rebuilt patched `PlutusCore.UPLC.PreProcess`, completed
  `CabolBlaster.Prepared`, and printed `fun ctx => State.Error`,
  confirming the final chunk still keeps normal fuel-exhaustion
  semantics.
  `scripts/compare_ctf06_aiken.sh` now gives an apples-to-apples
  serialized UPLC baseline: using the
  upstream committed Aiken blueprint (`AIKEN_SKIP_BUILD=1`, because
  current `nixpkgs#aiken` exits nonzero rebuilding the old project),
  CABOL CTF-06 is 619 flat bytes versus upstream Aiken at 1,945 flat
  bytes. Treat textual UPLC byte counts as secondary because CABOL and
  Aiken use very different pretty-printer layouts. A representative
  native-shape `pluc` fixture now accepts for both artifacts: CABOL V3
  single-context CTF-06 costs 37,520,479 CPU / 72,476 mem, while
  upstream Aiken V2 datum-redeemer-context costs 93,728,176 CPU /
  312,918 mem for the same semantic tipjar update. This is not an exact
  ABI/context comparison, but it is the current best on-chain-cost
  signal; CABOL's higher textual builtin count comes from inlined
  data/map/list destructuring and is not a dynamic-call count.
  A follow-up local CEK-specialized `#prep_uplc` prototype made the
  proper Blaster-side fix more concrete but is not ready to ship as the
  default runner path. The prototype avoids the generic `runSteps` /
  `step` optimizer loop and gets through the early CTF-06 CEK states
  quickly, but the first complete semantic attempt exposed three
  required correctness details for any final implementation:
  `UnConstrData` must return `Const.Pair (Const.Integer tag,
  Const.ConstDataList fields)`, not a pair of raw `Integer` and
  `List Data`; `FstPair` / `SndPair` must project symbolic pairs with
  `Prod.fst` / `Prod.snd` instead of assuming a concrete `Prod.mk`; and
  `HeadList` / `TailList` / `NullList` must handle generic
  `Const.ConstList` as well as the CABOL-heavy `ConstDataList` and
  `ConstPairDataList` cases. With those semantic fixes in place, the
  constant `fun _ => State.Error` collapse disappeared as the active
  failure mode, but CTF-06 still became CPU-bound in `Prepared.lean`:
  10,000 fuel hit Lean's default 200,000-heartbeat `whnf` cap, and an
  unlimited-heartbeat run stayed CPU-bound past 100 seconds before being
  killed. Residualizing symbolic `ifThenElse` through an irreducible
  continuation helper reduced one eager-branch source but did not finish
  CTF-06 under a 120s guard. At that historical checkpoint, the next
  proper fix was therefore
  residual-sharing/memoization for symbolic CEK continuations and
  symbolic data/list case residuals, not more checkpoint cache tuning
  and not CABOL UPLC reshaping.
  A follow-up local runner patch (`BLASTER_LAKE_PREP_CEK=1`) now ships
  that CEK-specialized preparer as an opt-in, generated-workspace-only
  mitigation. It applies a local PlutusCore `PreProcess.lean` patch,
  avoids the generic `runSteps` optimizer path for preparation, keeps
  the corrected builtin semantics above, and specializes symbolic
  data/list/pair-list continuations enough for CTF-06
  `CabolBlaster.Prepared` to complete. It also enables the new
  `BLASTER_LAKE_MATCH_FASTPATH=1` Blaster patch, which selects
  known-constructor match alternatives directly and falls back to the
  existing reducer when patterns are unknown. A follow-up local runner
  patch, `BLASTER_LAKE_PROOF_FASTPATH=1`, is also implied by
  `BLASTER_LAKE_PREP_CEK=1`; it reduces known Data/List/CEK case
  wrappers and `isSuccessful`/`isHaltState` over known CEK states before
  generic branch optimization. A traced CTF-06 scratch run confirmed the
  generic matcher-WHNF path was removed (`reduceMatch.try` stayed at
  zero). The disposable CTF-06 workspace built `CabolBlaster.Prepared`
  with full 10,000 fuel; generated module time ranged from 1.7s to 15s
  after dependency replay, depending on which selective
  continuation-specialization variant was under test.
  A 2026-06-29 proper-fix follow-up changed both the direct and generic
  matcher reducers to apply selected alternatives through
  `betaReduceRhs`, fixing the nullary-alternative `Unit` thunk mismatch
  found in #138 RCA. The proof fast path also now recursively pushes
  success predicates through known CEK/Data/List cases, handles Plutus
  bool `ifThenElse`, and preserves compact Prop-valued matcher apps
  instead of optimizing all branches. Verified with
  `scripts/test_blaster_manifest_runner.sh` and a cold generated CTF-06
  run: `CabolBlaster.Optimize` builds successfully under
  `BLASTER_LAKE_PREP_CEK=1` and reports the expected `Undetermined`
  diagnostic in 1.7s. A later 2026-06-30 proof-fastpath follow-up closed
  the remaining theorem-side context reduction gap: the focused full
  CTF-06 gate now builds `Prepared`, `Obligations`, `Theorems`, and
  `Diagnostics`, and `CabolBlaster.Theorems` reports `✅ Valid`.
  A 2026-06-30 proper-fix follow-up removed the remaining theorem-side
  optimizer runaway by making the known-case/projection simplifier
  binder-safe, adding a narrow final known-case sweep, normalizing
  selector/projection spines under case discriminators, reducing generated
  matcher helpers, and fixing ByteString relational SMT routing. The
  CABOL theorem generator now also aligns generated source predicates
  with imported UPLC equality (`equalsData` for Data/script credentials),
  preserves `cabolCurrentRedeemerPresent`, and emits structural
  context/list/datum splits for singleton spending theorems. A fresh
  follow-up teaches the local theorem runner to reduce ledger
  `mkDataConstr` and known `txInfoInputsToListData` /
  `txInfoOutputsToListData` serializers over concrete list spines.
  Historical prep-CEK CTF-06 runs reached `Valid`, but current-HEAD
  focused evidence routes `make test-blaster-ctf-06-nix` through the
  legacy list-case prep profile
  (`BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` on top of prep-CEK). The
  final symbolic `Value` map/list arithmetic branch is closed by the
  local proof-fastpath equality-map relational rewrites plus Plutus
  integer builtin reduction, without weakening the in-source theorem.
  A 2026-06-20 CTF-07 multisig-treasury-v2 pass added bounded context
  metadata for the validation-token escape witness: two inputs, one
  output, one signatory, and one policy/token slot in both input and
  output native-asset `Value` maps. The theorem now mirrors the
  validator body more precisely by assuming the multisig input count
  and validation-token input total before the treasury-input,
  no-multisig-output, attacker-output-token, and attacker-signature
  predicates. A 2026-06-20 follow-up keeps the existing compact
  all-slots-match boolean path for exact counts equal to the declared
  bound, adds a compact zero-match boolean path for exact `COUNT 0`
  guards, and routes non-zero sub-bound literal counts through a fused
  bounded count + compare instead of duplicating exact-cardinality
  branches. A later follow-up specializes exact `COUNT 1` guards over a
  declared two-slot input/output list to a finite exact-one boolean check
  instead of materializing an integer count, removing integer
  accumulation from the common two-slot witness shape. A later follow-up
  also recognizes immediate bounded
  `sum-input-value-at-script` / `sum-output-value-at-script` /
  `sum-output-value-at-address` reject guards and compares the bounded
  sum directly when the `RETURNING` variable is discarded, preserving the
  old materialized result path when later code reuses it or bounds are
  absent. A 2026-06-25 follow-up decodes cached bounded
  `txInfo.outputs` once in the V3 preamble for output scans but
  deliberately leaves the two-slot `txInfo.inputs` scans local, because
  caching that input shape worsened the CTF-07 byte profile. Another
  2026-06-25 follow-up lets linkage record-field
  and leaf-key caches wrap immediate fused bounded value-sum guards, so
  the validation policy/name fields decode once at first use and the
  later attacker-output and signature checks reuse the cached redeemer
  field list. Another 2026-06-25 follow-up constructs expected
  `ScriptCredential` data once for bounded script-hash input/output
  scans and compares ledger-origin credentials directly, avoiding
  repeated credential tag/hash destructuring. Another 2026-06-25
  follow-up fuses adjacent exact-one
  `count-tx-inputs-at-script` guards over the declared two-input witness
  into one status-returning bounded scan, preserving the original first
  vs second count reject reason while avoiding a second input-list pass.
  The one-slot bounded `sum-output-value-at-address` asset path also
  returns the matched amount directly instead of materializing an
  accumulator add. Another 2026-06-25 follow-up fuses that two-input
  count status scan with the later validation-token
  `sum-input-value-at-script` guard when the value hash is one of the
  counted scripts. The intervening zero-output guard still runs before
  the value reject, preserving source reject ordering while avoiding the
  standalone input value scan. Regenerating
  `ctf-07-multisig-treasury-v2` at `-O 3`
  records `proofPreparation: phase=nonrecursive, recursiveUplc=False,
  recursiveListWalker=False` with 40,921 UPLC text bytes, 517 manifest
  lines, and 66 manifest-counted builtins after the UPLC optimizer
  stopped duplicating multi-use partial decoder bindings. The focused
  Nix-backed
  `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations`
  gate builds both targets for CTF-07. Earlier 2026-06-25 prepared-only
  runs against larger profiles timed out under 300-second caps. Current
  preserved evidence uses `BLASTER_LAKE_REUSE=0`,
  `BLASTER_LAKE_PREP_CEK=1`,
  `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1`, and
  `BLASTER_LAKE_TIMEOUT_SECONDS=1200`; it built
  `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`, and the
  theorem target reported `Valid` in `/tmp/cabol-ctf07-prep-cek`.
  `make test-blaster-ctf-07-nix` is now the focused wrapper for this
  legacy list-case proof gate.
  Historical CTF-08 pre-closure notes follow; they are superseded by the
  later strict `Valid` runs recorded below.
  A later 2026-06-19 pass added bounded `FIELD-INDEX INPUTS OCCURS
  2 TIMES` and `FIELD-INDEX OUTPUTS OCCURS 2 TIMES` context metadata
  to `ctf_08_lending_missing_borrower_payment_defect.cabol`. Its
  runtime script-count checks and output-address lovelace check now
  share the existing bounded lowerings, and generated Blaster
  predicates use `cabolInputsAtScriptHashCountBounded 2`,
  `cabolOutputsAtScriptHashCountBounded 2`, and
  `cabolOutputsAtAddressLovelaceAtLeastCountBounded 2`. Regenerating
  `ctf-08-lending` now records a nonrecursive proof-preparation
  profile, and the Nix-backed source-obligation gate builds
  `CabolBlaster.Spec` and `CabolBlaster.Obligations`. At that point, the
  full strict Nix gate still timed out in `CabolBlaster.Prepared` after
  300 seconds despite `recursiveUplc=False`; the recorded UPLC text
  bytes, line count, and builtin count were used while triaging this as a
  proof-preparation scale issue rather than a recursive-list lowering
  issue.
  Follow-up 2026-06-19: the CTF strict proof and audit paths now
  generate CTF Blaster artifacts with `-O 3` by default. Preserving
  strict field-selection bindings and sharing the continuation after
  each bounded scan step reduced CTF-08's proof-preparation profile to
  33,042 bytes, 423 manifest lines, and 70 builtins. A focused
  Nix-backed `CabolBlaster.Prepared` build once succeeded in 184
  seconds, and a full strict CTF-08 run then built `Prepared` and
  `Obligations` before failing in `CabolBlaster.Theorems` with
  unsolved goals. Later current-HEAD reruns are not consistently past
  preparation: a 2026-06-19 focused
  `BLASTER_CTF_CASES=ctf-08-lending
  BLASTER_CTF_TARGETS=CabolBlaster.Prepared
  BLASTER_LAKE_TIMEOUT_SECONDS=300 make test-blaster-ctf-nix`
  run timed out in `CabolBlaster.Prepared` with the same nonrecursive
  33,042-byte / 423-line / 70-builtin manifest profile. Treat the
  remaining CTF-08 issue as preparation/proof-shape scale first, with
  theorem proof search still expected to be the next blocker once
  preparation reliably finishes inside CI limits.
  Follow-up 2026-06-19: bounded theorem predicates with declared
  `FIELD-INDEX ... OCCURS n` metadata now render their CTF-08 source
  hypotheses over the same serialized `txInfoInputsToListData` /
  `txInfoOutputsToListData` shape as the prepared validator. Literal
  finite counts now lower to exact boolean cardinality propositions
  over those first-`n` serialized entries, while nonliteral finite
  counts retain exact integer equality over the unrolled count
  expression. The focused Nix
  `CabolBlaster.Spec,CabolBlaster.Obligations` CTF-08 gate typechecks
  cleanly with this shape. The full `CabolBlaster.Theorems` target and
  the diagnostic `CabolBlaster.Optimize` target still time out after
  300 seconds, so the then-current CTF-08 blocker was Blaster
  proof-search/proof-preparation scale for the aligned serialized
  premise shape, not a missing source lowering or Lean type error.
  Follow-up 2026-06-19 after the per-machine Lake cache and
  Nix-built dependency closure landed on `master`: focused experiments
  should not re-open the typed-vs-serialized predicate question without
  new evidence. A temporary typed-bounded predicate variant using
  `cabolInputsAtScriptHashCountBounded`,
  `cabolOutputsAtScriptHashCountBounded`, and
  `cabolOutputsAtAddressLovelaceAtLeastCountBounded` still built
  `CabolBlaster.Spec` and `CabolBlaster.Obligations`, but
  `CabolBlaster.Theorems` and `CabolBlaster.Optimize` both timed out
  after 120 seconds. Temporary variants that removed
  `ASSUME VALID LEDGER CONTEXT`, and then reduced the theorem to only
  the three runtime-checked source predicates, also built
  `Spec`/`Obligations` and still timed out in `Theorems` after 120
  seconds. Treat the next CTF-08 step as reducing the prepared
  validator/count-helper proof obligation or improving Blaster's
  optimization of that obligation, not as another source-predicate
  syntax or validity-bundle adjustment.
  Follow-up 2026-06-19: theorem count predicates now support the
  settled lower-bound spelling `COUNT AT LEAST ...` alongside exact
  `COUNT ...`. Exact `COUNT ...` remains the cardinality assertion and
  still lowers bounded literal counts to exact boolean propositions;
  lower-bound counts lower to `cabolIntegerAtLeast` over the generated
  count expression. CTF-08 now uses `COUNT AT LEAST 1` for the first
  borrower payment assumption, matching the validator's
  `WS-FIRST-PAYMENTS < 1` guard and avoiding an exact-cardinality source
  premise for that payment. The focused
  `CabolBlaster.Spec,CabolBlaster.Obligations` gate typechecks with the
  new premise shape, and the strict smoke suite now includes a focused
  output-address `COUNT AT LEAST` predicate theorem that proves through
  `CabolBlaster.Theorems`; a later follow-up added the same lower-bound
  support and strict proof coverage for current-policy mint
  `ASSET-COUNT AT LEAST ...`; the full CTF-08 `CabolBlaster.Theorems`
  target still timed out after 180 seconds, so this narrows the source
  premise but does not close the remaining CTF-08 proof-search blocker.
  Follow-up 2026-06-19 after master landed theorem grouping and the
  warm Lake/Nix dependency caches: the runtime lowering now recognizes
  bounded `CALL count... RETURNING n` followed immediately by a
  rejecting `IF n ...` guard and emits boolean bounded scans instead of
  materializing integer counts when the count result is not reused.
  CTF-08's O3 UPLC profile dropped from 33,042 bytes / 422 lines /
  70 builtins to 30,424 bytes / 395 lines / 64 builtins. Focused Nix
  gates now build `CabolBlaster.Spec,CabolBlaster.Obligations`, and
  `CabolBlaster.Prepared` completes in 145 seconds with the same cached
  dependency closure. The remaining focused
  `CabolBlaster.Theorems` target no longer times out; it fails quickly
  at the generated final `blaster (timeout: 3)` line with
  `normMVar: assignment expected for meta variable ?m.524`. Treat the
  next CTF-08 step as a concrete generated-theorem/proof-tactic issue,
  not as a prepared-validator scale issue.
  Follow-up 2026-06-19: bounded Data-list theorem predicates with a
  literal lower bound now lower `COUNT AT LEAST n` to a finite boolean
  proposition instead of an integer count plus `cabolIntegerAtLeast`.
  Dynamic lower bounds still keep the integer count expression. This
  aligns CTF-08's first-borrower payment premise with the validator's
  bounded boolean payment guard, and the focused Nix-backed strict
  CTF-08 gate now builds `CabolBlaster.Prepared`,
  `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
  `CabolBlaster.Diagnostics`; the theorem build reports `Valid`.
  Follow-up 2026-06-20: rerunning the same focused CTF-08 strict Nix
  gate with the current typed TxInfo script-count predicates and solver
  timeout 10 also builds all four default targets and reports `Valid`.
  Treat the previous `blaster (timeout: 3)` failure as an insufficient
  solver budget for this theorem, not evidence to reopen the
  typed-versus-serialized predicate decision.
  A 2026-06-20 CTF-09 multisig-treasury-v3 pass added bounded mint
  `Value` map support. Runtime `CALL "value-of-mint-asset"` and
  `FUNCTION VALUE-OF-MINT-ASSET(...)` now use declared
  `MINT-VALUE-POLICIES` / `MINT-VALUE-TOKENS` bounds when present,
  with `MINT-ASSET-*` and `MINTED-*` aliases accepted by the same
  suffix matcher; missing bounds retain the recursive value-map lookup.
  Blaster theorem predicates for `MINT CONTAINING ASSET
  CURRENT-POLICY-ID ... TOTAL-QUANTITY ...` and explicit-policy
  `MINT CONTAINING ASSET ... ... TOTAL-QUANTITY ...` use the same
  finite mint-map scan when those bounds are declared. The CTF-09
  fixture now declares two outputs, one mint policy/token slot, and one
  output policy/token slot. A 2026-06-25 follow-up decodes cached
  bounded `txInfo.outputs` once in the V3 preamble for the script-output
  and attacker-output checks. Another 2026-06-25 follow-up compares
  bounded output script-hash credentials directly against constructed
  `ScriptCredential` data instead of destructuring each credential.
  Another 2026-06-25 follow-up fuses the runtime
  `count-tx-outputs-at-script == 1` guard with the following bounded
  `sum-output-value-at-script == expected` guard when both use the same
  script hash and the output `Value` map bounds are declared; the fused
  helper returns a small status code so the generated UPLC still selects
  the original count or value reject reason. A later 2026-06-25
  source-fidelity follow-up removed the redeemer-supplied
  `VALIDATION-POLICY-ID` field/premise from the CABOL transcription and
  uses `CURRENT-POLICY-ID` for the runtime output asset scans and
  theorem output asset predicates, matching the policy's
  `ownCurrencySymbol` source. The Blaster theorem generator now lowers
  `CURRENT-POLICY-ID` as a minting-only bytes operand in generic
  asset-policy positions and rejects that operand for non-minting
  theorem purposes. A later 2026-06-25 follow-up specializes the fused
  output count+value helper into unseen/seen scan states so literal
  state branches are not emitted.
  Regenerating `ctf-09-multisig-treasury-v3`
  at `-O 3` records `proofPreparation: phase=nonrecursive,
  recursiveUplc=False, recursiveListWalker=False` with 38,501 UPLC text
  bytes, 482 manifest lines, and 61 manifest-counted builtins after the
  exact-one two-output script-count guard path, immediate bounded
  minted-token / output asset-sum reject guard paths, fused-guard
  linkage cache reuse, and after the UPLC optimizer stopped duplicating
  multi-use partial decoder bindings. A 2026-06-25 experiment tried to
  fuse the adjacent CTF-09 output script-count/script-value guard and
  attacker-address value guard into one bounded output scan. The first
  single-pass status helper inflated the profile to 77,175 bytes / 954
  manifest lines / 99 builtins; a continuation-shared rewrite still
  emitted 77,177 bytes / 954 manifest lines / 99 builtins. Do not
  re-open that fused output-scan shape without a materially different
  lowering strategy that preserves source reject ordering without
  duplicating scan states. The
  focused Nix-backed
  `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations`
  gate builds both targets for the current CTF-09 profile. Earlier
  2026-06-25 prepared-only runs against larger profiles timed out under
  300-second caps. Current preserved evidence uses
  `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`,
  `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1`, and
  `BLASTER_LAKE_TIMEOUT_SECONDS=1200`; it builds
  `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`, and the
  theorem build reports `Valid` in `/tmp/cabol-ctf09-prep-cek`
  (`Theorems` 6.4s on 2026-07-19; superseding the older
  `/tmp/cabol-ctf09-legacy-list` evidence). The
  generator clears non-spending
  `cabolCurrentRedeemerPresent` facts, splits minting `ScriptInfo`, and
  destructures bounded `txInfo.outputs` evidence before the final tactic,
  closing both the previous unsupported SMT `Voter.CommitteeVoter`
  translation and the later unsolved `MintingScript` proof goal.
  `make test-blaster-ctf-09-nix` wraps the successful legacy list-case
  prep profile.
  A 2026-06-20 CTF-10 king-of-cardano pass closed the
  extra-continuation proof path by declaring the bounded witness shape
  directly in the context: two outputs plus one output native-asset
  policy/token slot. Runtime `count-tx-outputs-at-script`,
  `sum-output-value-at-script`, and
  `count-tx-outputs-at-address-with-lovelace-at-least` now lower
  without the recursive output walker for this fixture, and generated
  theorem predicates use finite two-output propositions for script
  count, datum-field count, script-held asset total, and the previous
  king refund count. Regenerating `ctf-10-king-of-cardano` at `-O 3`
  records `proofPreparation: phase=nonrecursive, recursiveUplc=False,
  recursiveListWalker=False` with 44,185 UPLC text bytes, 553 manifest
  lines, and 85 manifest-counted builtins. Verified with
  `BLASTER_CTF_CASES=ctf-10-king-of-cardano
  BLASTER_LAKE_TIMEOUT_SECONDS=300 make test-blaster-ctf-nix`, which
  built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
  `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
  build reported `✅ Valid`.
  A later 2026-06-19 compiler pass made
  `CALL "read-reference-input-datum-field-int"` and
  `CALL "read-reference-input-datum-field-bytes"` respect bounded
  `FIELD-INDEX REFERENCE-INPUTS OCCURS n TIMES` linkage metadata,
  matching the existing bounded input/output datum readers. A
  follow-up added the raw
  `CALL "read-reference-input-datum-field-data"` variant, which
  returns the matched inline datum field as `Data` for downstream
  `data-*` calls. Bounded reference-input oracle reads now lower
  through a finite
  `PNullList` / `PHeadList` / `PEqualsData` / `PTailList` scan, while
  unbounded contexts keep the original recursive walker.
  With `CARDANO_CTF_DIR=/path/to/cardano-ctf`, it also compares local
  mappings against an upstream checkout. `make audit-cardano-ctf-upstream`
  clones the public upstream repository into a temporary directory and
  runs that same comparison without requiring a preexisting checkout.
  A 2026-06-15 `make audit-cardano-ctf-upstream` run checked `main`
  at `43de1e4186674f10563f30b29cc2bc1f743cf30d`, skipped
  `00_hello_world` as the intentional non-defect warmup, and audited
  all 24 mapped local CTF/bank CABOL transcriptions and generated
  Blaster manifests against the upstream folder list.
  A web check on 2026-06-14 confirmed the upstream root still lists the
  original challenge series through `10_king_of_cardano` and the bank
  series through `bank_13_almost_there`.
  Done status: all mapped local CTF/bank CABOL transcriptions carry
  in-file Blaster defect theorems. The upstream corpus remains the
  authoritative checklist for regressions and future additions. Local
  surrogate examples are not enough unless they are explicitly mapped
  back to the matching upstream vulnerable validator and defect. Keep
  positive/negative/regression coverage for any syntax or helper support
  added for this corpus.
- **Blaster / Cardano High Assurance proof lowering.** In-contract
  theorem annotations and `--blaster` Lake project generation exist,
  including V3 `ScriptContext` theorem declarations and concrete
  helper predicates for selected UTxO and current-policy mint
  assertions. `INPUTS CONTAIN ... COUNT ...` can now target selected
  UTxO constants or decoder-backed datum/redeemer `TxOutRef` groups.
  `REFERENCE-INPUTS CONTAIN ... COUNT ...` supports the same selected
  or decoder-backed `TxOutRef` operand forms.
  Decision recorded 2026-06-19: for theorem count predicates, use
  exact `COUNT ...` when proving exact cardinality and use
  `COUNT AT LEAST ...` when mirroring validator lower-bound checks; do
  not reopen this spelling without new evidence. The same exact versus
  lower-bound distinction now applies to current-policy mint
  `ASSET-COUNT ...` / `ASSET-COUNT AT LEAST ...`.
  Script-hash-shaped
  current-object predicates such as
  `CURRENT-VOTER DREP SCRIPT-HASH IS ...` now use `ScriptHash`
  operands directly, so those facts can use string literals,
  decoder-backed bytes fields, named `SELECT ... ASSIGN TO
  SCRIPT-HASH ...` bindings, or explicit `PARAMETER ... USAGE
  SCRIPT-HASH` theorem parameters; the
  `blaster_stake_credential_external_script_hash_theorem_test`,
  `blaster_voter_committee_external_script_hash_theorem_test`, and
  `blaster_voter_drep_external_script_hash_theorem_test` smoke
  fixtures check the generated Lean opaque, theorem call, manifest
  metadata, and README runbook entry for that path. Selected key-hash
  constants via
  `SELECT ... ASSIGN TO KEY-HASH ...` are valid `PubKeyHash` operands
  for transaction-signature predicates and current-object
  key-hash-shaped predicates such as
  `CURRENT-VOTER DREP KEY-HASH IS ...`, alongside explicit
  `PARAMETER ... USAGE PUBKEY-HASH` theorem parameters. Selected
  key-hash helpers consistently lower to the emitted
  `cabolPubKeyHash_*` Lean namespace, not a stale key-hash-only helper
  name; the
  `blaster_stake_credential_external_key_hash_theorem_test`,
  `blaster_voter_committee_external_key_hash_theorem_test`,
  `blaster_voter_drep_external_key_hash_theorem_test`, and
  `blaster_voter_stake_pool_external_key_hash_theorem_test` smoke
  fixtures check the generated Lean opaque, theorem call, manifest metadata,
  and README runbook entry for that path. Selected
  `POLICY-ID` constants
  are valid bytes operands for Blaster theorem predicates, and selected
  `ASSET-NAME` constants are valid bytes operands and valid
  `TokenName` operands for asset predicates such as
  `MINT CONTAINING ASSET ...`. Selected `DATUM-HASH` constants lower as
  first-class `DatumHash` operands for `WITH DATUM-HASH ...` predicates.
  Selected `DATUM` constants lower as `Data.B` operands for raw `Data`
  theorem predicates such as
  `CURRENT-REDEEMER DATA-FIELD N EQUAL TO ...`. Data boolean theorem
  predicates now support `FUNCTION EQ-DATA`, `FUNCTION EQUALS-DATA`,
  and `FUNCTION DATA-EQUALS` over raw `Data` operands, including nested
  `FUNCTION DATA-CONSTR-FIELD-DATA(...)`, through the explicit
  `IS TRUE` / `IS FALSE` theorem shape. Procedure-side `FUNCTION
  EQ-DATA(...)`, `FUNCTION EQUALS-DATA(...)`, and `FUNCTION
  DATA-EQUALS(...)` now lower to the same UPLC `equalsData` builtin, so
  executable CABOL and Blaster theorem predicates share the Data
  equality surface. Those raw `Data` operands also accept
  byte-producing functions such as `FUNCTION SHA-256(...)` as `Data.B (...)`
  and integer-producing functions such as `FUNCTION DATA-CONSTR-TAG(...)`
  as `Data.I (...)`; the
  `blaster_data_bool_function_predicate_theorem_test` fixture is in
  strict smoke coverage and reaches Blaster `Valid`. Whole
  current-redeemer predicates such as `CURRENT-REDEEMER IS ...` now carry
  regression coverage for the same byte- and integer-function raw
  `Data` operands and unsupported-function diagnostics. Selected
  reference-input datum-field equality filters also carry byte-function
  raw `Data` regression coverage, so selector filters can use
  `WITH DATUM-FIELD N EQUAL TO FUNCTION SHA-256(...)` without falling
  back to opaque Lean placeholders. Selected reference-input
  datum-field comparison filters also carry integer-function
  regression coverage via
  `WITH DATUM-FIELD N IS NOT LESS THAN FUNCTION LENGTH-BYTESTRING(...)`,
  including helper dependency ordering and malformed integer-function
  diagnostics.
  Selected address constants via
  `SELECT ... ASSIGN TO ADDRESS AT SCRIPT-HASH ...` and
  `SELECT ... ASSIGN TO ADDRESS AT KEY-HASH ...` lower as full Plutus
  `Address` Data with a no-staking credential and are valid raw `Data`
  operands for `... AT ADDRESS ...` predicates.
  Reference-input script-hash theorems can assert
  `REFERENCE-INPUTS AT SCRIPT-HASH ... COUNT ...`,
  `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ...
  COUNT ...`, `REFERENCE-INPUTS AT SCRIPT-HASH ...
  WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`,
  `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ...
  BY ... COUNT ...`, and
  `REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
  TOTAL-QUANTITY ...` over resolved reference inputs, reusing selected
  script-hash constants and decoder-backed datum/redeemer operands.
  Spending theorems can assert `CURRENT-SPENDING-UTXO IS ...` against
  the same `TxOutRef` operand forms, including Data-producing
  theorem `FUNCTION` operands decoded with `cabolTxOutRefFromData`, and
  can assert `CURRENT-SPENDING-UTXO IS INPUT n` to connect the current
  spending `ownTxOutRef` to an indexed input.
  Output-count theorems can assert
  `OUTPUTS AT SCRIPT-HASH ... COUNT ...` with selected script-hash
  constants or decoder-backed
  datum/redeemer bytes fields.
  Output asset-total theorems can assert
  `OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... TOTAL-QUANTITY ...`
  with selected script-hash constants and decoder-backed policy-id,
  asset-name, and integer quantity fields.
  Input asset-total theorems can assert the matching
  `INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... TOTAL-QUANTITY ...`
  form over resolved spending inputs.
  Input, reference-input, and output asset-count theorems can assert
  `INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... COUNT ...`,
  `REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
  COUNT ...`, and `OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ...
  ... COUNT ...`, counting matching resolved UTxOs whose value
  contains a non-zero quantity of the named asset.
  Input, reference-input, and output datum-field comparison theorems
  can assert `... WITH DATUM-FIELD N IS LESS THAN ... COUNT ...`,
  `IS GREATER THAN`, `IS NOT LESS THAN`, and `IS NOT GREATER THAN`
  over script-hash-filtered or address-filtered resolved UTxOs,
  comparing inline `Data.I` fields to literal or decoder-backed
  integer operands.
  Current raw-`Data` field comparison theorems can assert the same
  comparison words over `CURRENT-REDEEMER DATA-FIELD N`,
  `CURRENT-CERTIFICATE DATA-FIELD N`,
  `CURRENT-PROPOSAL ACTION DATA-FIELD N`,
  `CURRENT-PROPOSAL DATA-FIELD N`,
  `CURRENT-STAKE-CRED DATA-FIELD N`, and
  `CURRENT-VOTER DATA-FIELD N`, comparing `Data.I` fields to literal
  or decoder-backed integer operands.
  Current cert/proposal index comparison theorems can assert the same
  comparison words over `CURRENT-CERT-INDEX` and
  `CURRENT-PROPOSAL-INDEX`.
  Input, reference-input, and output script-hash lovelace threshold
  and total theorems can assert
  `INPUTS AT SCRIPT-HASH ... WITH LOVELACE
  AT LEAST ... COUNT ...` / `INPUTS AT SCRIPT-HASH ... WITH LOVELACE
  TOTAL-QUANTITY ...`, `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH
  LOVELACE AT LEAST ... COUNT ...` / `REFERENCE-INPUTS AT SCRIPT-HASH
  ... WITH LOVELACE TOTAL-QUANTITY ...`, and
  `OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE AT LEAST ... COUNT ...` /
  `OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE TOTAL-QUANTITY ...` over
  resolved inputs, reference inputs, and outputs.
  Input, reference-input, and output address theorems can assert
  `INPUTS AT ADDRESS ... COUNT ...`,
  `REFERENCE-INPUTS AT ADDRESS ... COUNT ...`, and
  `OUTPUTS AT ADDRESS ... COUNT ...` against resolved inputs,
  reference inputs, and outputs.
  Input and reference-input address theorems can assert
  `INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...` /
  `REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ...
  COUNT ...`, `INPUTS AT ADDRESS ... WITH LOVELACE
  TOTAL-QUANTITY ...` / `REFERENCE-INPUTS AT ADDRESS ... WITH
  LOVELACE TOTAL-QUANTITY ...`, `INPUTS AT ADDRESS ... CONTAINING
  ASSET ... COUNT ...` / `REFERENCE-INPUTS AT ADDRESS ... CONTAINING
  ASSET ... COUNT ...`, and `INPUTS AT ADDRESS ...
  CONTAINING ASSET ... TOTAL-QUANTITY ...` /
  `REFERENCE-INPUTS AT ADDRESS ... CONTAINING ASSET ...
  TOTAL-QUANTITY ...` over resolved spending and reference inputs.
  Output address theorems support the matching
  `OUTPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` asset-count
  form over `txInfoOutputs`.
  Input, reference-input, and output address theorems can assert
  `INPUTS AT ADDRESS ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...`,
  `REFERENCE-INPUTS AT ADDRESS ... WITH DATUM-FIELD N EQUAL TO ...
  COUNT ...`, `OUTPUTS AT ADDRESS ... WITH DATUM-FIELD N EQUAL TO ...
  COUNT ...`, and the matching `CONSTR-TAG IS ...` forms against
  inline datums on address-filtered resolved inputs/reference inputs
  and outputs, with decoder-backed raw `Data` addresses and literal or
  decoder-backed expected datum/tag/count operands.
  Input, reference-input, and output address theorems can also assert
  `INPUTS AT ADDRESS ... WITH DATUM FROM ... REPLACING ... BY ...
  COUNT ...`, `REFERENCE-INPUTS AT ADDRESS ... WITH DATUM FROM ...
  REPLACING ... BY ... COUNT ...`, and `OUTPUTS AT ADDRESS ...
  WITH DATUM FROM ... REPLACING ... BY ... COUNT ...`, synthesizing
  the expected inline datum from decoder-backed record leaves plus
  replacement operands.
  Input, reference-input, and output address theorems can also assert
  `INPUTS AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`,
  `REFERENCE-INPUTS AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`,
  and `OUTPUTS AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`, with
  decoder-backed raw `Data` addresses and literal or decoder-backed
  datum-hash bytes/count operands.
  Input datum-from theorems can assert
  `INPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
  COUNT ...`, mirroring the output whole-datum form over resolved
  spending inputs.
  Output datum-field theorems can assert
  `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...`
  against inline output datums, with selected script-hash constants
  and literal or decoder-backed raw `Data` expected values.
  Output datum-field-tag theorems can assert
  `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N CONSTR-TAG IS ...
  COUNT ...` against inline output datums, with selected script-hash
  constants and literal or decoder-backed integer tag/count operands.
  Output datum-from theorems can assert
  `OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
  COUNT ...`, mirroring runtime `HAS-DATUM FROM` record expansion while
  checking a single output's whole inline datum rather than independent
  field counts.
  Input, reference-input, and output datum-hash theorems can assert
  `INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
  `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
  and `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
  with selected script-hash constants and literal, decoder-backed, or
  explicit `PARAMETER ... USAGE DATUM-HASH` datum-hash operands.
  Certifying theorems can assert
  `CURRENT-CERTIFICATE IS ...`,
  `CURRENT-CERTIFICATE DATA-FIELD N EQUAL TO ...` and
  `CURRENT-CERTIFICATE DATA-FIELD N CONSTR-TAG IS ...`, using the
  current certificate from `ScriptInfo` rather than an opaque theorem input.
  Certifying theorem operands declared in `CERTIFICATE` /
  `*-CERTIFICATE` linkage records are decoder-backed from that same
  current certificate, so expected current-certificate `Data` and
  integer fields no longer become opaque theorem placeholders.
  Proposing theorems can assert
  `CURRENT-PROPOSAL IS ...`,
  `CURRENT-PROPOSAL DATA-FIELD N EQUAL TO ...` and
  `CURRENT-PROPOSAL DATA-FIELD N CONSTR-TAG IS ...`, using the current
  proposal procedure from `ScriptInfo` rather than an opaque theorem input.
  They can assert `CURRENT-PROPOSAL-ACTION IS ...` against the whole
  governance action raw `Data` using the single-token spelling chosen
  for whole action equality.
  They can also assert
  `CURRENT-PROPOSAL ACTION DATA-FIELD N EQUAL TO ...` and
  `CURRENT-PROPOSAL ACTION DATA-FIELD N CONSTR-TAG IS ...`, using the
  current proposal procedure's governance action from `ScriptInfo`.
  Proposing theorem operands declared in `PROPOSAL-ACTION` /
  `*-PROPOSAL-ACTION` and `PROPOSAL` / `*-PROPOSAL` linkage records are
  decoder-backed from those same current values.
  Rewarding theorems can assert
  `CURRENT-STAKE-CRED IS ...`,
  `CURRENT-STAKE-CRED DATA-FIELD N EQUAL TO ...` and
  `CURRENT-STAKE-CRED DATA-FIELD N CONSTR-TAG IS ...`, using the current
  stake credential from `ScriptInfo` rather than an opaque theorem input.
  Rewarding theorem operands declared in `STAKE-CRED` /
  `*-STAKE-CRED` linkage records are decoder-backed from that current
  credential.
  Voting theorems can assert
  `CURRENT-VOTER IS ...`,
  `CURRENT-VOTER DATA-FIELD N EQUAL TO ...` and
  `CURRENT-VOTER DATA-FIELD N CONSTR-TAG IS ...`, using the current voter
  from `ScriptInfo` rather than an opaque theorem input.
  Voting theorem operands declared in `VOTER` / `*-VOTER` linkage records
  are decoder-backed from that current voter.
  Mint asset-total theorems can assert
  `MINT CONTAINING ASSET ... ... TOTAL-QUANTITY ...` with
  decoder-backed policy-id, asset-name, and integer quantity fields;
  the `CURRENT-POLICY-ID` policy operand remains supported. Mint
  asset-count theorems can assert
  `MINT CONTAINS <policy> ASSET-COUNT ...` for explicit policy
  operands, reserving `MINT CONTAINING ASSET ...` for asset-specific
  quantity checks.
  Transaction signature theorems can assert
  `TRANSACTION SIGNED BY signer-0, signer-1, ... AT LEAST n`,
  lowering signer operands through the same decoder-backed
  `PubKeyHash` path as single-signer predicates and lowering the
  threshold through integer theorem operands.
  Transaction-fee theorems can assert `TRANSACTION FEE IS ...` in both
  assertion and predicate-implies-accepts forms; the accepts fixture
  validates the fee from the context with `FIELD-INDEX FEE` before
  accepting. The comparison accepts fixture covers
  `TRANSACTION FEE IS NOT LESS THAN ... THEN SCRIPT ACCEPTS`, and the
  upper-bound fixture covers
  `TRANSACTION FEE IS NOT GREATER THAN ... THEN SCRIPT ACCEPTS`.
  Spending theorems can assert `CURRENT-REDEEMER IS ...` against a
  literal/selected/decoder-backed raw `Data` operand; top-level datum
  and redeemer linkage record names lower as raw `Data` operands.
  Spending datum
  fields and redeemer fields, including nested group fields, are
  decoder-backed, `IF ... THEN SCRIPT ACCEPTS.`
  can express defect/exploit-style acceptance obligations, and a generated
  `IF SCRIPT ACCEPTS THEN TRUE.`
  smoke theorem builds under Lake/Blaster via `make test-blaster`.
  `test/contracts/ctf_01_sell_nft_shared_payment_defect.cabol`,
  `test/contracts/ctf_02_vesting_defect.cabol`,
  `test/contracts/ctf_03_multisig_treasury_forged_multisig_defect.cabol`,
  `test/contracts/ctf_04_tipjar_unbounded_message_defect.cabol`,
  `test/contracts/ctf_05_purchase_offer_shared_sale_defect.cabol`,
  `test/contracts/ctf_06_tipjar_v2_token_bloat_defect.cabol`,
  `test/contracts/ctf_07_multisig_treasury_v2_token_escape_defect.cabol`,
  `test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol`,
  `test/contracts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol`,
  `test/contracts/ctf_10_king_of_cardano_extra_continuation_defect.cabol`,
  `test/contracts/bank_00_core_invariant_overdraw_defect.cabol`,
  `test/contracts/bank_01_deposit_owner_takeover_defect.cabol`,
  `test/contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol`,
  `test/contracts/bank_03_increase_balance_without_deposit_defect.cabol`,
  `test/contracts/bank_04_lifecycle_forged_account_defect.cabol`,
  `test/contracts/bank_05_misconfiguration_fake_config_defect.cabol`,
  `test/contracts/bank_06_free_mint_extra_account_token_defect.cabol`,
  `test/contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol`,
  `test/contracts/bank_08_self_collision_token_escape_defect.cabol`,
  and
  `test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol`,
  and
  `test/contracts/bank_10_transfer_negative_second_output_defect.cabol`,
  and
  `test/contracts/bank_11_cheques_unbound_key_defect.cabol`,
  and
  `test/contracts/bank_12_free_pass_replay_defect.cabol`,
  and
  `test/contracts/bank_13_almost_there_cheque_id_defect.cabol`
  transcribe the original CTF corpus and the complete bank-series
  challenges, and encode their defect theorems inside the `.cabol`
  sources. CTF 03 uses
  `CALL "read-input-datum-field-data"` plus `CALL "data-equals"` to
  compare datum-carried beneficiary and signed-user payloads without
  forcing them through bytes/int unwrapping. CTF 04 exercises the
  unbounded tipjar message/datum DoS shape using continuing-output
  datum replacement plus output datum-field and script-held asset-total
  theorem predicates. CTF 06 extends that to the token-bloat DoS
  shape by proving that attacker-chosen native assets can be carried
  forward in the continuing tipjar UTxO. CTF 07 captures the
  validation-token escape step: the multisig `Use` branch accepts a
  fake-treasury spend that pays the validation token to an
  attacker-controlled address instead of burning it or preserving it
  under a validated multisig continuation. CTF 08 captures the lending
  batch bug: a non-first `Lend` input can continue while the
  transaction pays the first borrower and pays zero outputs meeting
  the skipped borrower's requested loan amount. CTF 09 captures the
  validation-token double-satisfaction bug: the minting policy accepts
  a transaction where the official multisig continuation is satisfied
  by a preserved existing validation token while the newly minted token
  is paid to an attacker-controlled address. CTF 10 captures the king
  extra-continuation bug: `OverthrowKing` checks one found continuing
  output but does not require exactly one king-script output, allowing
  an additional king output with the attacker's datum alongside the
  valid unique-NFT continuation. Bank 00 captures the core withdrawal
  invariant failure: the bank accepts a signed withdrawal whose account
  continuation carries an overdrawn balance because no withdrawal-bound
  or non-negative-balance check is enforced. Bank 01 captures the
  deposit owner-takeover bug: the fixed bank validates the lovelace
  and non-negative-balance transition, but still accepts a deposit that
  changes the account datum owner from the victim to attacker-controlled
  data. Bank 02 captures the mutual-exclusion bug: the account script's
  no-signature `IncreaseBalance` branch can be selected by an
  attacker-chosen redeemer while the bank script interprets the same
  transaction as a withdrawal and pays the attacker. Bank 03 captures
  the artificial balance-increase bug: the `IncreaseBalance` branch
  checks only that the account balance rises and the owner is preserved,
  but not that the bank UTxO is spent or that a matching deposit exists.
  Bank 04 captures the account lifecycle bug: the config reference
  input ties the bank and account validators together, but nothing
  validates first creation of an account UTxO, so a forged account
  datum with arbitrary balance can later be spent through the normal
  bank withdrawal transition. Bank 05 captures the config-authenticity
  bug: the account validity-token check prevents arbitrary account
  births, but the bank trusts an unauthenticated config reference, so a
  forged config can point at an attacker-controlled account credential
  and token policy. Bank 06 captures the free-mint bug: the account
  token policy only checks that some bank input is present, but does
  not limit minting to exactly one account validity token for one
  validated account output. Bank 07 captures the no-mint token-escape
  bug: an existing account update requires the input account token,
  but does not require the continuing account output to preserve it,
  so an attacker can move that token to an attacker-controlled output
  during a valid deposit flow. The bank 07 fixture also records the
  decision that explicit-policy `MINT CONTAINING ASSET ...` theorem
  predicates and explicit-policy
  `MINT CONTAINS <policy> ASSET-COUNT ...` predicates are ledger-level
  transaction facts and may be used in spending theorems; only
  `CURRENT-POLICY-ID` mint predicates remain minting-purpose scoped.
  Bank 08 captures the self-collision /
  double-satisfaction bug: the bank uses one found account input and
  one found account output to satisfy its account transition checks,
  but does not enforce that all account-script inputs and account
  tokens are accounted for by account-script continuations, so a
  transaction can validate one account pair while another account token
  escapes to an attacker-controlled output. Bank 09 captures the
  twin-bank double-satisfaction bug: the account-side cardinality
  checks are fixed, but the protocol still allows two bank UTxOs at
  the same bank script to be spent in one transaction against one bank
  continuation and one account transition. Bank 10 captures the
  transfer refactor bug: after the twin-bank fix, the two-account
  transfer branch applies the non-negative balance check only to the
  first selected account output, so a second account output can carry
  a negative balance while the aggregate balance and token equations
  still pass. Bank 11 captures the cheque authorization bug: the
  account cheque branch verifies the signature against the public key
  carried in the redeemer but does not require that key to match the
  account datum owner, so an attacker-signed cheque can spend a victim
  account. Bank 12 captures the free-pass replay bug: after the owner
  key-binding fix, the cheque payload is still only the signed amount
  and the account datum carries no consumed-cheque id, nonce, account
  reference, or expiry state, so the same amount/key/signature tuple
  remains sufficient for any later account state with enough balance.
  Bank 13 captures the final cheque-id bug: valid cheque IDs are
  consumed from the account datum, but the signed message still omits
  the selected ID, so one amount signature can be paired with a
  different still-valid cheque ID. Bank 11, 12, and 13 now compute
  the signed amount payload in source via
  `FUNCTION SERIALISE-DATA(CHEQUE-AMOUNT)`, matching the original
  Aiken `builtin.serialise_data(amount)` shape.
  Deferred follow-up: future theorem-operand support applies to new
  contract shapes beyond the closed CTF source theorem coverage. Keep
  undeclared unresolved theorem operands as actionable generator errors.
- **Cardano CTF defect corpus via Blaster.** Status: CTF-01 through
  CTF-10 and bank-00 through bank-13 are represented as CABOL contracts
  with in-source Blaster defect theorems. CTF-01 through CTF-10 have
  strict focused/Nix `Valid` proof evidence. Bank-00 through bank-13 are
  fully in-source Blasterized and nonrecursive at manifest level;
  bank-00, bank-02, bank-03, bank-06, bank-11, bank-12, and bank-13 are
  strict `Valid`; bank-01, bank-04, bank-05, and bank-07 through bank-10
  remain open for optimizer/proof-shape/theorem scale. The earlier
  Bank-00 strict SMT `Falsified` counterexample is superseded by the
  2026-07-22 theorem/source predicate refinement and proof closure. The
  2026-07-06 Bank-07 fully indexed plus output-count theorem timeout and
  later count-projection/accessor-rewrite scratch timeouts are strict
  proof-search, not missing Blasterization. Fresh 2026-07-15
  current-stack Bank-08 and Bank-09 strict replays both rebuild prep-CEK
  `Prepared` and `Obligations` on nonrecursive profiles, then time out
  only in `CabolBlaster.Theorems` after the 300s cap with no
  `Theorems.olean`; keep both classified as prepared-CEK/value-tail
  proof-bridge work rather than missing source Blasterization. A later
  2026-07-16 Bank-08 residual-normalization replay builds
  `CabolBlaster.Optimize`, but warmed `CabolBlaster.Theorems` still exits
  124 after 1200s with no `Theorems.olean`; keep Bank-08 strict-open as
  final theorem/proof-search work, not shallow mapper/residual
  normalization. A fresh
  2026-07-15 Bank-01 replay with the productized guarded CEK `runSteps`
  one-step reducer built patched `OptimizeApp` / `Basic`, `Spec`,
  prep-CEK `Prepared`, `Obligations`, and `CabolBlaster.Optimize` in
  173s under the 300s cap; keep Bank-01 strict proof-open until
  `CabolBlaster.Theorems` closes, but no longer classify it as missing
  source Blasterization or a generated `Optimize` blocker under that
  runner profile. A fresh 2026-07-16 Bank-10 current-stack replay builds
  `CabolBlaster.Optimize` with `Optimize.olean` present and then times
  out only in `CabolBlaster.Theorems` after the full 1200s cap, so
  Bank-10 is likewise final theorem/proof-search work under the latest
  runner rather than generated-optimizer or source Blasterization work.
  A later TxInfo residual-normalization pass confirms Bank-09
  `CabolBlaster.Optimize` builds with `Optimize.olean`, while Bank-10
  still times out only in `CabolBlaster.Theorems` after 1200s under the
  same helper. Do not treat shallow TxInfo residual normalization as the
  remaining Bank-09/10 bridge. A follow-up runner patch productizes the
  guarded partial-list builtin option reducer for known
  `BuiltinFunctions.List.headList` / `tailList` / `nullList` wrappers, and
  a fresh focused CTF-01 Nix replay built `CabolBlaster.Theorems`
  (`Valid`) with the patched generated optimizer stack. The reducer
  constructs `Option CekValue` head/tail/nullness results. A fresh
  Bank-10 current-stack replay builds
  `CabolBlaster.Optimize`, but warmed `CabolBlaster.Theorems` still times
  out after 1200s with no theorem artifact. Bank-10 remains final
  theorem/proof-search work until a branch-local CEK/value-map scanner
  moves past the `EqualsData` / `dbi_8` continuation.
  Keep the
  corpus organized so each
  translated challenge can be
  regenerated and checked independently. `make audit-cardano-ctf` is the
  local guard for the current corpus, and
  `CARDANO_CTF_DIR=/path/to/cardano-ctf make audit-cardano-ctf`
  additionally checks an upstream checkout for new challenge folders.
  `make test-blaster-ctf-strict` remains the full proof gate; use
  `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations` only
  as a focused triage mode when `CabolBlaster.Prepared`,
  `CabolBlaster.Optimize`, or `CabolBlaster.Theorems` is the bottleneck.
  Relevant public references:
  https://cardano.org/news/2026-05-15-cardano-high-assurance/ and
  https://www.iog.io/news/automated-formal-verification-for-cardano-smart-contracts .

#### Blaster spike findings (2026-06-05)

Decision: keep the Blaster path open and treat it as a verification
backend for selected CABOL-generated UPLC, not as a replacement for
the current pluc and CABOL-vs-Aiken test layers.

What the public material establishes:

- IO's Cardano High Assurance pipeline is explicitly language
  independent at the UPLC boundary: compile from Plinth, Aiken,
  Plutarch, or another language, import the resulting UPLC into Lean
  4, state the property, and run Blaster.
- `PlutusCoreBlaster` is the Lean 4 UPLC / CEK formalization. It
  includes UPLC terms, builtins, constr/case, CEK execution, cost
  modeling, and import support for textual UPLC / CBOR / double-CBOR
  style formats.
- `CardanoLedgerApiBlaster` provides V1/V2/V3 ledger API models and
  validity predicates. Its README shows the intended workflow:
  `#import_uplc`, then `#prep_uplc applied validator
  spendingInputs|mintingInputs fuel`, then Lean theorems using
  `validSpendingContext` / `validMintingContext` and `by blaster`.
- V3 support includes all six script purposes, matching CABOL's
  current purpose surface.

CABOL fit:

- CABOL already has the artifact path Blaster needs. The compiler
  emits textual UPLC; `pluc --echo --output-format flat` produces
  flat bytes; `src/common/cip57.ml` and `scripts/make_envelope.sh`
  already double-CBOR-wrap flat bytes for blueprint / cardano-cli
  use.
- The first useful proof targets should be small and ledger-aware:
  `vesting` or `aiken_multisig` for `spendingInputs`, and
  `examples/aiken/nft_minting.cabol` for `mintingInputs`.
- The Lean property layer should mirror the existing pluc fixtures:
  prove successful execution implies the intended predicate over the
  typed `ScriptContext`, and use counterexample mode to search for
  missing guards. Counterexamples should be converted back into CABOL
  pluc regression fixtures when practical.

Open implementation questions before wiring CI:

- Confirm the exact `#import_uplc` format tag CABOL should feed
  against the current `PlutusCoreBlaster` command implementation.
  The initial `--blaster` scaffold emits a single-CBOR hex artifact
  and uses `single_cbor_hex`.
- Lean/Lake environment status: generated proof projects pin
  `leanprover/lean4:v4.24.0` and exact known-good revisions for
  `PlutusCoreBlaster`, `CardanoLedgerApiBlaster`, and
  `Lean-blaster`. The Nix dev shell carries `elan`, `lake`, `cvc5`,
  and `z3`; generated project manifests now record those proof-build
  requirements plus the Nix fallback, and `make test-blaster-strict`
  will enter that flake dev shell automatically when ambient `lake` is
  absent and `nix` is available.
  The remaining CI work is to run that target in a job allowed to
  fetch the pinned Lake dependencies.
- Decide whether committed proof fixtures live under
  `comparison/blaster/` or a new `test/blaster/` tree. Prefer a
  focused spike first: one CABOL `.uplc` artifact, one Lean file, one
  `lake build`/`lake exe` command, no corpus-wide runner yet.

### Hydra fleshout

The current `hydra_channel` contract covers the on-chain endgame
(CLOSE / CONTEST / FANOUT) with 3-of-3 unanimous signatures.
Multi-session work to bring it closer to the real protocol:

- **INIT phase script** — handle initial participant commits.
- **COMMIT phase script** — lock each participant's UTxOs.
- **Threshold-of-N signing** instead of strictly N-of-N.
- **FANOUT enforcing per-participant outputs** so the validator
  ratifies the distribution rather than trusting the tx builder.

## Future contract categories (not yet shipped)

The corpus already covers AMM, stablecoin, auctions, marketplaces,
lending, prediction markets, options, perps, RWA tranches,
compliance registries, oracles (BLS aggregate + ed25519
threshold), LST, HTLC, CIP-68 NFT, bonding curve, Hydra channel
on-chain endgame, Conway voting + proposing, flash loan,
subscription, crowdsale, multi-sig with rotation, joint-custody
escrow, and a few more. What's left as meaningful new
categories:

- **Cross-script flash swap** — atomic two-AMM arbitrage in one
  tx (we have `flash_loan_pool` but only single-pool).
- **NFT-collateralized lending** — borrow against a CIP-68 NFT
  as collateral.
- **TWAP oracle** — time-weighted average price oracle.
  Genuinely awkward on UTxO without accumulator state; skipped
  earlier as low-value.
- **CIP-27 royalty marketplace** — royalty enforcement on top of
  the existing `nft_marketplace`. Skipped earlier as low
  real-world adoption.
- **Subscription with usage tiers** — extend the current
  `subscription` contract with per-period gating against a
  usage counter.
- **Plutonomy / DAO treasury walkthrough driver** — the first
  contract slice exists; what remains is an executable multi-tx
  fixture/walkthrough that runs proposal creation, voting, and
  treasury execution as one story.
- **Decentralised orderbook / per-UTxO limit orders** —
  considered earlier and skipped as not novel beyond what the
  AMM and bonding curve already show.

## Open compiler-quirk audit items

- **Parser conflicts:** current state is audited: 3 shift/reduce
  states, 6 reduce/reduce states, 162 reduce/reduce conflicts
  total. Re-audit when new grammar surface touches conditions,
  boolean `SET`, or arithmetic `ON SIZE ERROR`.
- **Recently shipped UX design items:** named output datum
  construction now uses the COBOL-style
  `ASSERT OUTPUT ... HAS-DATUM FROM record REPLACING field BY value`
  form, with unchanged fields omitted by default. Filtered
  reference-input selectors avoid SQL-flavored `HAVING` / `WHERE`
  and use `CONTAINING ASSET ...` plus
  `WITH DATUM-FIELD ... EQUAL TO ...`.
- **Performance coverage:** full integration benchmarking and the
  representative O0/O1/O3 table exist. The next improvement would
  be expanding the representative set, not creating the mechanism.
- **Equivalence testing** (Aiken / Plutarch comparison) — still
  a small Aiken-backed suite today. It now has targeted vesting,
  multisig, and NFT minting accept/reject regimes. The next
  expansion should be either a Plutarch-backed comparison or a
  richer state-machine validator rather than another trivial
  spending-only reference.

## Completed Work

All Priority 1 (Correctness), Priority 2 (Debt Cleanup), and Priority 3 (Stub Implementations) items from the original roadmap are now resolved. The Production Readiness plan (Phases 1-5) is complete. Key milestones:

- **Boolean encoding** — Native UPLC Bool constants
- **Comparison operators** — PGt/PGte/PNeq removed from primop type, desugared in CPS
- **Hardcoded field indices** — Removed, compilation error if field analysis fails
- **VALIDATE SIGNATURE** — NullList-based iteration over V3 txInfo signatories
- **Plutus V3** — Single-param validators with purpose-specific ScriptContext destructuring
- **Dead code cleanup** — Removed ~3,200 lines of dead code
- **Validation pipeline** — Integrated after parsing, before CPS transform
- **OCaml warnings** — Re-enabled and all fixed
- **UNSTRING** — Byte-level delimiter splitting via SliceByteString
- **SEARCH ALL** — Iterative list scan via fix combinator
- **INSPECT ALL/ANY ASSET** — Recursive counting and txInfo.mint inspection
- **PERFORM UNTIL** — Condition-based loops
- **EVALUATE WHEN ranges** — THRU/THROUGH support
- **ON SIZE ERROR** — ADD/SUBTRACT/COMPUTE with END-ADD/END-SUBTRACT/END-COMPUTE
- **pluc integration** — Parse validation and evaluation targets in Makefile

### Production Readiness (Phases 1-5)

- **Phase 1.1: Encoding ambiguity (GAP-H6)** — Type-safe `value_encoding` in CPS context
- **Phase 1.2: Counter determinism** — All 8 global counters reset at pipeline start
- **Phase 1.3: Source map serialization** — Data/List/Pair constants properly serialized
- **Phase 1.4: Stale API** — Fixed test_cps.ml Parse API call
- **Phase 2: pluc integration** — Added to flake.nix, fixed Makefile targets, structural validation always-on
- **Phase 3: Cleanup** — Deleted orphaned files, consolidated location tracking and error reporting
- **Phase 4.1: PERFORM THRU** — Execute range of paragraphs in declaration order
- **Phase 4.2: MOVE CORRESPONDING** — Group-to-group field transfer by matching leaf names
- **Phase 4.3: INSPECT REPLACING** — Byte-level replacement (ALL/FIRST/LEADING modes)
- **Phase 5.1: LSP type safety** — Replaced Obj.magic with DocumentUri.t_of_yojson
- **Phase 5.2: LSP dead code** — Removed unused parse_error_to_diagnostic stub
- **Phase 5.3: LSP warnings** — Re-enabled and fixed all warnings
- **Phase 5.4: Watch mode** — `cabol watch` via find + entr

### Roadmap Completion

- **Type checker (GAP-M1)** — Basic PIC-type classification, symbol table, MOVE/arithmetic type checks as warnings
- **Roundtrip testing (GAP-L2)** — 27 roundtrip tests, ~15 fixes to ast_pp.ml for parseable output
- **Dynamic CALL (GAP-M8)** — Compile-time dispatch via `equalsByteString` comparison chain
- **cabol run** — Compile + evaluate via pluc with temp file and `--` arg forwarding
- **Menhir conflicts** — Current parser conflict state is audited
  in `docs/PARSER-CONFLICTS.md`; the old "4 remaining conflicts"
  note is superseded by the 2026-06-04 Menhir warning counts.
- **test_replace_directive.cabol** — Rewritten from V2 to V3 syntax, now compiles correctly

### Correctness Fixes & UPLC Optimization

- **CPS sequence scoping** — Fixed TLetCont mutation scope so ADD TO / SUBTRACT FROM
  bindings are visible to subsequent statements
- **Lambda builtin parameters** — Fixed substitute/subst/free_vars to treat TVar param
  in TApp(VBuiltin "lambda", [TVar param; body]) as a binder, not a reference
- **UPLC codegen sanitization** — Fixed lambda builtin parameter names to be sanitized
  consistently with TVar references (e.g., "I" → "I_v")
- **EVALUATE subject resolution** — Fixed transform_evaluate to use transform_identifier
  for proper LINKAGE field resolution (was using lookup_var, missing TSelect chains)
- **WS subordinate initialization** — build_var_init_list now recurses into subordinates
  so nested fields (level-05, -10, etc.) get TLet bindings
- **Free variable detection** — Added to structural validator (always-on, SevError)
- **UPLC dead binding elimination** — Removes unused Apply(Lambda(x, body), arg) when
  arg contains no Error paths. Runs at O1+. always_accept: 31 lines → 1 line
- **Structural validation ordering** — Moved before UPLC optimization to catch free
  variables before dead binding elimination can mask them

### V3 Preamble, Loop, & Environment Division

- **V3 preamble positional fallback** — LINKAGE parameter role assignment now uses
  suffix-based classification first, then assigns unclaimed roles (LDatum, LRedeemer,
  LContext) to unmatched params in order. Fixes multisig_simple compilation.
- **Loop accumulator threading** — PERFORM VARYING/UNTIL now threads mutated variables
  (ADD TO, SUBTRACT FROM, MOVE, COMPUTE targets) through the fix combinator recursive
  call. Uses `replace_terminal_unit` to place recursion within mutation scope.
- **EVALUATE WHEN range PlutusData unwrapping** — RangeCond comparisons now apply
  `UnIData` to LINKAGE field subjects before integer comparison builtins.
- **Minting CurrencySymbol extraction** — Minting script preamble destructures
  ScriptInfo = `Constr 0 [CurrencySymbol]` and binds CURRENT-POLICY-ID.
- **SELECT UTXO-REFERENCE** — Environment division SELECT statements now processed
  to create TxOutRef Data constants (Constr 0 [B hash, I index]) via builtins.
  Added VByteString and PMkCons/PMkNilData to CPS for Data list construction.
- **Dead parser cleanup** — Removed orphaned parse_enhanced.ml and
  error_report_enhanced.mli (no implementation, not compiled).
- Compilation: 43/43 contracts compile; 27 pluc integration tests pass
  at both O1 and O3; 46 golden files pass pluc parse validation; 64
  dune tests pass.

### 2026-05 Correctness Round

- **GAP-H8 INSPECT TALLYING** — `InspectIdentifier` now compares with
  `PEqualsData` (was `PEq`), projects TxOutRef out of TxInInfo when
  `for_what` is bound by SELECT UTXO-REFERENCE, and resolves
  FIELD-INDEX targets via `with_iter_list`. 3 new pluc reject scenarios.
- **Sequence preservation** — `CpsPatterns.sequence` no longer drops
  nested `TLet` bodies; threads `rest` to the terminal `VUnit` via the
  general `has_terminal_unit` / `replace_terminal_unit` helpers.
- **Loop accumulator threading** — LINKAGE-bound accumulators are now
  read once from the outer context for the initial loop call, then
  shadowed inside the body via `local_overrides` so `ADD I TO TOTAL`
  re-binds the threaded lambda parameter.
- **GAP-M10 SELECT SCRIPT-HASH** — Binds the named identifier to a
  Data ByteString (`B hash_bytes`) via `PBData`.
- **GAP-H9 array assignment (static index)** — `ListUpdate.update_at_index`
  builds the fresh list via `headList` / `tailList` / `mkCons` chains.
  Continuation-style API; all three call sites (MOVE / ADD / SUBTRACT)
  updated.
- **Bytestring hex rendering** — `uplc_pp.ml` and `uplc_pp_compact.ml`
  use raw hex (was decimal `\NNN` escapes; pluc-incompatible).
- **GAP-L8 LSP dead code** — `analysis_engine.ml` deleted; four stale
  test files removed.
- **CI** — `.github/workflows/ci.yml` runs build, dune tests,
  pluc-parse, pluc integration, O3 correctness on every push/PR.

### 2026-05 Correctness Round II

Resolved across the second pass: GAP-N1 Map-field navigation
(nft-mint accepts end-to-end at O1 + O3), GAP-N2 WS-OCCURS
initialisation as Plutus Data list, GAP-N3 COBOL 1-based indexing
aligned across flat-array READ + WRITE, GAP-H9 dynamic-index array
update via fix-combinator (and matching READ — GAP-N6), GAP-L7
parser error accumulation, GAP-N4 PERFORM ... THRU via inline
body splice over `ctx.paragraph_bodies`, GAP-N5 qualified WS field
access via `<record>_q_<field>` bindings emitted alongside bare
names. (Lane 86 r23: non-recursive paragraphs keep the inline
splice; paragraphs in a PERFORM cycle lower through shared
call/return instead.)

### 2026-05 Correctness Round III

- VString → VByteString flip for CABOL alphanumeric literals
  (eliminated a class of "Expected bytestring constant" runtime
  errors in PConcat / sliceByteString / equalsByteString paths).
- Feature coverage: CALL, INSPECT REPLACING, INSPECT ALL (with a
  PIData-wrap fix for integer needles), ASSERT.
- GAP-N7 SEARCH / SEARCH ALL — static unroll over the OCCURS count,
  index variable bound to a literal per position via local_overrides.
- GAP-N8 UNSTRING result terminator — removed a stray k_dp
  continuation that swallowed the ACCEPT tail.

### 2026-05 Correctness Round IV

- GAP-N9 bytestring equality dispatch — operand-type detection in
  `transform_condition`; PIC X identifiers and `OpLiteral` literals
  steer Equal / LessThan / etc. onto `PEqualsByteString` /
  `PLessThanByteString` (and operand-flipped > / >=).
- GAP-N10 INSPECT REPLACING mutation escape — fix-combinator now
  RETURNS the rebuilt bytestring; outer caller binds it into
  target_var so the rebind escapes the loop scope. Also fixed a
  pre-existing typo (`PLessThanByteString` on integer length values
  → `PLt`).
- Strengthened call_test / inspect_replacing_test from parse-only
  to runtime-passing scenarios.
- lode/GAPS.md deduplicated — stale "New" stubs for N4/N5/N7 (since
  resolved) folded into single Resolved entries.

### 2026-05 Correctness Round V

- GAP-N11 ASSERT identifier wrapping — new helper
  `lift_identifier_to_data` lifts WS scalars (PIC X → PBData,
  PIC 9 → PIData) before `PEqualsData`; LINKAGE / SELECT UTXO
  identifiers pass through unwrapped. All four AssertOutput* /
  AssertMintedValue branches route through it.
- GAP-N12 ASSERT outputs iteration as Data — outputs / outputs[n] /
  output fields were indexed with native HeadList/TailList against
  what is actually a Data value (list-typed Data). Inserted
  `PUnListData` between extraction and walk; assert_test now
  runtime-covers both accept and reject scenarios.

---

## Remaining Work

> **2026-11-29 correction:** the round-V sentence below is a historical
> 2026-05 checkpoint claim kept verbatim; it is not the current state.
> The live open items are `lode/GAPS.md` / `lode/DEBT.md`, scoped for
> v0.1.0 in `lode/STATE.md` (2026-11-29 status table).

All issues recorded in `lode/GAPS.md` are resolved as of the round-V
checkpoint. The remaining items below are deferred enhancements with
no current blocker.

### Code Quality

- **Syntax helper**: keyword list duplicated in two functions.
- **Sourcemap golden tests**: all 43 contracts now have golden
  sourcemaps (2026-05 expansion); preserved by `make test-golden-sourcemaps`.
- **Forward references between paragraphs**: PERFORM N → M with
  M < N — resolved 2026-05-15 via deferred substitution. See
  `transform_perform_*` markers in `transform.ml`. Lane 86 r23:
  cyclic references (PERFORM cycles) now compile through shared
  call/return instead of refusing.
- **GAP-L10 use-site source-map precision** — Largely resolved as
  of 2026-05-19: `collect_stmt_locs` now covers all 19 statement
  variants so identifiers in those positions attribute to their
  using statement instead of the level-01 declaration. The deeper
  fix (per-occurrence loc on each CPS `TVar` + UPLC `Var`) is
  formally deferred — scope is ~300 CPS sites + ~100 UPLC sites +
  golden regen, and the user-visible benefit beyond the
  statement-level precision we already have is workflow polish
  rather than a correctness gap. See `lode/GAPS.md` GAP-L10 for
  the full sketch.
- **GAP-L9 unsupported example contracts** — Resolved 2026-05-19:
  46/46 example contracts compile. The 2026-05-19 sweep went 13 →
  8 (keyword renames) → 2 (legacy modernization) → 0 (after adding
  the `LENGTH OF <id>` operator and rewriting the two remaining
  contracts to use it).

### Future Features

- **Property-based testing (GAP-L3)** — Requires QCheck (flake.nix +
  env reload).
- **Desugaring pass (DEBT-D2)** — Major refactor, low immediate value.
- **UPLC cost profiling** — pluc-based optimization targeting once
  pluc 0.2.x evaluates V3 Aiken outputs reliably.

---

## Contract Modelling Roadmap (Stage 4+)

> Detailed designs: [`lode/CONTRACTS.md`](CONTRACTS.md)

Following the deployable Stage-2 AMM and Stage-3 LP-token policy,
the next set of demonstrator contracts has been scoped from a
four-agent cross-domain survey (DeFi, NFT/marketplace, governance,
infra/oracles). Seven phases, each landing a working contract plus
the language primitives it forces into existence.

| Phase | Contract                          | Primary new CABOL feature             |
|-------|-----------------------------------|---------------------------------------|
| 1     | Oracle aggregator (Charli3-style) | Reference inputs, threshold sigs      |
| 2     | CDP vault (Indigo-style)          | Rational arithmetic via muldiv        |
| 3     | Order-book DEX with batcher       | Multi-input matching, output lookup   |
| 4     | Wormhole-style VAA verifier       | secp256k1 signature builtins          |
| 5     | Governor + timelock + vote NFTs   | Dual time bounds, vote aggregation    |
| 6     | CIP-68 NFT + JPG-style marketplace| Asset-name slicing, royalty splits    |
| 7     | zk nullifier set (Tornado-style)  | BLS12-381 Groth16 verification        |

Foundational language work (reference inputs, muldiv, multi-input
matching, etc.) is sliced just-in-time across the phases that need
it rather than landing in a single up-front block. Phases 1+2 form
the "DeFi foundations" milestone; Phase 3 the "batching" milestone;
Phases 4–7 ship independently as priorities emerge.
