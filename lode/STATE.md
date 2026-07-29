# CABOL Implementation State

> **2026-07-29 bank-05 deep pin (open):** Opus C pin (ASCII policy 56B, literal
> Value spine, no config ref). fuel≤3500: Halt=0 (Error leaves only); fuel≥3700
> Lean exit 134; fuel 10000+tstack still multi-hour CPU (both-branch ifThenElse).
> Escalate residualization (memoize ifThenElse / earlier residual) next. Census
> implementer SCRATCH bank05/bank-05-census.txt.



> **2026-07-29 bank-04 CLOSED (deep pin + prop_spec):** Opus B deep conversion
> `bank04DeepPinnedSpendingInputs` (script credentials + lovelaceValue +
> redeemer Constr + PubKey attacker) → `applied_bank_04_deep` prep ~6–7min.
> Residual: head `ifThenElse`, Halt≈131, Error≈273, runSteps=0,
> listOpResidual=0. **prop_spec proven** (`bank04_deep_prop_spec` Iff, no
> axiom): residual success ↔ `(0 == forged+(after-before))=true`. Theorems
> path: `bank04_deep_goal` Valid via `rw prop_spec; blaster` on model.
> Opaque NC: residual alone **Falsified** (not Valid; counterexample
> forgedBal=1). Lake: `CabolBlaster.PropSpecDeep` Built with ✅ Valid.
> Evidence: implementer SCRATCH `bank-04-census.txt`, `propspec-deep-lake2.log`,
> `propspec-deep-nc.log`. Valid product artifact: `TheoremsDeep.olean` / `PropSpecDeep.olean`
> (`lake build CabolBlaster.TheoremsDeep`). Pattern shipped under
> `test/blaster_bank04_deep_pin/` for bank-05+ reuse. Generated
> `Prepared.lean` still lists `spendingInputs` for legacy Optimize path.
>
> **2026-07-29 bank-04 CEK ladder (superseded by Opus B):** under model, fuel
> 9789→9609; EqualsData bank-hash true; stall ForceFrame + unreduced BEq.
> residual_to_continue_false still GREEN. Do not resume hand CEK-to-Halt.
>
> **2026-07-29 bank-04 residual path (shallow DATA_ONLY):** Hand CEK after
> residual-op is H2. Deep DataList case-state (cabolRunCek both arms) is also
> H2 for bank-04: prep ~354s / 24MB olean. **Shallow** DataList case-state
> measured: prep ~1s, Prepared ~1MB, caseState×1+continueValue×2. Product
> still routes LEGACY+DATA_ONLY. Theorems Valid open; path is Opus B pin.
>
> **2026-07-29 product path landings (audit/2026-06-17-findings):** Phase 0
> Blaster Options `optimizeBudget` (default 0) + structured abort (never Valid),
> `rootRewriteCache`, `useLocalRewriteCache` default false; no `/tmp` product
> proof control. Phase 1 residual bridges (EqualsData, Un*∘constr, toData
> injectivity, ScriptContext/TxInfo/TxInInfo/TxOut UnConstrData∘toData,
> lovelaceOf_singleton) + coverage fail-loud + CEK reduction core
> (tryCatchSome, PLC headList/tailList/nullList, runSteps_halt) + residual
> equation lemmas for `@[irreducible]` prep residuals. NC: opaque residual
> Undetermined, false Falsified, budget abort structured. Open banks
> {01,05,07,08,09,10} still need prop_spec + Theorems Valid. Evidence:
> `make test-blaster-product-optimize`, `make test-blaster-residual-bridges`.
> Last updated: 2026-07-22. CABOL is a mature Cardano UPLC compiler with
> parser, CPS/desugaring, UPLC/source-map, LSP, Blaster proof-generation,
> and experimental Midnight/ZKIR paths. All six Cardano V3 script purposes
> are wired end-to-end. The active high-leverage proof status is now:
> CTF-01 through CTF-10 have historical strict focused/Nix Blaster
> evidence for `Valid`; CTF-01 has fresh 2026-07-19 HEAD proof evidence,
> CTF-06 has fresh 2026-07-16 HEAD proof evidence, and CTF-07/09 have
> fresh 2026-07-19 rechecks under the named legacy list-case prep profile. The
> root cause is Blaster proof-search shape, not CABOL source
> Blasterization: prep-CEK-only replays rebuild generated source,
> `Prepared`, and `Obligations`, then time out in `CabolBlaster.Theorems`
> for CTF-06/07/09, while adding
> `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` keeps symbolic
> DataList/PairDataList prep as explicit case states and closes the
> proofs. Preserved evidence: CTF-06 in
> `/tmp/cabol-ctf06-legacy-target` (`Theorems` 7.2s), CTF-07 in
> `/tmp/cabol-ctf07-prep-cek` (`Theorems` 27s), and CTF-09 in
> `/tmp/cabol-ctf09-prep-cek` (`Theorems` 6.4s), all reporting
> `Valid`. The 2026-07-18 CTF-07 prep-CEK-only replay in
> `/tmp/cabol-ctf07-bounded-indexed-only` rebuilt generated source,
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 1200s. The focused Make gates
> `test-blaster-ctf-06-nix`,
> `test-blaster-ctf-07-nix`, and `test-blaster-ctf-09-nix` now route
> through `test-blaster-ctf-prep-cek-legacy-list-nix`; default
> `test-blaster-ctf-nix` behavior remains unchanged. The
> extended bank corpus is fully in-source Blasterized and now
> nonrecursive at manifest level. All bank cases have focused Make
> proof-gate targets for reruns; bank-00, bank-02, bank-03, bank-06,
> bank-11, bank-12, and bank-13 have strict focused/Nix Blaster evidence
> for `Valid`, while bank-01, bank-04..05, and bank-07..10 still need
> strict proof closure. Bank-00 closed on 2026-07-22 after the exploit
> theorem was tightened to require a genuinely negative account balance,
> a positive withdrawal amount, and an aggregate attacker payout witness,
> while generated theorem tails retain `cabolValidOutputs ctx` through
> output simplification. Fresh evidence:
> `/tmp/cabol-bank00-refined-validoutputs-20260722` rebuilt generated
> source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
> (`Valid`, 412s), and `Diagnostics`. The prior 2026-07-20
> `Falsified` replay is now classified as a theorem/source-predicate
> weakness, not source-level Blasterization or runner failure. No mapped
> CTF or bank item is missing source-level Blasterization. A same-day
> Bank-08 proof-frontier patch adds a guarded CEK return-state bridge for
> the exact TxInInfo address-credential projection frame prefix and a
> generated theorem-prelude simplifier for exact singleton output-count
> facts. A fresh focused CTF-01 replay in
> `/tmp/cabol-ctf01-bank08-current-20260722` rebuilt generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
> and diagnostics. The fresh Bank-08 replay in
> `/tmp/cabol-bank08-count-collapse-20260722` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the 1200s cap; the
> generated theorem now contains the `hSource4`/`hSource7` exact-count
> collapse and no visible `runSteps` / `State.Return` frontier. Treat this
> as reusable proof-frontier support, not Bank-08 closure. A same-day
> proof-profile patch
> now rewrites selected CardanoLedgerApi V1/V2/V3 TxInfo/context
> `Recursor.map` list mappers into equivalent public structural
> recursion whenever prep-CEK/proof-fastpath patching is enabled.
> Post-patch focused Bank-04 and Bank-05 replays in
> `/tmp/cabol-bank04-structural-full-20260717` and
> `/tmp/cabol-bank05-structural-full-20260717` rebuilt patched
> CardanoLedgerApi, generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`. Bank-04 remains nonrecursive at
> 126,806 bytes / 1,547 lines / 220 builtins; Bank-05 remains
> nonrecursive at 142,163 bytes / 1,726 lines / 246 builtins. Treat the
> mapper profile as reusable proof-shape support, not bank-04 or bank-05
> theorem closure. A later Bank-05 theorem-local indexed-asset rewrite
> trace rebuilt quickly but stayed at the same six `runSteps default` /
> `State.Return` frontier with 18 `UnMapData`, 138 `EqualsData`, 42
> `EqualsInteger`, and 24 each of `HeadList` / `TailList` / `NullList`
> (`/tmp/cabol-bank05-assetfact-runsteps-trace-240-20260719.log`), so do
> not retry theorem-side Bank-05 source/asset fact rewrites as closure. A
> follow-up runner patch now productizes a guarded
> partial-list builtin reducer, `cabolReduceListBuiltinFunctionApp?`, for
> known `BuiltinFunctions.List.headList` / `tailList` / `nullList` wrapper
> applications over concrete CEK list values into `Option CekValue` results.
> The `nullList` wrapper branch reuses the existing CEK builtin evaluator
> and was verified by a fresh focused CTF-01 Nix replay in
> `/tmp/cabol-ctf01-null-wrapper-20260719`, which rebuilt generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
> and diagnostics. A fresh Bank-10 replay in
> `/tmp/cabol-bank10-list-reducer-current` also built
> `CabolBlaster.Optimize`, but the warmed `CabolBlaster.Theorems` replay
> timed out after the full 1200s cap with no `Theorems.olean`
> (`/tmp/cabol-bank10-list-reducer-current-theorems-1200-20260718.log`).
> This is reusable proof-shape support only; no open bank theorem gate is
> closed by it.
> A follow-up runner patch now also productizes
> `cabolReduceOptionCasesOnApp?`, reducing `Option.casesOn` when the
> discriminator is already known or becomes known through the existing
> list/eval builtin reducers. It was proof-smoked by a fresh focused CTF-01
> Nix replay in `/tmp/cabol-ctf01-option-cases-20260719`, which rebuilt
> generated source, prep-CEK `Prepared`, `Obligations`,
> `CabolBlaster.Theorems` (`Valid`), and diagnostics. A fresh Bank-08 replay
> in `/tmp/cabol-bank08-option-cases-20260719` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and a
> separate diagnostics target, then timed out only in
> `CabolBlaster.Theorems` after the 1200s cap. Treat the option-case reducer
> as reusable proof-shape support, not Bank-08 closure.
> A same-day runner patch now also adds a guarded CEK data-return
> materializer for `runSteps` states that are literally
> `State.Return stack (VCon (Const.Data (toData x)))` and whose next frame
> consumes constructor data (`UnConstrData`, `UnMapData`, or `UnListData`).
> It is intentionally not part of general value whnf dispatch after a broad
> scratch variant regressed focused CTF-01 theorem time. The narrowed patch
> was proof-smoked by a fresh focused CTF-01 Nix replay in
> `/tmp/cabol-ctf01-cek-data-normalizer-20260719c`, which rebuilt generated
> source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
> (`Valid`, 1.5s), and diagnostics. A fresh Bank-08 replay in
> `/tmp/cabol-bank08-cek-data-normalizer-20260719` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after the 1200s cap. Treat this
> as reusable CEK normalization support, not Bank-08 closure.
> A follow-up runner patch now also normalizes CEK `ConstDataList` values
> produced by known TxInfo data-list mappers when the next stack frame
> consumes list data (`HeadList`, `TailList`, or `NullList`). The hook is
> intentionally stack-guarded and reuses the public structural
> `txInfoInputsToListData` / `txInfoOutputsToListData` reducer. A fresh
> focused CTF-01 Nix replay in
> `/tmp/cabol-ctf01-txinfo-list-value-normalizer-20260719` rebuilt generated
> source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
> (`Valid`, 1.5s), and diagnostics. A fresh Bank-10 replay in
> `/tmp/cabol-bank10-txinfo-list-value-normalizer-proof-20260719` rebuilt
> generated source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`; the generated profile remains
> nonrecursive at 121,957 bytes / 1,487 lines / 203 builtins. The matching
> scratch trace
> `/tmp/cabol-bank10-txinfo-list-value-trace-420-20260719b.log` reduces the
> previous direct CEK frontier to six high-level `isSuccessful (prop ...)`
> branches with no `runSteps default`, `State.Return`,
> `ifBoundOtherwiseError`, `UnMapData`, `EqualsData`, `HeadList`,
> `TailList`, or `NullList` markers. A direct theorem-tail prop-unfold
> diagnostic
> `/tmp/cabol-bank10-prop-unfold-trace-300-20260719.log` expands back into
> six `cabolRunDataListOpResidual 9790` goals with `EqualsData` and list
> builtins, so the next Bank-10 hook remains Blaster residual
> normalization, not generated theorem-tail `simp`. Treat this as reusable
> CEK TxInfo list-value normalization support, not Bank-10 closure.
> A later 2026-07-18 theorem-generator pass emits transparent bounded
> spending own-input and own-datum facts only for multi-input theorems that
> use indexed input, `CURRENT-DATUM`, or `CURRENT-SPENDING-UTXO`
> predicates, avoiding aggregate-only CTF branch splits. Bank-10 keeps the
> new facts and the preserved `/tmp/cabol-bank10-gen-bounded-validity`
> replay removes the prior opaque own-input fake model, then reaches
> `CabolBlaster.Theorems`/SMT and reports `Falsified`: the source theorem
> can still choose the current `ownTxOutRef` as an `ACCOUNT-SCRIPT` input
> while separately asserting `INPUT 0 AT SCRIPT-HASH BANK-SCRIPT`.
> CABOL/Blaster now has the additive theorem predicate
> `CURRENT-SPENDING-UTXO IS INPUT n`; Bank-10 uses
> `CURRENT-SPENDING-UTXO IS INPUT 0`, and the generated theorem preserves
> this as `hSource6IndexedOwnInput : inputOutRef = ownTxOutRef` plus
> targeted own-input rewrites. Fresh non-reused replays in
> `/tmp/cabol-bank10-current-input-predicate`,
> `/tmp/cabol-bank10-current-input-projection2`, and
> `/tmp/cabol-bank10-current-input-rewrite` all rebuild generated source,
> prep-CEK `Prepared`, and `Obligations`; the final rewrite replay still
> times out only in `CabolBlaster.Theorems` after the 1200s cap with no
> `Theorems.olean`. Treat Bank-10 as remaining theorem/SMT proof-search
> and CEK/value-map simplification work, not missing source-level
> Blasterization, generated source, `Prepared`, optimizer, opaque
> own-input proof plumbing, or current-input theorem expressivity.
> A 2026-07-19 runner experiment, not landed, tried a guarded TxInInfo
> script-credential CEK prefix scanner for the Bank-10
> `UnConstrData`/`HeadList`/`EqualsData` branch. Fresh optimize validation
> in `/tmp/cabol-bank10-txin-credential-prefix-20260719b` built patched
> `OptimizeApp`, `CabolBlaster.Optimize`, and generated dependencies; the
> strict Bank-10 replay in
> `/tmp/cabol-bank10-txin-credential-prefix-proof-20260719` rebuilt
> generated source, prep-CEK `Prepared`, `Obligations`, and diagnostics,
> then timed out only in `CabolBlaster.Theorems` after 1200s with no
> `Theorems.olean`. Scratch residual logging in
> `/tmp/cabol-bank10-current-trace-20260719.log` reached six post-split
> `isSuccessful ...prop...` goals, and scratch `simp` / `dsimp` theorem-tail
> variants each timed out under 180s. The experiment was rejected for now
> because fresh CTF-01 replays in
> `/tmp/cabol-ctf01-txin-prefix-regression-20260719` and
> `/tmp/cabol-ctf01-txin-prefix-regression2-20260719` failed quickly in
> `CabolBlaster.Theorems` with unsolved `ContinueValue` goals, including
> after backing out only the general `EqualsData` rewrite. A same-day
> theorem-generator fix now splits `ownDatum` whenever preserved spending
> datum/path facts are present, and the fresh focused replay in
> `/tmp/cabol-ctf01-own-datum-split-20260719b` rebuilds generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
> (`Valid`), and diagnostics. The scanner remains rejected as a Bank-10
> result, but focused CTF-01 is green again on HEAD.
> A same-workspace theorem-local 2026-07-19 Bank-10 replay then compared
> the old Step78 trace shape against the current strict
> `CURRENT-SPENDING-UTXO IS INPUT 0` source. The current `dsimp` trace
> (`CabolBlaster.TheoremsCurrentDsimpTrace`,
> `/tmp/cabol-bank10-current-dsimp-trace-20260719.log`) builds but leaves
> six post-split `isSuccessful (prop ...)` branches. A bounded current CEK
> trace (`CabolBlaster.TheoremsCurrentCekTrace`,
> `/tmp/cabol-bank10-current-cek-trace-20260719.log`) builds and exposes
> six `runSteps default` branches with 120 `EqualsData`, 102 `dbi_8`, 24
> `UnMapData`, and 30 each of `HeadList` / `TailList` / `NullList`. The
> deeper current trace (`CabolBlaster.TheoremsCurrentDeepCekTrace`,
> `/tmp/cabol-bank10-current-deep-cek-trace-20260719b.log`) builds when
> capped before the final broad `simp`; it removes `runSteps` and
> `UnMapData` from the trace, but still leaves six
> `ifBoundOtherwiseError` branches with 66 `EqualsData`, 108 `dbi_8`, 102
> `HeadList`, 66 `TailList`, and 66 `NullList`. Rebuilding the older
> Step78 trace
> (`/tmp/cabol-bank10-step78-ifbound-simp-trace-20260719.log`) reaches one
> branch and 40 `State.Return` occurrences, but that source predates the
> current-spending predicate. Applying its final broad `simp` directly to
> the current strict trace times out at Lean `whnf` (`line 620`) before
> trace emission. Treat the old one-branch Step78 boundary as historical;
> the current Bank-10 hook must move the strict six-branch
> `ifBoundOtherwiseError` / list / value-map continuation, not just replay
> the old Step78 simplifier. A later theorem-local
> `CabolBlaster.TheoremsCurrentIfBoundLookupTrace20260719` scratch in the
> same workspace applied only `simp [CekMachine.ifBoundOtherwiseError]`
> after the capped CEK unfold and rebuilt in 93s
> (`/tmp/cabol-bank10-current-ifbound-lookup-trace-240-20260719.log`,
> exit 0). That removes `ifBoundOtherwiseError`, `runSteps`, and
> `UnMapData`, leaving direct `State.Return` branches with 78
> `EqualsData`, 114 `dbi_8`, 102 `HeadList`, 78 `TailList`, and 66
> `NullList`. The matching proof copy
> `CabolBlaster.TheoremsCurrentIfBoundLookupBlaster20260719` still timed
> out under 300s with no `.olean`
> (`/tmp/cabol-bank10-current-ifbound-lookup-blaster-300-20260719.log`,
> exit 124), and a post-lookup list-wrapper theorem-local simplifier
> emitted a larger partial trace before timing out at Lean `whnf`
> (`/tmp/cabol-bank10-current-ifbound-list-trace-240-20260719.log`).
> The next Bank-10 hook should start below the post-lookup
> `State.Return` list/value-map continuation; do not promote the lookup
> simplifier alone as proof closure.
> A follow-up scratch-only generated optimizer hook in the same preserved
> Bank-10 workspace reduced guarded `Option CekValue` state matches whose
> discriminator is one of the existing `BuiltinFunctions.List.headList` /
> `tailList` / `nullList` wrapper results. The patched
> `Blaster.Optimize.Rewriting.OptimizeApp` built, but `CabolBlaster.Optimize`
> still reported `Undetermined`
> (`/tmp/cabol-bank10-current-option-cases-optimize-300-20260719.log`), and
> `CabolBlaster.TheoremsCurrentIfBoundLookupBlaster20260719` still timed out
> under 420s with no `.olean`
> (`/tmp/cabol-bank10-current-option-cases-blaster-420-20260719.log`). This
> ruled out treating option/list matching as Bank-10 closure. The later
> landed reducer is reusable normalization only; the remaining bridge is still
> the branch-local `State.Return` frame/value-map traversal after the lookup.
> A follow-up forced rebuild of
> `CabolBlaster.TheoremsCurrentIfBoundLookupTrace20260719` against the same
> scratch dependency state, including the option/list reducer and the
> scratch TxIn credential-prefix reducer, completed in 116s but left the
> exact same marker counts as the previous lookup trace: 12
> `State.Return`, zero `runSteps default`, zero `ifBoundOtherwiseError`,
> zero `UnMapData`, 228 `UnConstrData`, 102 `SndPair`, 78 `TailList`,
> 102 `HeadList`, 66 `NullList`, 78 `EqualsData`, six `some V`, and six
> `isSuccessful` goals
> (`/tmp/cabol-bank10-current-combined-reducers-trace-300-20260719.log`).
> A theorem-local direct `headList` unfold variant,
> `CabolBlaster.TheoremsCurrentHeadListUnfoldTrace20260719`, also rebuilt
> in 101s and still exposed 12 `State.Return`, 12 visible `headList`,
> six `some V`, and six `isSuccessful` goals
> (`/tmp/cabol-bank10-current-headlist-unfold-trace-240-20260719.log`).
> Treat both as negative evidence for theorem-local list/option unfolding;
> the next Bank-10 attempt needs a branch-local Blaster/state reducer that
> consumes the option-match branch or exact `State.Return` frame prefix,
> not another direct theorem-tail unfold.
> A scratch follow-up in the same generated workspace then added direct
> `Option.casesOn CekValue` handling inside the success-state fast path and
> chained selected `some` branches into the existing TxIn credential
> `EqualsData` prefix reducer. The patched
> `Blaster.Optimize.Rewriting.OptimizeApp` compiled, but the focused
> `CabolBlaster.TheoremsCurrentIfBoundLookupBlaster20260719` replay still
> timed out under 420s with no `.olean`
> (`/tmp/cabol-bank10-option-success-reducer-blaster-420-20260719.log`).
> Do not add a direct raw-`State.Return` success shortcut: `isSuccessful`
> is `isHaltState`, so the remaining bridge must be a semantically guarded
> fuel-aware `runSteps`/`step` continuation reducer, not a theorem-local
> option unfold or an unconditional return-state success rewrite.
> A scratch copy in
> `/tmp/cabol-bank10-runsteps-match-normalize-20260719` then tried the
> narrow fuel-aware variant: after selecting a `runSteps.match_1` branch,
> `cabolOptimizeSuccessState?` normalized that branch through the existing
> `cabolReduceRunStepsApp?` before rebuilding `isSuccessful`. The patched
> `OptimizeApp` compiled and
> `CabolBlaster.TheoremsCurrentIfBoundLookupTrace20260719` rebuilt under a
> 300s cap, but the trace stayed identical to the combined-reducer
> baseline: 12 `State.Return`, zero `runSteps default`, zero
> `ifBoundOtherwiseError`, zero `UnMapData`, 228 `UnConstrData`, 102
> `SndPair`, 78 `TailList`, 102 `HeadList`, 66 `NullList`, 78
> `EqualsData`, six `some V`, and six `isSuccessful`
> (`/tmp/cabol-bank10-runsteps-match-normalize-trace-300-20260719.log`).
> Do not promote runSteps-match result normalization alone; the exact
> post-lookup `State.Return` frame/value-map branch remains the blocker.
> A same-workspace 2026-07-18 Bank-04 corrected `.prop`
> trace, `CabolBlaster.TheoremsBank04PropTrace20260718`, builds and
> reaches six raw `runSteps default (State.Return ...) 9789` success
> matches with zero direct `cabolRunDataListOpResidual`,
> `cabolContinueValue`, or private mapper anchors, six `UnMapData` sites,
> and 414 `UnConstrData` occurrences
> (`/tmp/cabol-bank04-prop-trace-20260718.log`). The matching real proof
> copy, `CabolBlaster.TheoremsBank04PropBlaster20260718`, exited 124
> under a 420s cap after replaying `Prepared`, with no `.olean`
> (`/tmp/cabol-bank04-prop-blaster-420-20260718.log`). Keep Bank-04 on
> the same branch-local CEK `State.Return` builtin-frame/value-map
> boundary as Bank-05/09/10, with the heaviest current `UnConstrData`
> pressure; do not retry source Blasterization, mapper recovery, final
> wrapper cleanup, or shallow raw-match reducers as closure. A later
> 2026-07-19 scratch in the same workspace added a
> `State.casesOn`/`runSteps` scrutinee reducer to `OptimizeApp` and
> `Basic`; both compiled, and
> `CabolBlaster.TheoremsBank04PropTrace20260718` rebuilt
> (`/tmp/cabol-bank04-statecases-runsteps-trace-20260719.log`, exit 0),
> but the trace was unchanged: six `runSteps default`, six
> `State.Return`, 36 `IfThenElse`, 120 `EqualsData`, 42
> `EqualsInteger`, six `UnMapData`, 414 `UnConstrData`, and 24 each of
> `HeadList` / `TailList` / `NullList`. Do not productize this shallow
> `State.casesOn`/runSteps scrutinee hook as Bank-04 closure. A follow-up
> scratch in the same workspace raised `cabolRunStepsReducerLimit` from
> 24 to 96 in generated `OptimizeApp.lean`. `OptimizeApp` compiled
> (`/tmp/cabol-bank04-runsteps-limit96-optapp-20260719.log`, exit 0) and
> `CabolBlaster.TheoremsBank04PropTrace20260718` rebuilt
> (`/tmp/cabol-bank04-runsteps-limit96-prop-trace-240-20260719.log`,
> exit 0), but the boundary remained byte-for-byte equivalent at the
> useful counters: six `runSteps default`, six `State.Return`, 414
> `UnConstrData`, six `UnMapData`, 120 `EqualsData`, and 24 each of
> `HeadList` / `TailList` / `NullList`. Do not spend another Bank-04 slot
> on a generic bounded `runSteps` reducer-budget increase. A fresh
> Bank-08 replay in
> `/tmp/cabol-bank08-structural-full-20260717` under the same profile
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the 1200s cap with no
> `Theorems.olean`; it remains nonrecursive at 199,928 bytes / 2,413
> lines / 341 builtins. The generated theorem source no longer exposes
> the prior private V3 `txInfoInputsToListData.go` anchor. A
> projection-specific scratch trace in
> `/private/tmp/cabol-bank08-prop-proj-unfold-trace-20260717.log`
> unfolds `applied_bank_08_self_collision_token_escape_defect.prop` and
> exposes six `cabolRunDataListOpResidual 9785 ... op=2` goals over the
> public V3 serialized input list, with twelve embedded `UnMapData`
> sites. A same-day theorem-local op-2 unfold scratch in
> `/tmp/cabol-bank08-op2-unfold-tail-20260717/bank-08-self-collision.blaster`
> built `CabolBlaster.TheoremsOp2UnfoldTailTrace20260717` and reduced the
> trace to six `isSuccessful (cabolContinueValue 9785 ... Bool false)`
> goals, zero direct `cabolRunDataListOpResidual` terms, and the same
> twelve `UnMapData` sites. The matching
> `CabolBlaster.TheoremsOp2UnfoldTailBlaster20260717` warmed replay timed
> out after 180s (`exit=124`) after prep-CEK `Prepared`, with no `.olean`.
> A copied `only-optimize` diagnostic in the same scratch workspace also
> timed out after reaching prep-CEK `Prepared` under a 420s cap
> (`/tmp/cabol-bank08-op2-unfold-tail-onlyopt-trace-20260717.log`,
> `exit=124`) and produced no trace artifact or `.olean`.
> Bank-08's next useful bridge is below the Bool-false
> `cabolContinueValue` CEK/value-map continuation, not op-2 null-list
> normalization, mapper recovery, or source Blasterization. A follow-up
> trace in the same workspace unfolds `cabolContinueValue` and four CEK
> `runSteps`/`step` layers, moving the six goals to direct
> `runSteps ... 9781` states headed by `VBuiltin IfThenElse` with delayed
> branch arguments and the same twelve `UnMapData` sites. The matching
> deterministic proof copy still times out under 240s after `Prepared`
> (`/tmp/cabol-bank08-op2-runsteps-blaster-240-20260717.log`,
> `exit=124`) with no `.olean`; the next Bank-08 hook is below that
> Bool-false `IfThenElse` branch-continuation/value-map scanner. Later
> 2026-07-18 HeadList argument and second-constructor-field
> materializer scratches compiled, but the focused state-head theorem
> still timed out after 420s and the only-optimize trace timed out after
> 300s with no `.olean`/`.trace`, so Bank-08 still needs a branch-local
> address/value-map scanner rather than another standalone projection
> materializer. A 2026-07-19 native-asset equality-map scanner experiment
> compiled and passed a CTF-01 optimize smoke, but the fresh Bank-08 replay
> in `/tmp/cabol-bank08-native-scanner-20260719` timed out only in
> `CabolBlaster.Theorems` after 1200s, and scratch instrumentation produced
> no `[cabol-bounded-value]` or `[cabol-native-scanner]` markers during
> `CabolBlaster.Optimize` or a warmed 180s theorem replay. The native
> value-of-asset null-list scanner is not on the current Bank-08 proof
> path; do not retry it without a lower trace that reaches the bounded-value
> hook. A same-workspace theorem-prelude indexed-asset rewrite retest in
> `/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
> rebuilt `CabolBlaster.TheoremsOp2RunSteps32IfBound2AssetRwTrace20260719`,
> but the real `CabolBlaster.TheoremsAssetRw` proof timed out after
> `Prepared` under 300s with no `.olean`. The trace counts are unchanged
> against `/tmp/cabol-bank08-headlist-arg-scan-trace-20260718.log`: six
> `runSteps default (State.Return ... HeadList) 9753` branches, 84
> `EqualsData`, 126 `dbi_12`, 186 `dbi_13`, 60 `HeadList`, 48 `TailList`,
> 48 `NullList`, zero `UnMapData`, and the same 3/3 `hSource4`/`hSource7`
> split. Do not spend the next Bank-08 slot on theorem-prelude
> indexed-asset rewrites. A same-workspace 2026-07-19 address-materializer
> probe patched generated `OptimizeApp.lean` to materialize known
> `TxOut` address/credential fields while converting TxOuts to `Data`.
> It compiled
> (`/tmp/cabol-bank08-address-materializer-optapp-20260719.log`, exit 0),
> but `CabolBlaster.Optimize` stayed `Undetermined`
> (`/tmp/cabol-bank08-address-materializer-optimize-20260719.log`) and the
> focused state-head theorem timed out under 420s with no `.olean` or new
> state-head trace
> (`/tmp/cabol-bank08-address-materializer-statehead-420-20260719.log`,
> `exit=124`). Do not retry standalone TxOut/address Data materialization
> as Bank-08 closure; the next useful hook must consume the branch-local
> multi-frame CEK sequence through the address credential comparison. A
> follow-up branch-local address-credential bridge in the same generated
> `OptimizeApp.lean` recognized the exact `State.Return ... HeadList`
> frame prefix through `UnConstrData`, `SndPair`, `HeadList`,
> `EqualsData`, and `dbi_8`, rewrote the extracted credential through the
> optimizer equality map, and compiled
> (`/tmp/cabol-bank08-address-credential-bridge-optapp-20260719.log`,
> exit 0). It did not move the proof: `CabolBlaster.Optimize` remained
> `Undetermined`
> (`/tmp/cabol-bank08-address-credential-bridge-optimize-20260719.log`),
> the focused state-head theorem timed out under 420s with no `.olean` or
> new state-head trace
> (`/tmp/cabol-bank08-address-credential-bridge-statehead-420-20260719.log`,
> `exit=124`), and instrumented exact/only-optimize retries emitted no
> `[bank08-addr-bridge]` markers before their caps
> (`/tmp/cabol-bank08-address-credential-instrumented-statehead-150-20260719.log`,
> `/tmp/cabol-bank08-address-credential-instrumented-onlyopt-240-20260719.log`).
> Do not promote this equality-map CEK-prefix hook as Bank-08 closure; the
> next attempt needs an earlier split or theorem-local route that reaches
> the exposed six goals before optimizer/proof timeout. A theorem-local
> follow-up in the preserved
> `/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
> workspace confirms that earlier route is reachable but not yet closure:
> a scratch marker at the exposed boundary fired six times and rebuilt in
> 18s (`/tmp/cabol-bank08-six-headlist-marker-trace-300-20260719.log`);
> eight extra deterministic `runSteps`/`step` unfold-dsimp pairs plus
> `ifBoundOtherwiseError` simplification rebuilt in 17s and moved the six
> old `State.Return ... HeadList` / fuel-9753 goals to six
> `State.Eval ... (Term.Var "dbi_1")` / fuel-9745 goals
> (`/tmp/cabol-bank08-extra-unfold-trace-300-20260719.log`). A deeper
> scratch-only unfold burst rebuilt in 46s and moved the frontier again to
> six fuel-9729 goals headed by
> `BuiltinFunctions.List.headList` over the concrete serialized input
> `ConstDataList`, returning through the existing builtin-frame stack on
> `some V` or `State.Error` on `none`
> (`/tmp/cabol-bank08-extra-unfold24-trace-300-20260719.log`). A final
> theorem-local `headList`/`PlutusCore.List.headList`/`tryCatchSome` plus
> `Except.pure` simplification probe also rebuilt in 46s and fired six
> `[bank08-after-except-pure-simp]` markers, but left the same six
> fuel-9729 goals with `State.Return`/`State.Error` option branches and an
> inner `pure (toData firstInput)` / `Except.ok` match
> (`/tmp/cabol-bank08-except-pure-simp-trace-300-20260719.log`). The
> companion optimizer-marker route emitted zero
> `[bank08-runsteps-seen]` / `[bank08-headlist-candidate]` hits before its
> 300s cap (`/tmp/cabol-bank08-marker-onlyopt-300-20260719.log`), and the
> generated theorem writer has no narrow per-case proof-tail hook today.
> A stronger same-workspace option/materializer trace copy,
> `CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionTrace20260719`, added
> `simp [Except.pure, pure]`, `dsimp`, and one more theorem-local
> `runSteps`/`step` unfold. It rebuilt in 47s and fired six
> `[bank08-after-option-materializer-step]` markers, but expanded the CEK
> `step` match into a much larger fuel-9728 expression instead of a small
> success state (`/tmp/cabol-bank08-option-materializer-trace-300-20260719.log`,
> exit 0).
> A narrower same-workspace
> `CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionBranchTrace20260719`
> then added only `simp [Except.pure, pure, Option.bind, Except.bind]`
> and `dsimp` before the trace. It rebuilt under the 300s cap and
> removed the `some V` / `State.Error` / `Except.ok` wrappers, leaving
> six raw `runSteps default (State.Return ...) 9729` goals with 60
> `HeadList`, 48 `TailList`, 42 `NullList`, and 54 `EqualsData`
> occurrences
> (`/tmp/cabol-bank08-option-branch-trace-300-20260719.log`).
> A guarded runner hook for this option-return/error shape now compiles
> in `Blaster.Optimize.Rewriting.OptimizeApp`; fresh CTF-01
> `CabolBlaster.Optimize` and `CabolBlaster.Theorems` replays in
> `/tmp/cabol-ctf01-option-return-hook-20260719` and
> `/tmp/cabol-ctf01-option-return-hook-theorem-20260719` still complete
> (`Theorems` reports `Valid`). The preserved Bank-08 only-opt retry
> with that hook, however, timed out under 300s before emitting
> `[bank08-runsteps-seen]` or final trace markers
> (`/tmp/cabol-bank08-option-return-reducer-onlyopt-rerun-300-20260719.log`).
> Treat the hook as reusable proof-shape support, not Bank-08 closure. A
> 2026-07-22 address-credential/count-collapse follow-up exercised that
> handoff direction and removed visible raw `runSteps` / `State.Return`
> markers from the generated theorem, but the strict replay still timed
> out in final theorem/SMT proof search. A
> fresh Bank-09 replay in
> `/tmp/cabol-bank09-structural-full-20260717` likewise rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`;
> it remains nonrecursive at 187,522 bytes / 2,263 lines / 317 builtins,
> and the generated theorem source no longer exposes the prior private V3
> input-list mapper anchor. A 2026-07-18 theorem-local continuation trace
> in the same workspace,
> `CabolBlaster.TheoremsBank09ContinueTrace20260718`, unfolds the exact
> prepared prop and reaches six raw
> `runSteps default (State.Return ...) 9776` success matches with zero
> `cabolRunDataListOpResidual`, zero `cabolContinueValue`, zero private
> mapper anchors, twelve `UnMapData` sites, and 306 `UnConstrData`
> occurrences (`/tmp/cabol-bank09-continue-trace-20260718.log`). The
> matching real proof copy,
> `CabolBlaster.TheoremsBank09ContinueBlaster20260718`, exited 124 under
> a 420s cap after replaying `Prepared`, with no `.olean`
> (`/tmp/cabol-bank09-continue-blaster-420-20260718.log`). Keep Bank-09
> on the same branch-local CEK `State.Return` builtin-frame/value-map
> boundary as Bank-05/08/10, with heavier `UnConstrData` pressure; do not
> retry source Blasterization, mapper recovery, shallow residual
> normalization, or raw `fromHaltState` / `State.casesOn` match reducers
> as closure. A 2026-07-19 fresh current replay in
> `/tmp/cabol-bank09-current-replay-20260719/bank-09-twin-bank.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
> manifest remains nonrecursive at 187,522 bytes / 2,263 lines / 317
> builtins, and the generated theorem source is 319 lines. A copied
> `CabolBlaster.TheoremsBank09CurrentTrace20260719` module that replaced
> only the final `blaster` tail with `trace_state; admit` also timed out
> under 300s before emitting a trace
> (`/tmp/cabol-bank09-current-trace-20260719.log`). A same-day
> pre-redeemer stdin trace skips that generated `cases redeemer` block and
> completes in 5.8s, reaching six `runSteps default (State.Return ...)`
> branches with 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, 30
> each of `EqualsInteger` / `HeadList` / `TailList` / `NullList`, and no
> `admit` marker in the log
> (`/tmp/cabol-bank09-current-preredeemer-trace-300-20260719.log`). The
> matching pre-redeemer proof-only `try blaster (timeout: 10)` stdin tail
> timed out under 420s with no Lean result
> (`/tmp/cabol-bank09-current-preredeemer-blaster-420-20260719.log`), and
> the final-tail `try blaster` copy after redeemer splitting also timed
> out under 420s
> (`/tmp/cabol-bank09-current-continue-blaster-420-20260719.log`). Treat
> the pre-redeemer split as a diagnostic shortcut only. A scratch marker at
> the narrow `cabolApplyBuiltinSuccess?` hook then showed
> `CabolBlaster.Optimize` reaches six `IfThenElse` builtin frames and one
> `HeadList` frame, but remains `Undetermined`; the `HeadList` argument is
> `ConstDataList` over symbolic
> `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData`
> (`/tmp/cabol-bank09-headlist-inner-head-optimize-240-20260719.log`).
> Adding public `txInfoInputsToListData` unfolding to the pre-redeemer
> trace removes all visible `runSteps default`, `State.Return`, and
> public mapper heads, and leaves six
> `cabolRunDataListOpResidual 9776 ... 2 [...]` goals with 12
> `UnMapData`, 360 `UnConstrData`, 126 `EqualsData`, and 36
> `EqualsInteger` occurrences
> (`/tmp/cabol-bank09-preredeemer-public-mapper-trace-300-20260719.log`).
> The matching public-mapper proof tail timed out under 420s
> (`/tmp/cabol-bank09-preredeemer-public-mapper-blaster-420-20260719.log`).
> A clean pre-redeemer rerun with V3 input-mapper plus
> `cabolRunDataListOpResidual` / `cabolContinueValue` unfolding completed
> quickly and removed visible residual helpers entirely, but it only moved
> the frontier back to six `runSteps default` / `State.Return ... Bool
> false` continuation goals with 30 each `HeadList` / `TailList` /
> `NullList`, 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, and
> 30 `EqualsInteger`
> (`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-trace-300-20260719.log`).
> Bank-09 therefore needs a value-map/continuation reducer below the
> public mapper and residual unfolds, not a final-tail proof hook, a pure
> `HeadList` continuation shortcut, or a residual-op-only reducer. The
> matching input-mapper plus residual-unfold proof tail timed out under
> 420s with no Lean result
> (`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-blaster-420-20260719.log`).
> A scratch residual-state reducer in the preserved Bank-09 workspace
> taught the bounded `runSteps` state-head path to turn known
> `cabolRun{Data,PairData,Const}ListOpResidual` op/list shapes into the
> exact next `cabolContinueValue` or `State.Error`; it compiled, but
> `CabolBlaster.Optimize` still reported `Undetermined` with the same six
> `IfThenElse` builtin-frame markers and one symbolic
> `HeadList`/`txInfoInputsToListData` marker
> (`/tmp/cabol-bank09-list-residual-state-optimize-recheck-240-20260719.log`).
> A broader scratch monadic continuation normalizer failed to compile due
> to mutual-block/forward-reference shape
> (`/tmp/cabol-bank09-monadic-continuation-optimize-240-20260719.log`).
> A follow-up production-shaped monadic `runSteps` retry hook compiled
> through a fresh Bank-09 generated stack
> (`/tmp/cabol-bank09-runsteps-whnf-20260719`): patched Blaster
> dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, `Diagnostics`,
> `OptimizeApp`, and `Basic` built, but `CabolBlaster.Theorems` timed out
> after 1200s with no `Theorems.olean`; `CabolBlaster.Optimize` remained
> `Undetermined`
> (`/tmp/cabol-bank09-runsteps-whnf-optimize-300-20260719.log`), and a
> scratch marker rebuild recorded zero `[cabol-runsteps-whnf]` hits
> (`/tmp/cabol-bank09-runsteps-whnf-marker-optimize-300-20260719.log`).
> Two smaller follow-up scratch hooks in the same preserved workspace also
> failed to match the live residual: an 8-step false-`IfThenElse` return
> jump compiled but kept `CabolBlaster.Optimize` `Undetermined` with zero
> `[cabol-false-ite-return]` hits
> (`/tmp/cabol-bank09-false-ite-return-optimize3-300-20260719.log`), and a
> fuel-accounted one-step `State.Return` / `VBuiltin IfThenElse` condition
> reducer compiled but kept `Optimize` `Undetermined` with zero
> `[cabol-bank09-return-ite]` hits
> (`/tmp/cabol-bank09-return-ite-scratch-optimize-300-20260719.log`).
> Do not promote these attempts as Bank-09 closure; the next code slot
> should deliberately extend the existing CEK success/step mutual block or
> add an in-place list/value-map normalization that matches below the
> current builtin-frame redex. A fresh Bank-00 replay in
> `/tmp/cabol-bank00-structural-full-20260717` under the same structural
> mapper profile rebuilt generated source, patched Blaster dependencies,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`;
> it remains nonrecursive at 72,282 bytes / 891 lines / 111 builtins, and
> generated `Theorems.lean` is 278 lines. An initial same-workdir rerun
> exposed a raw-name Blaster optimizer regression on
> `PlutusCore.Data.equalsData`; the runner now emits the canonical
> `PlutusCore.Data.PlutusCore.DataInternal.equalsData` residual, and the
> rerun reached the theorem timeout. Keep Bank-00 classified as
> post-alias theorem/proof-search over the output/data/value continuation,
> not generated setup, obligations, source Blasterization, or raw
> `equalsData` name resolution. A fresh optimize-only Bank-00 trace in
> `/tmp/cabol-bank00-fresh-opttrace-20260717` confirms
> `BLASTER_LAKE_OPT_TRACE=1` now layers on the proof-fastpath patch
> stack: generated source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations` replayed, and `CabolBlaster.Optimize`
> built in 116,595 ms with `Undetermined`. The final optimizer profile
> ended at `total=55708`, `appImplicit=16604`, `appExplicit=14516`,
> `matchReduce.hit=308`, `matchReduce.miss=1021`, and
> `opaqueFallback=2946`. This is profiling/setup evidence only; Bank-00
> is still final `CabolBlaster.Theorems` proof-search work, not closed
> and not a generated `Optimize` blocker. A follow-up scratch in
> `/tmp/cabol-bank00-structural-full-20260717/bank-00-core-invariant.blaster`
> converted the field/redeemer/signatory trace into a real
> `TheoremsBank00FieldBlaster` proof; it produced no `.olean` under a
> 420s cap and the log stopped after `Prepared`. A generated-project
> runner probe that instantiated concrete nonempty op-2 list binders
> before calling `cabolContinueValueSuccess` compiled patched
> `OptimizeApp`/`Basic`, but the matching field proof again produced no
> `.olean` under 420s and the field `only-optimize` trace exited 124
> after 240s. Do not productize the Bank-00 field/signatory split or the
> instantiated-cons op-2 shortcut as closure; the next helper still needs
> to consume the exact output/data/value continuation below the residual.
> A later scratch in
> `/private/tmp/cabol-bank00-byte-eqmap-probe-20260717/bank-00-core-invariant.blaster`
> added `ByteString` equalities to Blaster's hypothesis equality map.
> Patched `Blaster.Optimize.Hypotheses` and downstream optimizer modules
> compiled, and the replay rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but
> `CabolBlaster.TheoremsBank00FieldBlaster` timed out under the 420s cap
> with no `.olean`
> (`/private/tmp/cabol-bank00-byte-eqmap-field-blaster-20260717.log`).
> Do not promote this as Bank-00 closure; the next useful hook is still
> the exact output/data/value continuation below the residual, or a
> deeper signed-owner/signatory relation that reaches it.
> A 2026-07-18 same-workdir prop-unfold trace,
> `CabolBlaster.TheoremsBank00PropUnfoldTrace20260718`, builds and
> sharpens the boundary to two
> `isSuccessful (cabolDataCaseState ...)` goals, each containing
> `cabolRunDataListOpResidual 9762`, concrete `dbi_12` three-output
> environment references, eight `UnMapData` sites, six `EqualsInteger`
> sites, and two `LessThanEqualsInteger` sites
> (`/tmp/cabol-bank00-prop-unfold-trace-20260718.log`, 6,924 lines).
> The matching scratch `only-optimize` trace copy timed out under a 300s
> shell cap after prep-CEK `Prepared`, with no `.olean` and no trace
> artifact (`/tmp/cabol-bank00-prop-onlyopt-trace-20260718.log`,
> `exit=124`). Keep Bank-00 on a branch-local concrete output/value CEK
> helper below the data-case/list residual, not another broad
> theorem-level optimizer trace.
> A deeper same-workdir trace,
> `CabolBlaster.TheoremsBank00ResidualUnfoldTrace20260718`, explicitly
> unfolds both `cabolDataCaseState` and the irreducible
> `cabolRunDataListOpResidual`; it builds in 4.0s and lowers the boundary
> to two `isSuccessful` goals with zero direct residual terms, four
> `cabolContinueValue 9762` occurrences, six `UnMapData` sites, two
> `EqualsInteger` sites, ten `HeadList`, ten `TailList`, ten `NullList`,
> thirty-eight `dbi_12` references, and thirteen
> `txInfoSignatoriesToListData` references
> (`/tmp/cabol-bank00-residual-unfold-trace-20260718.log`, 8,066
> lines). The matching real proof copy,
> `CabolBlaster.TheoremsBank00ResidualUnfoldBlaster20260718`, timed out
> under a 420s cap after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-residual-unfold-blaster-420-20260718.log`,
> `exit=124`). Treat this as the current lower Bank-00 boundary: the
> next helper should consume the signatory op-2 false branch into the
> concrete output/value CEK continuation, not merely unfold the residual.
> A final same-workdir signatory-simp trace,
> `CabolBlaster.TheoremsBank00ResidualSimpTrace20260718`, reruns the
> post-residual simplifier on
> `CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData`; it builds
> in 1.0s and lowers the goal again to two direct
> `isSuccessful (cabolContinueValue 9762 ... Bool false)` goals with
> zero direct residual, `runSteps`, or `State.Return` terms, two
> `cabolContinueValue` occurrences, eight `UnMapData` sites, six
> `EqualsInteger` sites, two `LessThanEqualsInteger` sites, eight each
> of `HeadList` / `TailList` / `NullList`, thirty-six `dbi_12`
> references, and nine remaining `txInfoSignatoriesToListData`
> references inside the captured CEK environment
> (`/tmp/cabol-bank00-residual-simp-trace-20260718.log`, 4,792 lines).
> The matching proof copy,
> `CabolBlaster.TheoremsBank00ResidualSimpBlaster20260718`, still timed
> out under 420s after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-residual-simp-blaster-420-20260718.log`,
> `exit=124`). Treat this as the current lowest Bank-00 boundary: the
> next helper must consume the direct `cabolContinueValue` output/value
> CEK frame stack, not the signatory list residual.
> Unfolding `cabolContinueValue` itself in
> `CabolBlaster.TheoremsBank00ContinueUnfoldTrace20260718` also builds in
> 1.0s and converts that wrapper to two direct
> `runSteps default (State.Return ... Bool false) 9762` goals with zero
> direct residual or `cabolContinueValue` terms, eight `UnMapData`, six
> `EqualsInteger`, two `LessThanEqualsInteger`, eight each of
> `HeadList` / `TailList` / `NullList`, and thirty-six `dbi_12`
> references (`/tmp/cabol-bank00-continue-unfold-trace-20260718.log`,
> 4,796 lines). The matching proof copy,
> `CabolBlaster.TheoremsBank00ContinueUnfoldBlaster20260718`, timed out
> under 420s after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-continue-unfold-blaster-420-20260718.log`,
> `exit=124`). Treat this as the current Bank-00 boundary; it now aligns
> with the other open branch-local `State.Return` CEK frame/value-map
> scanners rather than signatory-list residual work.
> A matching direct-boundary `only-optimize` copy,
> `CabolBlaster.TheoremsBank00ContinueOnlyOptimizeTrace20260718`, also
> timed out under a 300s cap after prep-CEK `Prepared`, with no `.olean`
> and no trace artifact
> (`/tmp/cabol-bank00-continue-onlyopt-trace-20260718.log`,
> `exit=124`). Do not spend another Bank-00 slot on full-theorem
> optimizer tracing from this boundary; move to a guarded branch-local
> `State.Return` value-map scanner.
> A follow-up 2026-07-18 runner proof-fastpath patch now covers
> term-level `LessThanEqualsInteger` in `cabolEvalKnownTermValue?` and
> routes proof-mode `cabolEvalTermSuccess` through an equality-map-aware
> integer term wrapper. The manifest-runner regression passes, and a
> fresh current-patch Bank-00 replay in
> `/tmp/cabol-bank00-eqterm-20260718` compiled the patched
> `Blaster.Optimize.Rewriting.OptimizeApp`, rebuilt generated source,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` under the intentional 120s theorem cap. The
> reduced
> `CabolBlaster.TheoremsBank00ContinueUnfoldBlaster20260718` harness in
> that workdir still timed out under 180s after `Prepared`. Treat this
> as reusable proof-fastpath coverage, not Bank-00 closure. A 2026-07-19
> runner patch now adds a guarded symbolic ADA value-of-asset skeleton
> scanner for the generated `HeadList`/`UnMapData`/`UnIData` branch and
> rewrites the recognized amount to `lovelaceOf xs` before the existing
> equality-map normalization. The fresh Bank-00 replay in
> `/tmp/cabol-bank00-symbolic-ada-20260719` compiled patched
> `Blaster.Optimize.Rewriting.OptimizeApp`, rebuilt generated source,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` under the intentional 120s cap. The reduced
> `TheoremsBank00ContinueUnfoldBlaster20260718` harness copied into that
> workdir also timed out under 180s after `Prepared`. Treat this as
> reusable scanner support, not Bank-00 closure. At that checkpoint the
> apparent Bank-00 blocker was deeper branch-local `State.Return`
> value-map/valid-output proof search; this historical classification is
> superseded by the 2026-07-22 strict `Valid` Bank-00 proof.
> A fresh 2026-07-19 current-HEAD Bank-00 replay after the `ownDatum`
> theorem split fix preserved `/tmp/cabol-bank00-fresh-20260719` and
> again rebuilt generated source, patched Blaster dependencies, `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s cap. Scratch traces in
> `/tmp/cabol-bank00-current-prop-unfold-trace-20260719.log`,
> `/tmp/cabol-bank00-current-residual-unfold-trace-20260719.log`, and
> `/tmp/cabol-bank00-current-continue-unfold-trace-20260719.log` lower
> the current boundary to two direct
> `runSteps default (State.Return ... Bool false) 9762` goals with four
> `runSteps` / `State.Return` occurrences, two `UnMapData`, two
> `EqualsInteger`, no `LessThanEqualsInteger`, twelve each of
> `HeadList` / `TailList` / `NullList`, and fourteen
> `txInfoSignatoriesToListData` references. A scratch signer split
> exposes `hSource1` as the expected first-signatory equality, but the
> real proof still timed out under a 240s cap
> (`/tmp/cabol-bank00-signatory-case-blaster-20260719.log`, `exit=124`),
> and signer-list simplification did not move the printed boundary
> (`/tmp/cabol-bank00-signatory-simp-trace3-20260719.log`). Keep Bank-00
> off signer splitting, signer-head rewriting, signer-list simp,
> runSteps-return delegation, and broad equality-map normalization. A
> follow-up scratch in
> `/tmp/cabol-bank00-symbolic-ada-20260719/bank-00-core-invariant.blaster`
> guarded direct runSteps-return continuation success on default
> semantics, fuel `9762`, exact `State.Return`, and the delayed
> `IfThenElse` stack; `OptimizeApp` compiled, but the theorem still timed
> out under 300s after `Spec`, prep-CEK `Prepared`, and `Obligations`.
> The next useful implementation is a deeper branch-local
> output/value-map scanner that proves trace movement on this exact shape
> first.
> A follow-up current-boundary scratch in
> `/tmp/cabol-triage-bank00-current/bank-00-core-invariant.blaster`
> confirms the same two residual `runSteps default (State.Return ...
> Bool false) 9762` goals in
> `/tmp/cabol-bank00-local-continue-unfold-trace-20260719.log`.
> Extra CEK-step unfolding timed out before trace emission
> (`/tmp/cabol-bank00-local-cek-step-trace-20260719.log`), splitting
> `hSource6IndexedOutput` into address/lovelace facts timed out before
> trace emission
> (`/tmp/cabol-bank00-hsource6-split-local-20260719.log`), and broad
> theorem-side `cabolOutputAddressMatches` unfolding rebuilt but did not
> remove the value-map/list-builtin residual markers
> (`/tmp/cabol-bank00-data-output-bridge-trace-20260719.log`). Keep
> Bank-00 off those theorem-side paths; the next useful hook is still a
> guarded branch-local `State.Return` output/value-map scanner with cheap
> trace-movement evidence. A same-day follow-up scratch in
> `/tmp/cabol-bank00-state-headeq2-20260719/bank-00-core-invariant.blaster`
> confirmed the only locally justified fixed fuel decrement for the visible
> delayed-`IfThenElse` `State.Return` frame is the existing outer-selection
> `8`; a guessed `64`-fuel jump and direct success-expression handoff remain
> unsupported and were removed before the clean rerun. A narrow
> equality-map-aware `EqualsData (HeadList _) (HeadList _)` evaluator
> extension, including an `IfThenElse` condition-recursion variant,
> compiled, but direct `CabolBlaster.Optimize` still rebuilt as
> `Undetermined` with no debug-marker hit
> (`/tmp/cabol-bank00-state-headeq2-eq-ite-optimize-240-20260719.log`,
> `exit=0`) and the clean
> `CabolBlaster.TheoremsBank00StateValueMapTrace20260719` run timed out under
> 300s after `Prepared`/`Obligations`
> (`/tmp/cabol-bank00-state-headeq2-eval-only-300-20260719.log`,
> `exit=124`), and a debug-marker rerun timed out under 180s with no
> `[bank00-eval-head-eq]` hit before timeout, including after the
> `IfThenElse` recursion variant
> (`/tmp/cabol-bank00-state-headeq2-eq-ite-debug-180-20260719.log`,
> `exit=124`). Do not productize guessed-fuel `State.Return` jumps or
> evaluator-only head-list equality as Bank-00 closure.
> Fresh Bank-01, Bank-07, and Bank-10
> replays under the same structural mapper profile in
> `/tmp/cabol-bank01-structural-full-20260717`,
> `/tmp/cabol-bank07-structural-full-20260717`, and
> `/tmp/cabol-bank10-structural-full-20260717` rebuilt generated source,
> patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`. Bank-01 remains nonrecursive at
> 86,899 bytes / 1,069 lines / 157 builtins with a 389-line theorem,
> Bank-07 at 142,939 bytes / 1,736 lines / 247 builtins with a 390-line
> theorem, and Bank-10 at 121,957 bytes / 1,487 lines / 203 builtins with
> a 402-line theorem. The generated theorem sources no longer expose the
> prior private mapper `.go` anchors, so keep these cases on final
> theorem/proof-search below the mapper boundary. A same-workdir Bank-01
> trace copy,
> `CabolBlaster.TheoremsStructuralTrace20260717`, built and confirmed the
> current residual no longer contains `txInfoInputsToListData.go`; it now
> exposes concrete `ConstDataList [IsData.toData ...]` CEK values and
> `UnMapData` continuations. A scratch-only generated-Blaster patch that
> normalized CEK `VCon (Data (IsData.toData ...))` and
> `VCon (ConstDataList [...])` through the existing `cabolKnownToData?`
> materializer compiled `Blaster.Optimize.Rewriting.OptimizeApp`, but the
> matching first-branch proof copy,
> `CabolBlaster.TheoremsStructuralConstNormBlaster20260717`, still timed
> out under 240s with no `.olean`. Do not productize that CEK constant-value
> normalizer alone for Bank-01 closure. A follow-up scratch in
> `/private/tmp/cabol-bank01-structural-eval-probe-20260717/bank-01-deposit.blaster`
> built `CabolBlaster.TheoremsStructuralEvalLayerTrace20260717`,
> `CabolBlaster.TheoremsStructuralIfBoundTrace20260717`,
> `CabolBlaster.TheoremsStructuralTryCatchTrace20260717`, and
> `CabolBlaster.TheoremsStructuralExceptPureTrace20260717`. Eval-layer
> simplification selects `IfThenElse false`; `ifBoundOtherwiseError`
> unfolding reaches a concrete list-head boundary; and narrow
> `tryCatchSome` / `PlutusCore.List.headList` plus sequential
> `pure` / `Except.instMonad` / `Except.pure` unfolding reduces the top
> goals further to `runSteps default (State.Return [...])` over the
> serialized first-input `TxInInfo` value. Keep the next Bank-01 pass on
> CEK `State.Return` builtin-frame traversal, not private-worker
> recognition, list-head simplification, or broad builtin unfolding. A
> later fresh Bank-01 replay in
> `/tmp/cabol-bank01-runsteps-return-txinfo-20260717` tried a guarded
> scratch Blaster hook that bridged
> `isSuccessful (runSteps ... (State.Return stack value) fuel)` into the
> existing continuation reducer only for large literal fuel, plus a
> V3 `TxInInfo`-only CEK `IsData.toData` materializer. The generated
> `OptimizeApp` compiled and the run rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, but the full strict theorem replay timed
> out after the 1200s cap with no `Theorems.olean`; a copied
> `only-optimize: 1` diagnostic theorem also timed out after 420s with no
> residual or `.olean`
> (`/tmp/cabol-bank01-runsteps-return-txinfo-onlyopt-20260717.log`). The
> scratch hook was backed out, so Bank-01 remains optimizer-scale work
> below the CEK `State.Return` frame boundary rather than a missing
> TxInInfo materializer or solver-only timeout. A 2026-07-18 fresh
> Bank-01 scratch in
> `/tmp/cabol-bank01-head-20260718/bank-01-deposit.blaster` combined that
> old CEK constant-value normalizer with a continuation-local residual
> retry inside `cabolContinueValueSuccessWhnf?`. Patched
> `OptimizeApp` compiled
> (`/tmp/cabol-bank01-head-cont-retry-optapp2-20260718.log`, `exit=0`)
> and `CabolBlaster.Optimize` built quickly as `Undetermined`
> (`/tmp/cabol-bank01-head-cont-retry-optimize-420-20260718.log`,
> `exit=0`), but `CabolBlaster.Theorems` still timed out under a 900s cap
> after `Spec`, prep-CEK `Prepared`, and `Obligations`
> (`/tmp/cabol-bank01-head-cont-retry-theorems-900-20260718.log`,
> `exit=124`) with no `Theorems.olean`. Do not productize the combined
> normalizer/retry helper as Bank-01 closure. A 2026-07-19 fresh current
> replay in `/tmp/cabol-bank01-current-replay-20260719/bank-01-deposit.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
> manifest remains nonrecursive at 86,899 bytes / 1,069 lines / 157 builtins,
> and the generated theorem source is 456 lines. Same-workdir scratch traces
> refine the lower boundary: a `dsimp`-only copy leaves four direct
> `cabolRunDataListOpResidual` goals, residual unfolding leaves eight
> `cabolContinueValue` goals, and continuation unfolding lowers those to
> eight direct `runSteps default (State.Return ...)` branches with no
> residual/continuation anchors. The matching continuation-unfold proof copy
> timed out under 420s after `Prepared` with no theorem `.olean`. A fresh
> focused replay in
> `/tmp/cabol-bank01-option-cases-20260719/bank-01-deposit.blaster`
> rebuilt generated source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the 1200s Lake cap. No
> `Theorems.olean` was produced, and a separate
> `CabolBlaster.Diagnostics` build in the preserved project succeeded. Keep
> Bank-01 classified as final theorem/proof-search below the CEK
> `State.Return` / value-map traversal boundary, not source Blasterization or
> generated-project prep. A
> post-patch
> `nix develop -c make test-blaster-ctf-09-nix` regression still reports
> `Valid` (`Theorems` 7.9s) with the mapper rewrite active. A fresh
> 2026-07-17 Bank-10 current-run replay in
> `/tmp/cabol-bank10-fresh-20260717` rebuilt the
> generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after a 300s cap. A follow-up raw
> `CabolBlaster.Optimize` instrumentation showed the op-2 input-list
> residual still passes through a projection-chain mapper argument
> (`TxInfo.txInfoInputs (ScriptContext.scriptContextTxInfo _uniq.328)`),
> while theorem-prelude `only-optimize` timed out after 360s and a
> `whnf`-based reducer produced an invalid `_fvar.328`; do not promote
> projection-chain or `whnf` residual normalization as Bank-10 closure.
> A same-day scratch in
> `/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
> proved the op-2 input-list residual is locally reducible:
> `CabolBlaster.TheoremsTxInfoListChangeTrace` unfolds the exact prepared
> prop, keeps only public `V3.Contexts.txInfoInputsToListData`
> simplification, unfolds `cabolRunDataListOpResidual`, and changes the
> stuck goal to `cabolContinueValue 9790 ... (Bool false)`. The matching
> `TheoremsTxInfoListChangeBlaster` proof variant still timed out under a
> 420s cap with no `.olean`, and direct source aggregate equality /
> public TxInfo-list unfold traces did not remove the remaining four
> `UnMapData` continuation sites.
> A follow-up boundary trace in the same scratch workspace built
> `CabolBlaster.TheoremsContinueStep12BoolTrace`: after the op-2
> reduction it unfolds `cabolContinueValue`, takes twelve bounded CEK
> steps, reduces the `IfThenElse false` builtin wrapper, and enters the
> selected delayed native-asset/value-map branch. The resulting goal is a
> `runSteps`/`State.Eval` branch-local continuation with the same four
> `UnMapData` sites still below it. The matching
> `TheoremsContinueStep12BoolBlaster` proof variant timed out under both
> 420s and warmed 600s caps with no `.olean`, so this is a sharper
> negative proof-closure boundary, not a Bank-10 closure.
> Same-day scratch proof-fastpath follow-ups in that workspace ruled out
> two tempting `runSteps` shortcuts: a direct `isSuccessful (runSteps
> ... State.Eval/State.Return ...)` success hook compiled but made
> `TheoremsContinueStep12BoolBlaster` report `Falsified` after 73s
> (`/tmp/cabol-bank10-continue-step12-bool-runsteps-success2-scratch-20260717.log`),
> so it is unsound and must not be promoted; a safer bounded-96 wrapper
> around the existing `cabolReduceRunStepsApp?` reducer produced no
> theorem result or `.olean` under the 180s scratch cap
> (`/tmp/cabol-bank10-continue-step12-bool-runsteps-bounded96-timeout180-20260717.log`).
> A follow-up `TheoremsContinueStep24BoolTrace` scratch in the same
> workspace takes twelve more deterministic CEK steps and exposes the next
> top-level blocker as
> `isSuccessful (match 9774, CekMachine.ifBoundOtherwiseError ... with ...)`,
> while the four `UnMapData` calls remain embedded in the selected
> native-asset/value-map branch. The runner now productizes guarded
> `ifBoundOtherwiseError` direct-call and `.match_1` reducers over concrete
> CEK environments; direct lookup only skips bindings when both names are
> known distinct string literals. The patched throwaway project in
> `/private/tmp/cabol-bank10-ifbound-patch-test` rebuilt patched
> `OptimizeApp` and `Basic`, then rebuilt Bank-10 `Spec`, prep-CEK
> `Prepared`, and `Obligations`, but
> `CabolBlaster.TheoremsContinueStep24BoolBlaster` still timed out at the
> 240s theorem cap
> (`/private/tmp/cabol-bank10-ifbound-step24-blaster-runner-20260717.log`).
> A follow-up matcher-reducer compile check in
> `/private/tmp/cabol-ifbound-match-patch-test` rebuilt patched
> `OptimizeApp` and `Basic`; the copied
> `CabolBlaster.TheoremsContinueStep24BoolOptTrace` then timed out at the
> 240s cap after `Spec`, prep-CEK `Prepared`, and `Obligations`
> (`/private/tmp/cabol-bank10-ifbound-match-step24-opttrace-20260717.log`,
> `exit=124`). Treat this as reusable CEK proof support, not Bank-10
> closure.
> A follow-up state-head composition helper now lets
> `runSteps.match_1` try the existing concrete CEK-state reducers before
> falling back to `whnf`: direct `ifBoundOtherwiseError` calls and CEK
> argument guards can reduce under the matcher state argument without a
> broad `runSteps` success rewrite. A fresh Bank-10 generated-project
> compile in `/tmp/cabol-bank10-statehead-compile-20260717` rebuilt
> patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`; a traced optimize replay in
> `/tmp/cabol-bank10-statehead-opt-20260717` rebuilt
> `CabolBlaster.Optimize` in 1.1s with `Undetermined`. The optimizer
> profile stayed unchanged at `total=153130`, so this is reusable support
> only, not Bank-10 closure or profile progress. Scratch traces in
> `/private/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
> built `CabolBlaster.TheoremsContinueStep24IfBoundTrace`, reducing the
> top-level `ifBoundOtherwiseError` to a direct
> `runSteps default (State.Eval ...) 9766`, and
> `CabolBlaster.TheoremsContinueStep30IfBoundTrace`, which reaches the
> next concrete `ifBoundOtherwiseError` at fuel 9764. Bank-10 is therefore
> walking chained CEK variable lookups and builtin/data projections inside
> the native-asset/value-map continuation, not blocked on a single
> `ifBoundOtherwiseError` split.
> A matching current-stack scratch proof copy
> `CabolBlaster.TheoremsContinueStep30IfBoundBlaster` in
> `/tmp/cabol-bank10-statehead-opt-20260717/bank-10-transfer.blaster`
> still timed out under the 420s shell cap
> (`/tmp/cabol-bank10-statehead-step30-ifbound-blaster-20260717.log`,
> `exit=124`). Do not treat Step30 ifBound simplification as a closure
> bridge.
> A same-day current-head baseline in
> `/tmp/cabol-bank10-direct-continuation-head-20260717/bank-10-transfer.blaster`
> rebuilt generated source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the 420s cap. A follow-up runner patch
> now lets `cabolOptimizeSuccessState?` reduce the state argument under
> `isSuccessful` using the existing guarded `runSteps.match_1` and direct
> `runSteps` reducers before falling back to function unfolding. Fresh
> Bank-10 validation in
> `/tmp/cabol-bank10-success-runsteps-statearg-compile-20260717` rebuilt
> patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`; the matching theorem replay in
> `/tmp/cabol-bank10-success-runsteps-statearg-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out in `CabolBlaster.Theorems` after 420s. Treat this as reusable
> `isSuccessful` state-argument simplification support only; Bank-10
> remains on the branch-local native-asset/value-map continuation bridge.
> A follow-up proof-fastpath patch now beta-reduces selected
> `runSteps.match_1` branches with `headBeta'`, matching the style of the
> other generated match reducers and exposing direct `runSteps` /
> `step` redexes earlier. Fresh Bank-10 validation in
> `/tmp/cabol-bank10-runsteps-match-beta-compile-20260717` rebuilt
> patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`; the theorem replay in
> `/tmp/cabol-bank10-runsteps-match-beta-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out in `CabolBlaster.Theorems` after 420s. The shared CTF
> regression check `nix develop -c make test-blaster-ctf-09-nix` still
> reports `Valid` (`Theorems` 6.5s) under the legacy list-case profile.
> Treat branch beta-reduction as reusable runner simplification support,
> not Bank-10 closure.
> A follow-up runner patch now productizes a bounded direct `runSteps`
> reducer that repeats the existing one-step direct reducer for up to 24
> concrete reductions, plus a narrow term/data bridge for
> `UnMapData (IsData.toData txOut)` by projecting the serialized
> `TxOut` value field as `Data.Map txOutValue`. Fresh Bank-10 compile
> validation in `/tmp/cabol-bank10-bounded-runsteps-compile2-20260717`
> and `/tmp/cabol-bank10-txout-unmap-compile-20260717` rebuilt patched
> `Blaster.Optimize.Rewriting.OptimizeApp` and `Blaster.Optimize.Basic`.
> Matching theorem replays in
> `/tmp/cabol-bank10-bounded-runsteps-theorem-20260717/bank-10-transfer.blaster`
> and
> `/tmp/cabol-bank10-txout-unmap-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out only in `CabolBlaster.Theorems` after 420s. The shared CTF
> regression `nix develop -c make test-blaster-ctf-09-nix` still reports
> `Valid` (`Theorems` 8.4s) under the legacy list-case profile. Keep both
> changes as reusable proof support, not Bank-10 closure; the next
> Bank-10 pass should target the remaining resolved-`TxInInfo` /
> private-worker value handoff, not broad `runSteps` success rewriting or
> `whnf` normalization.
> A follow-up runner patch now also recognizes serialized V3 `TxInInfo`
> values when a concrete `UnConstrData`/second-field chain reaches
> `txInInfoResolved.txOutValue`, projecting that resolved `TxOut` value as
> `Data.Map txOutValue`. Fresh Bank-10 compile validation in
> `/tmp/cabol-bank10-txininfo-valuemap-compile-20260717` rebuilt patched
> `Blaster.Optimize.Rewriting.OptimizeApp` and `Blaster.Optimize.Basic`.
> The matching theorem replay in
> `/tmp/cabol-bank10-txininfo-valuemap-theorem-20260717/bank-10-transfer.blaster`
> rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then still timed out only in `CabolBlaster.Theorems`
> after the 420s cap. The copied Step12 trace rebuilt successfully
> (`/tmp/cabol-bank10-txininfo-valuemap-step12-trace-20260717.log`) and
> still shows the same four selected-branch `UnMapData` applications,
> now behind higher-order `dbi_1 (dbi_2 dbi_n)` terms while nearby proof
> assumptions already expose concrete `Data.Map tokenMap` matches. Keep
> this as reusable proof support only. The next Bank-10 bridge is the
> higher-order private-worker/value-map thunk feeding those `UnMapData`
> sites, not another direct serialized `TxOut`/`TxInInfo` field
> projection.
> A follow-up local probe tried to expose that thunk through guarded
> term-level lambda-argument beta recognition inside the known
> data/list/pair-data recognizers. It compiled first in
> `/tmp/cabol-bank10-lamarg-compile-20260717` and then, after moving the
> helper into the first mutual recognizer group, in
> `/tmp/cabol-bank10-lamarg-mutual-compile-20260717`, both rebuilding
> patched `OptimizeApp`/`Basic`. Fresh theorem replays in
> `/tmp/cabol-bank10-lamarg-theorem-20260717/bank-10-transfer.blaster`
> and
> `/tmp/cabol-bank10-lamarg-mutual-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out only in `CabolBlaster.Theorems` after 420s. A copied Step12
> trace under the first probe
> (`/tmp/cabol-bank10-lamarg-step12-trace-20260717.log`) still showed the
> same four `UnMapData (HeadList (TailList dbi_n))` sites, and
> `CabolBlaster.Optimize` remained `Undetermined`
> (`/tmp/cabol-bank10-lamarg-mutual-optimize-20260717.log`). The beta
> recognizer was not promoted; keep the next attempt on a more direct
> branch-local value-map handoff or a smaller theorem-side bridge.
> Two follow-up local probes are also ruled out and were not promoted.
> A `cabolTermUnMapDataList?` second-field fallback compiled patched
> `OptimizeApp`/`Basic` in
> `/tmp/cabol-bank10-secondfield-compile-20260717`, but the fresh theorem
> replay in
> `/tmp/cabol-bank10-secondfield-theorem-20260717/bank-10-transfer.blaster`
> rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 420s. A source-equality-map amount handoff compiled in
> `/tmp/cabol-bank10-sourceeq-compile-20260717`, but its theorem replay
> in
> `/tmp/cabol-bank10-sourceeq-theorem-20260717/bank-10-transfer.blaster`
> hit the same theorem-phase timeout. The copied Step12 trace rebuilt
> successfully as `/tmp/cabol-bank10-sourceeq-step12-trace-20260717.log`
> and still shows the same four selected-branch `UnMapData` sites at
> lines 2111, 2246, 2315, and 2476, with no `Theorems.olean`. Do not
> spend the next pass on a standalone second-field `UnMapData` fallback
> or source-equality-map amount handoff; the missing bridge remains the
> branch-local higher-order value-map thunk itself.
> A follow-up term-level `UnMapData` evaluator fallback that reused the
> second-field recognizer also compiled but did not close Bank-10. The
> fresh non-reused scratch
> `/tmp/cabol-bank10-term-unmap-bridge-20260717/bank-10-transfer.blaster`
> rebuilt patched `OptimizeApp`, `Prepared`, and `Obligations`.
> `CabolBlaster.TheoremsTermUnMapTrace` built successfully and logged to
> `/tmp/cabol-bank10-term-unmap-trace-20260717.log`, but the same four
> selected-branch `UnMapData` applications remained at lines 2097, 2232,
> 2301, and 2462 under a `runSteps default (State.Eval ...)` goal with
> fuel 9778. The real `CabolBlaster.Theorems` replay timed out under
> 420s (`/tmp/cabol-bank10-term-unmap-theorems-420-20260717.log`) and
> produced no `Theorems.olean`; do not promote or retry this term-eval
> second-field fallback alone.
> A follow-up scratch in
> `/private/tmp/cabol-bank10-headtail-probe-20260717/bank-10-transfer.blaster`
> instrumented the generated proof-fastpath around the `UnMapData`
> evaluator branch, `cabolBoundedValueOfAssetNullListSuccess?`, and the
> op-2 pair-data-list residual reducer. The full theorem replay rebuilt
> through patched optimizer modules, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out under the 300s cap
> (`/private/tmp/cabol-bank10-headtail-probe-theorems-20260717.log`);
> copied Step12 strict-proof and optimize-only variants also timed out
> with no probe lines and no fresh theorem artifact. The head/tail
> bounded-value hook was not reached, so do not productize a standalone
> `HeadList (TailList dbi_n)` / bounded-asset reducer without new trace
> evidence. Bank-10 remains on the branch-local higher-order value-map
> thunk feeding the selected `UnMapData` sites.
> A follow-up instrumentation scratch in
> `/tmp/cabol-bank10-thunk-probe-20260717/bank-10-transfer.blaster`
> added probe logging to the HeadList known-data recognizer, term-level
> `UnMapData` pair-list recognizer, second-field value-map recognizer,
> and `cabolEvalKnownTermValue?` `UnMapData` branch. The manual
> `CabolBlaster.TheoremsTermUnMapTrace` module rebuilt successfully but
> emitted no probe lines because it uses explicit theorem unfolding and
> `trace_state`, not Blaster optimizer traversal. The instrumented
> `CabolBlaster.TheoremsContinueStep12BoolBlaster` proof copy reached
> prep-CEK `Prepared` and then timed out under a 240s cap
> (`/tmp/cabol-bank10-thunk-probe-step12-blaster-240-20260717.log`,
> `exit=124`) with no probe lines and no `.olean`. The existing
> term-level recognizers are not reached by proof search at this boundary;
> the next Bank-10 bridge should expose or materialize the higher-order
> value-map thunk earlier than the current `UnMapData` helper layer.
> A fresh current-run scratch in
> `/tmp/cabol-bank10-current-materializer-20260717/bank-10-transfer.blaster`
> rebuilt generated source, the current proof-fastpath dependency stack,
> `Spec`, prep-CEK `Prepared`, and `Obligations`. A throwaway generated
> Blaster patch made pure `cabolLookupVar?` use the same string-name
> fallback as `cabolLookupVarState?` and added a probe at
> `cabolTermUnMapDataList?`. The copied
> `CabolBlaster.TheoremsContinueStep12BoolBlaster` proof still timed out
> under a 240s cap after `Prepared` / `Obligations`, emitted no probe
> lines, and produced no `.olean`
> (`/tmp/cabol-bank10-current-materializer-step12-240-20260717.log`).
> A current Step42 trace in the same workspace built successfully
> (`/tmp/cabol-bank10-current-materializer-step42-trace-20260717.log`,
> `exit=0`): it has zero `UnMapData` anchors and one `isSuccessful` goal,
> now headed by `match 9758, CekMachine.ifBoundOtherwiseError ... "dbi_1"
> with ...` over the concrete input-list environment. The matching
> `CabolBlaster.TheoremsContinueStep42IfBoundBlaster` proof copy timed
> out under a 240s cap with no `.olean`
> (`/tmp/cabol-bank10-current-materializer-step42-blaster-240-20260717.log`).
> A follow-up `CabolBlaster.TheoremsContinueStep54IfBoundTrace` built
> successfully (`/tmp/cabol-bank10-current-materializer-step54-trace-20260717.log`,
> `exit=0`) and reduced the fuel to `9746`, still with zero `UnMapData`
> anchors and one `isSuccessful` goal headed by
> `ifBoundOtherwiseError` over the `SndPair (UnConstrData (HeadList ...))`
> projection. A scratch state-lookup fallback in
> `cabolLookupVarState?` rebuilt the same Step54 trace but did not move
> the boundary, so it should not be promoted. A corrected Step66 trace
> with an explicit `simp [CekMachine.ifBoundOtherwiseError]` before the
> next twelve CEK unfolds also built successfully
> (`/tmp/cabol-bank10-current-materializer-step66-ifbound-simp-trace-20260717.log`,
> `exit=0`), reducing the fuel to `9735` and exposing a deeper builtin
> continuation stack ending in `EqualsData` plus a
> `LeftApplicationToTerm (Var "dbi_8")` frame. The matching
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` proof copy
> timed out under a 240s cap with no `.olean`
> (`/tmp/cabol-bank10-current-materializer-step66-ifbound-simp-blaster-240-20260717.log`,
> `exit=124`). Do not promote the pure lookup fallback or term-level
> materializer as Bank-10 closure; the sharper current boundary is
> repeated `ifBoundOtherwiseError` / `runSteps.match_1` reduction through
> the builtin-frame continuation below Step42. A scratch generated-Blaster
> follow-up in the same workspace added a state-preserving bounded reducer
> that composes `runSteps.match_1`, direct `runSteps`, and
> `ifBoundOtherwiseError` state-head reductions, first with the existing
> 24-step bound and then with a 48-step bound. Both versions compiled
> patched `OptimizeApp`/`Basic` and rebuilt `Spec`, prep-CEK `Prepared`,
> and `Obligations`, but the Step66 proof copy still timed out under the
> 240s cap with no `.olean`
> (`/tmp/cabol-bank10-step66-bounded-match-blaster-240-20260717.log` and
> `/tmp/cabol-bank10-step66-bounded48-match-blaster-240-20260717.log`,
> both `exit=124`). Do not productize that generic bounded-loop helper as
> the next Bank-10 fix without stronger trace evidence; target a more
> specific builtin-frame continuation bridge below `EqualsData` /
> `LeftApplicationToTerm (Var "dbi_8")`.
> A later read-only sidecar identified a narrower branch-local helper for
> `UnMapData (HeadList (TailList x))`, wired only through
> `cabolBoundedValueOfAssetElse?` and guarded by `Data.Map` recognition of
> the concrete second field. A scratch generated-Blaster patch in
> `/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
> compiled patched `Blaster.Optimize.Rewriting.OptimizeApp`
> (`/tmp/cabol-bank10-valuemap-branchlocal-optapp2-20260717.log`,
> `exit=0`), but the matching
> `CabolBlaster.TheoremsContinueStep12BoolBlaster` replay still timed out
> under 360s after `Prepared` / `Obligations`
> (`/tmp/cabol-bank10-valuemap-branchlocal-step12-blaster-360-20260717.log`,
> `exit=124`) with no `.olean`. Do not productize that branch-local
> value-map thunk helper as Bank-10 closure; the actionable boundary
> remains the deeper builtin-frame continuation below Step42/Step66.
> Two follow-up generated-only Step66 probes in the same current-run
> workspace also failed to close that boundary. A direct
> `ifBoundOtherwiseError` success-state reducer compiled
> (`/tmp/cabol-bank10-step66-direct-ifbound-opt-20260717.log`,
> `exit=0`), but
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` still timed
> out under 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-direct-ifbound-blaster-300-20260717.log`,
> `exit=124`). A narrower `Data` equality-map / `EqualsData` operand
> rewrite also compiled
> (`/tmp/cabol-bank10-step66-dataeq-opt-20260717.log`, `exit=0`), but
> the same Step66 proof copy timed out under 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-dataeq-blaster-300-20260717.log`,
> `exit=124`). Treat both as negative Step66 evidence, not productizable
> closure. A follow-up generated-only `cabolWhnfDispatchValue` probe in
> `/tmp/cabol-bank10-step66-return-bridge-20260717/bank-10-transfer.blaster`
> normalized `VCon (Const.Data (IsData.toData ...))` through
> `cabolKnownToData?`. The patched optimizer rebuilt
> (`/tmp/cabol-bank10-step66-return-bridge-opt-20260717.log`, `exit=0`),
> but `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` still timed
> out under 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-return-bridge-blaster-300-20260717.log`,
> `exit=124`). The successful trace target kept the same
> `ifBoundOtherwiseError` stack ending below `HeadList` / `TailList`,
> `EqualsData`, and `LeftApplicationToTerm (Var "dbi_8")`, so do not
> productize value-dispatch `KnownToData` normalization without a new
> trace that changes that boundary.
> A later throwaway CABOL compiler-profile experiment in
> `/tmp/cabol-bank10-inline-bounded-20260717/bank-10-transfer.blaster`
> disabled the repeated bounded-asset lookup sharing that normally emits
> `voab_lookup_fn`. The regenerated Bank-10 project built generated
> source, patched dependencies, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize`; the source-level theorem
> obligation was fully open-coded for bounded value scans and no longer
> contained `voab_lookup_fn` / `voab_lookup_pairs`. The full
> `CabolBlaster.Theorems` replay still timed out after the configured
> 1200s cap with no `Theorems.olean`, so the temporary compiler knob was
> backed out and should not be productized as a Bank-10 Make profile.
> This rules out repeated bounded-lookup sharing as the sole Bank-10
> blocker; keep the next pass below the selected native-asset/value-map
> continuation.
> A 2026-07-18 Bank-10 follow-up in
> `/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` extended
> the theorem-local Step66 trace by twelve more explicit CEK reductions.
> `CabolBlaster.TheoremsContinueStep78IfBoundSimpTrace` built under the
> 240s cap and moved the boundary to a concrete
> `PlutusCore.UPLC.BuiltinFunctions.List.headList` match over the
> serialized three-input `ConstDataList` at fuel 9734, with the same
> downstream `State.Return` builtin-frame stack still containing
> `UnConstrData`, `SndPair`, `TailList`, `HeadList`, `EqualsData`, and
> `LeftApplicationToTerm (Var "dbi_8")`. A scratch reducer for concrete
> `BuiltinFunctions.List.headList` / `tailList` helper applications
> compiled patched `Blaster.Optimize.Rewriting.OptimizeApp`
> (`/tmp/cabol-bank10-step78-listhelper-optapp2-20260718.log`,
> `exit=0`), but the matching
> `CabolBlaster.TheoremsContinueStep78IfBoundSimpBlaster` replay timed
> out under 300s after prep-CEK `Prepared`
> (`/tmp/cabol-bank10-step78-listhelper-blaster-300-20260718.log`,
> `exit=124`) with no `.olean`. The wrapper reducer is now productized
> as reusable runner support for known `headList` / `tailList` /
> `nullList` wrapper applications and proof-smoked separately on CTF-01;
> a fresh current-stack Bank-10 `CabolBlaster.Optimize` replay builds,
> but warmed `CabolBlaster.Theorems` still exits 124 after the 1200s cap
> with no `Theorems.olean`. This is not Bank-10 closure; the next useful
> bridge is still
> branch-local `State.Return` builtin-frame/value-map traversal after the
> concrete input-list head, not another broad CEK reducer.
> A 2026-07-17 Bank-01 side probe then used the same theorem-local
> TxInfo-list residual classifier. In the preserved
> `/tmp/cabol-bank01-current-20260716b/bank-01-deposit.blaster`
> workspace, `CabolBlaster.TheoremsTxInfoListChangeTrace` and the worker
> named follow-up `TheoremsTxInfoListChangeTrace3` both built and reduced
> the three final op-2 `cabolRunDataListOpResidual 9789` branches to
> `cabolContinueValue 9789 ... (Bool false)` under the concrete
> `txInfoInputsToListData.go` worker. The matching proof copy timed out
> under 420s in that workspace, and the same copy was rerun in a fresh
> current-stack workspace
> `/tmp/cabol-bank01-statehead-compile-20260717/bank-01-deposit.blaster`
> after rebuilding patched `OptimizeApp` and `Basic`; it rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` under the 420s cap
> (`/tmp/cabol-bank01-statehead-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). Keep Bank-01 on a deeper TxInfo-list worker / CEK
> continuation bridge, not another theorem-local op-2 unfold.
> A follow-up runner patch now exposes a guarded
> `cabolContinueValueSuccess?` reducer and lets `cabolSuccessState?`
> reduce direct `isSuccessful (cabolContinueValue ...)` states only when
> an existing CEK continuation step is known to make progress. This avoids
> recursive fallback on unknown stacks and reuses the existing
> frame-by-frame CEK success interpreter. A fresh Bank-01 compile replay
> in `/tmp/cabol-bank01-continuevalue-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`; the copied
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` proof rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then still timed out in
> the theorem module under the 420s shell cap
> (`/tmp/cabol-bank01-continuevalue-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). Treat direct `cabolContinueValue` success reduction as
> reusable CEK support, not Bank-01 closure.
> A follow-up runner patch teaches `cabolTermKnownData?` to resolve
> term-level `MapData` applications when the pair-data list argument is
> already known, complementing the existing value-level
> `cabolEvalBuiltinSuccess?` `MapData` handling. Fresh Bank-01 generated
> project validation in
> `/tmp/cabol-bank01-term-mapdata-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`, but the copied
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` proof again rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out under
> the 420s theorem cap with no theorem `.olean`
> (`/tmp/cabol-bank01-term-mapdata-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). Treat term-level `MapData` recognition as reusable proof
> support, not Bank-01 closure.
> A generator-side follow-up adds `@[simp]` nil/cons lemmas for V3
> `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData` to
> `CabolBlaster.Spec`, matching the existing V1 signatory and V2 output
> list-data helpers. Fresh Bank-01 `Spec` validation in
> `/tmp/cabol-bank01-v3-input-list-spec-20260717/bank-01-deposit.blaster`
> built `CabolBlaster.Spec` and generated
> `cabolTxInfoInputsToListData_nil` / `cabolTxInfoInputsToListData_cons`.
> A fresh prep-CEK theorem replay in
> `/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`
> rebuilt patched `Spec`, prep-CEK `Prepared`, and `Obligations`; the
> runner then timed out in `CabolBlaster.Theorems` after 420s with no
> `Theorems.olean`. Treat the public V3 input-list simp lemmas as proof
> surface cleanup only; Bank-01 still needs a deeper private
> `txInfoInputsToListData.go` / CEK continuation bridge.
> A follow-up runner patch productizes two narrower CEK proof-shape
> reducers: direct `runSteps` now normalizes transparent state-head
> applications such as `ifArgV` / `ifArgQ` / `ifBound` before consuming
> fuel, and direct `cabolContinueValue` success extraction now exposes one
> WHNF stack/frame/value boundary before reusing the existing
> frame-by-frame CEK continuation interpreter. Fresh Bank-01 generated
> project validation in
> `/tmp/cabol-bank01-continuation-whnf-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp` and
> `Blaster.Optimize.Basic`; a fresh theorem replay in
> `/tmp/cabol-bank01-continuation-whnf-theorem-20260717/bank-01-deposit.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Theorems` after 420s with no `Theorems.olean`. Treat
> these reducers as reusable CEK simplification support, not Bank-01
> closure. A local-only follow-up tested a binder-free nonempty op-2
> shortcut: when `cabolKnownMappedDataListEmpty?` proves a data-list
> argument nonempty, it returned the `Bool false` continuation directly
> only if the reduced `consProp` no longer had loose head/tail binders.
> The patch compiled `OptimizeApp`/`Basic`, and the fresh
> `/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster` replay
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, but
> `CabolBlaster.Theorems` still timed out after 420s with no
> `Theorems.olean`; the generated theorem was byte-identical to the
> continuation-WHNF baseline. The patch was backed out. Do not retry this
> binder-free cons-branch shortcut as Bank-01 closure without new trace
> evidence.
> Two scratch-only Bank-01 traces are also ruled out. A copied
> full-theorem `only-optimize: 1` trace in
> `/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster` timed out
> under 180s while replaying only through `Prepared`, with no `.olean`
> artifact
> (`/tmp/cabol-bank01-consprop-onlyopt-trace-20260717.log`). A
> continuation-argument trace in
> `/private/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`
> built successfully as
> `CabolBlaster.TheoremsTxInfoContinueArgTrace20260717` after unfolding
> `runSteps`, `step`, `ifArgVOtherwiseError`, and `evalBuiltin`, but still
> leaves three top-level `isSuccessful` goals under the private
> `txInfoInputsToListData.go` worker plus twelve `UnMapData` continuation
> anchors; `ifArgQOtherwiseError` was unused. Do not spend the next
> Bank-01 pass on full-theorem `only-optimize` tracing or bare `ifArgV` /
> `ifArgQ` / `evalBuiltin` unfolding; target an isolated post-worker
> continuation branch or a proved worker-to-concrete-list bridge.
> A same-workspace public-list rewrite trace
> `CabolBlaster.TheoremsTxInfoPublicListTrace20260717` built
> successfully, but the public V3 `txInfoInputsToListData` nil/cons simp
> lemmas were unused and the trace still had the same three
> private-worker-headed goals plus twelve `UnMapData` anchors. A
> first-branch-only Blaster scratch
> `CabolBlaster.TheoremsTxInfoFirstBranchBlaster20260717` timed out under
> a 240s shell cap with no `.olean`; the log only reached `Prepared`
> replay. Public-list simp rewriting and branch splitting alone are not
> Bank-01 closure paths.
> Do not retry broad `runSteps` success rewriting as the Bank-10 bridge.
> Keep Bank-10 classified as strict theorem/proof closure over the
> post-nullness bounded native-asset/value-map continuation, not as
> missing source Blasterization or op-2 list-nullness normalization.
> A 2026-07-17 worktree audit found no committed Blaster worktree or
> branch ahead of this one; the clean sibling
> `/Users/angerman/Projects/zw3rk/cabol-blaster-master` is `master`
> behind this branch (`audit/2026-06-17-findings..master` has no
> commits), and the dirty
> `/Users/angerman/Projects/zw3rk/cabol-midnight-zkir` sibling has no
> runner, CEK patch, Makefile, manifest, or Bank-10 proof changes to
> port.
> Current 2026-07-17 splits:
> CTF-06/07/09 are profile-sensitive theorem/proof-search cases. Restoring
> singleton output-tail splitting, scratch reversions of
> `runSteps.match_1` conditional distribution, and TxInfo residual-state
> normalization changes were not standalone CTF closure paths; the
> supported mitigation is the opt-in legacy list-case prep profile.
>
> Current bank 2026-07-17 splits:
> Bank-00 is theorem/SMT proof-search over a lowered output/value CEK
> tail after signer-membership and initial data/integer reductions; a
> fresh non-reused optimize replay confirms `Spec`, prep-CEK
> `Prepared`, `Obligations`, and `CabolBlaster.Optimize` build, while
> fresh trace/proof probes show signer/redeemer splitting reaches the
> lower post-signature residual, an output-continuation trace reaches
> the concrete `dbi_12` output-list scan, and runner proof-fastpath
> follow-ups now concretize known TxOut/V3 TxInInfo data-list heads and
> add guarded CEK success-state stepping for value-argument application,
> lambdas, variables, force/delay, list/pair/data/integer builtins, CEK
> `AddInteger` / `SubtractInteger` / `UnIData` builtin results, and a
> pure signatory-list mapper normalizer for op-2 data-list residuals. A
> fresh combined Bank-00 replay still rebuilds `Spec`, prep-CEK
> `Prepared`, `Obligations`, and `CabolBlaster.Optimize`, then times out
> only in `CabolBlaster.Theorems` after the full 1200s cap. The unfolded
> prop trace still leaves two `cabolRunDataListOpResidual 9762` branches
> over the unsplit `txInfoSignatoriesToListData.go` path, while the
> copied signatory-split theorem with the combined runner support still
> times out under 600s. A fresh `/tmp/cabol-bank00-output-tail-next`
> focused gate with the current Bank-10 mapped-list emptiness support
> again rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after 1200s. Current traces
> confirm two residual signatory op-2 branches: the unsplit trace leaves
> `txInfoSignatoriesToListData.go txInfoSignatories`, and an explicit
> signer split leaves `txInfoSignatoriesToListData.go (head :: tail)`.
> A scratch op-2 `whnf` normalization hook in generated Blaster compiled
> but did not change the trace shape, and the corresponding
> signatory-split proof still timed out under 600s. The next helper must
> bridge the concrete output/data/value builtin chain or a materially
> deeper signatory/output semantic relation rather than more source-fact
> plumbing, shallow signatory normalization, local worker `whnf`, or
> redeemer-field splitting; a current 2026-07-09 redeemer-split scratch
> normalized the Bank-00 field facts but still left the same two
> signatory op-2 residual anchors and timed out under a 600s proof cap;
> a 2026-07-16 targeted CEK environment data-list reducer experiment
> compiled and rebuilt `CabolBlaster.Optimize`, but left the generated
> Bank-00 theorem/optimize source and optimize artifact hashes
> (`o=3810212627554451815`, `i=2741866805773572017`,
> `c=17102260194789272335`) unchanged versus the pre-patch replay, and
> warmed `CabolBlaster.Theorems` still timed out after 600s; a later
> clean Bank-00 legacy-list replay in
> `/tmp/cabol-bank00-legacy-list-20260716` rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, but `CabolBlaster.Theorems` reported
> `Falsified` after 288s, so the legacy list-case profile remains
> CTF-only; a fresh prep-CEK Bank-00 scratch in
> `/tmp/cabol-bank00-validoutputs-clean-20260716` preserved
> `hValidContext18 : cabolValidOutputs ctx` through the generated output
> split and added it to output simplification, but the warmed theorem
> still exited 124 after the full 1200s cap, so aggregate valid-output
> preservation is only proof-shape evidence, not closure;
> fresh 2026-07-15 current-run Bank-01 and Bank-04 optimize replays in
> `/private/tmp/cabol-bank01-current-run-20260715b/bank-01-deposit.blaster`
> and
> `/private/tmp/cabol-bank04-current-run-20260715b/bank-04-lifecycle.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in generated `CabolBlaster.Optimize` after 300s. Bank-01 reached
> `progress@35159000` for the current nonrecursive 86,899-byte /
> 1,069-line / 157-builtin profile, with app traversal led by
> `CekMachine.step.match_3` (825), `evaluateBuiltinFunction.match_1`
> (242), `ifBoundOtherwiseError` (234), `runSteps` (187), and
> `runSteps.match_1` (167). Bank-04 reached `progress@25204000` for the
> current nonrecursive 126,806-byte / 1,547-line / 220-builtin profile,
> with app traversal led by `CekMachine.step.match_3` (627),
> `ifBoundOtherwiseError` (182), `evaluateBuiltinFunction.match_1` (165),
> `runSteps.match_1` (143), and `runSteps` (127). Both are now classified
> as CEK optimizer/proof-shape scale at that checkpoint, not missing
> source-level Blasterization or malformed theorem generation. A fresh
> 2026-07-16 strict Bank-04 replay in
> `/tmp/cabol-bank04-e28fff39/bank-04-lifecycle.blaster` under the
> current runner stack rebuilt patched Blaster dependencies, `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. No
> `Theorems.olean` was produced; `Spec`, `Prepared`, and `Obligations`
> `.olean` artifacts are present. Treat this as current strict-gate
> theorem/proof-search evidence for Bank-04, not proof closure and not a
> replacement for the older traced `CabolBlaster.Optimize` diagnostic. A
> 2026-07-17 scratch trace in the same workspace built
> `CabolBlaster.TheoremsCurrentTrace` and
> `CabolBlaster.TheoremsCurrentTraceSimp`; the final `simp` only removed
> the `have x := ctx` wrapper and left six direct `isSuccessful` goals.
> The matching `CabolBlaster.TheoremsCurrentSimpProof` copy still hit the
> 300s shell cap after prep-CEK `Prepared`, with no theorem artifact, so
> final-goal wrapper cleanup is trace hygiene rather than Bank-04
> closure. A fresh 2026-07-16 Bank-05 current-stack trace replay in
> `/tmp/cabol-bank05-current-20260716` now builds
> `CabolBlaster.Optimize` with `Optimize.olean` present and a final
> optimizer profile of `total=148505`; a warmed 1200s
> `CabolBlaster.Theorems` replay still times out with no
> `Theorems.olean`, so Bank-05 is also final theorem/proof-search work
> under the current runner rather than generated-optimizer build work. A
> 2026-07-17 scratch proof copy of the existing Bank-05 `simp_all` trace
> prelude (`CabolBlaster.TheoremsBank05SimpAllProof`) also timed out
> under a 300s shell cap after replaying `Prepared`, while the admitted
> `simp`/`simp_all` traces both remain at six `match
> applied_bank_05_misconfiguration_fake_config_defect.prop ...` goals.
> Do not promote final `simp`/`simp_all` pre-normalization as a Bank-05
> closure path. A follow-up same-workspace Bank-05 redeemer-field split
> trace (`CabolBlaster.TheoremsBank05RedeemerTrace`) built in the
> preserved current-stack workspace and materialized the five declared
> redeemer fields plus normalized indexed datum/lovelace facts, but the
> matching `CabolBlaster.TheoremsBank05RedeemerProof` copy with the real
> `blaster (timeout: 10)` tail exited 124 under a 420s cap and produced
> no proof `.olean`. Do not productize redeemer-field splitting alone as
> Bank-05 closure; the remaining work is still a smaller final theorem
> bridge below the residual. A 2026-07-18 corrected `.prop` trace in the
> structural-mapper workspace
> `/tmp/cabol-bank05-structural-full-20260717/bank-05-misconfiguration.blaster`
> builds `CabolBlaster.TheoremsBank05PropTrace20260718` and moves the
> six goals below the old `match applied_bank_05...prop` layer: there are
> no `cabolRunDataListOpResidual`, `cabolContinueValue`, or private
> `txInfoInputsToListData.go` anchors, and the remaining shape is six
> direct `runSteps default (State.Return ...) 9789` goals with 18
> `UnMapData` sites. The matching
> `CabolBlaster.TheoremsBank05PropBlaster20260718` proof copy timed out
> under a 420s shell cap after replaying `Prepared`, with no
> `.olean`; a theorem-local CEK `runSteps`/`step` unfold trace
> (`TheoremsBank05RunStepsTrace20260718`) also builds but remains in the
> same six `State.Return` goal class. A follow-up scratch expression
> inspector, `CabolBlaster.TheoremsBank05ExprInspect20260718`, shows
> the printed raw match elaborates to an `mdata`-wrapped application
> headed by `PlutusCore.UPLC.Utils.fromHaltState.match_1`, not
> `State.casesOn` or `State.rec`
> (`/tmp/cabol-bank05-expr-inspect6-20260718.log`). A sound generated
> Blaster helper that recognized exact `fromHaltState.match_1`
> `Halt => True` / `other => False` branches compiled, but the matching
> full-theorem `only-optimize` diagnostic still exited 124 under a 300s
> cap with no `.olean`
> (`/tmp/cabol-bank05-fromhalt-hook-onlyopt-300-20260718.log`). Unsound
> `return True` and explicit hit-probe variants likewise timed out under
> 180s/120s without closing or raising the hook diagnostic
> (`/tmp/cabol-bank05-fromhalt-trueprobe-onlyopt-180-20260718.log`,
> `/tmp/cabol-bank05-fromhalt-hitprobe-onlyopt-120-20260718.log`), so do
> not productize a raw `fromHaltState` matcher reducer as Bank-05
> closure; the optimizer times out before that goal-app hook is reached.
> A 2026-07-19 theorem-local source-output split in the same structural
> workspace added `hSource11IndexedAddress` and
> `hSource11IndexedLovelace` after redeemer-field normalization and built
> `CabolBlaster.TheoremsBank05RunStepsTrace20260718`; the trace in
> `/tmp/cabol-bank05-outputfact-runsteps-trace-20260719.log` stayed
> unchanged at six `runSteps default (State.Return ...) 9789` goals, 18
> `UnMapData`, 138 `EqualsData`, 42 `EqualsInteger`, and 24 each of
> `HeadList`/`TailList`/`NullList`, with no `cabolContinueValue` or
> `cabolRunDataListOpResidual` anchors. Do not spend the next Bank-05 pass
> on theorem-side attacker-output fact splitting.
> Keep Bank-05 on a branch-local raw `runSteps` / `State.Return`
> value-map continuation or optimizer-reachability helper, not another
> source Blasterization, mapper, final `simp`, redeemer split, or
> `State.casesOn` / `fromHaltState` raw-match pass. A
> scratch
> `ifBoundOtherwiseError.match_1` / direct-app reducer compiled in the
> Bank-01 workspace, but direct `CabolBlaster.Optimize` still timed out
> after 300s with no `Optimize.olean`; the narrow matcher count dropped,
> but `step.match_3`, builtin evaluation, direct `ifBoundOtherwiseError`,
> and `runSteps.match_1` still dominated. Do not promote that reducer
> alone. A follow-up guarded CEK `runSteps` one-step reducer was
> productized in the Blaster manifest runner instead. A fresh non-reused
> Bank-01 replay in
> `/private/tmp/cabol-bank01-runsteps-runner-20260715/bank-01-deposit.blaster`
> compiled patched `OptimizeApp` / `Basic`, rebuilt `Spec`, prep-CEK
> `Prepared`, `Obligations`, and built `CabolBlaster.Optimize` in 173s
> under the 300s target cap with the expected `Undetermined` diagnostic.
> The finish profile was `total=22240992`, `funProp.calls=1571354`,
> `opaqueFallback=630573`, `structCache.store=346142`; app traversal was
> led by `evaluateBuiltinFunction.match_1` (342), `runSteps` (272),
> `step.match_3` (208), and `runSteps.match_1` (198). Bank-01 therefore
> moves past the generated `Optimize` blocker under the productized
> runner, but remains strict proof-open until `CabolBlaster.Theorems`
> closes; this is reusable CEK optimizer support, not source-level
> Blasterization work. 2026-07-16 Bank-01 runner follow-ups then added
> safe fresh/full-arity environment-bound builtin recognition, residual
> list-op success bridges, `Term.Error` CEK handling, symbolic
> `IfThenElse` state branching, Nat `OfNat.ofNat` fuel recognition, a
> terminal `Basic` retry for `cabolReduceRunStepsApp?`, and a guarded
> final-eta `FstPair` / `SndPair` `PairData` CEK projection shortcut.
> Fresh non-reused replays through
> `/tmp/cabol-bank01-pair-20260716/bank-01-deposit.blaster` compiled
> patched `OptimizeApp` / `Basic`, rebuilt `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> the 300s cap. No `Theorems.olean` was produced. The final current
> reducer state moved to `CekMachine.step.match_3` over
> `State.Return(... RightApplicationOfValue(VBuiltin UnIData,args=0),
> value=VCon(Const.Data))`; this is reusable CEK proof support and
> shape evidence, not Bank-01 closure. Later 2026-07-16 Bank-01
> matcher-runner replays first added direct `step.match_3` and
> `runSteps.match_1` WHNF-backed reducers to the generated Blaster patch
> stack, then added CEK builtin-tail dispatch normalization for observed
> builtin eta payloads and the generated `ifArgV/ifArgQOtherwiseError`
> guards. The final fresh non-reused replay in
> `/tmp/cabol-bank01-argmatch-20260716/bank-01-deposit.blaster` rebuilt
> patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then still timed out only in `CabolBlaster.Theorems`
> after 300s. No `Theorems.olean` was produced, and there was no
> `cabol-reduce-match.log` in the final replay. The profile reached
> `progress@31274000`; app traversal had 2,508 samples, with remaining
> pressure in builtin evaluation/list-pair matcher churn and deep
> `runSteps`, not the earlier generic `step.match_3` reduce-match trace.
> Treat this as reusable theorem-side CEK builtin-tail compaction, not
> proof closure. A later fresh 2026-07-16 current-stack Bank-01 replay in
> `/tmp/cabol-bank01-current-20260716b/bank-01-deposit.blaster` includes the
> evaluator-dispatch compaction and guarded `runSteps.match_1` /
> `Bool.ifThenElse` runner support from HEAD. It rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. No
> `Theorems.olean` was produced, and no reduce-match log was emitted. The
> final theorem profile reached `progress@51237000`; app traversal was led
> by `runSteps` (513), `List.cons` (429), `Blaster.dite'` (388),
> `Data.Constr` (168), and `ifThenElse` (161). A scratch trace copy
> `/tmp/cabol-bank01-current-trace-20260716b.log` built in 6.4s and leaves
> three concrete `isSuccessful` goals after the theorem prelude. A deeper
> scratch `dsimp` trace in
> `/tmp/cabol-bank01-current-dsimp-trace-20260716c.log` expands those to
> the three datum-constructor branches and shows each starts at
> `cabolRunDataListOpResidual 9789` over the private V3
> `txInfoInputsToListData.go` worker. A direct Lean environment query in
> the same generated project confirms those worker names already contain
> an exact `go` component, so the existing private-worker recognizer is
> not the missed bridge. Keep Bank-01 on final theorem/proof-search, not
> missing Blasterization, private mapper recognition, or generated setup.
> A fresh non-reused HEAD replay in
> `/tmp/cabol-bank01-head-trace-20260716/bank-01-deposit.blaster`
> rebuilt patched dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` under a
> 300s cap with no `Theorems.olean`. Its final profile reached
> `progress@21377000`, led by `runSteps`, `Blaster.dite'`, `List.cons`,
> `Eq`, and `ifThenElse`.
> A fresh
> 2026-07-15 Bank-05 optimize trace in
> `/private/tmp/cabol-bank05-current-trace-20260715/bank-05-misconfiguration.blaster`
> likewise rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for
> the current nonrecursive 142,163-byte / 1,726-line / 246-builtin
> profile, then timed out in generated `CabolBlaster.Optimize` after
> 300s. The last complete profile reached `progress@41288000`, with
> 7.12M function-property checks, 3.55M opaque fallbacks, and 3.68M
> structural-cache stores; 2,697 structural app-traversal samples and
> 359 opaque-fallback samples again point at `List.cons`, Data
> constructors/wrappers, CEK environments/frames, and TxInfo projection /
> serializer payloads. Bank-05 remains the same structural optimizer /
> proof-shape class, not source-level Blasterization;
> Bank-07 now has fully indexed source witnesses, including indexed
> asset-total predicates for the account input/output and attacker
> output plus restored exact bank/account output counts, but fresh strict
> and scratch theorem-prelude runs still reach only the final
> `CabolBlaster.Theorems` timeout. A current list-normalized trace in
> `/tmp/cabol-bank07-codex-20260707` removes the direct
> `cabolRunDataListOpResidual` term but leaves six `isSuccessful`
> branches and twelve `cabolContinueValue 9789 ... Bool false`
> continuations; scratch one-step and delayed-`ifThenElse`
> continuation bridges both compile but still time out under a 300s
> theorem cap with no `.olean`. A fresh
> `/tmp/cabol-bank07-current-next` focused replay with the current
> Bank-10 mapped-list emptiness support rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 1200s with the same nonrecursive
> 142,939-byte / 1,736-line / 247-builtin profile, so Bank-07 remains
> deeper CEK continuation/value proof work rather than source
> Blasterization. A 2026-07-09 stale-artifact audit then removed the
> admitted trace build outputs from
> `/private/tmp/cabol-bank07-current-next/bank-07-no-mint-no-problem.blaster`
> and forced a real `CabolBlaster.Theorems` rebuild from the restored
> `blaster (timeout: 10)` source; it timed out under a 300s cap after
> prep-CEK `Prepared` (`/private/tmp/cabol-bank07-real-theorems-300-20260709.log`),
> confirming the earlier `Theorems.olean` was trace/admit evidence, not
> strict proof closure. Fresh 2026-07-15 env-compaction replay in
> `/private/tmp/cabol-bank07-env-runner-20260715/bank-07-no-mint-no-problem.blaster`
> built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s with no `Theorems.olean` / `Optimize.olean`. The last complete
> profile reached `progress@38848000`; app traversal remained led by
> `step.match_3`, `List.cons`, `ifBoundOtherwiseError`, `Data.Constr`,
> `evaluateBuiltinFunction.match_1`, `runSteps.match_1`, and `runSteps`,
> with 1254 reduce-match samples over `runSteps.match_1`. A later fresh
> non-reused 2026-07-16 HEAD-stack Bank-07 replay in
> `/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
> rebuilt patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap with no `Theorems.olean`; the manifest stayed
> nonrecursive at 142,939 bytes / 1,736 lines / 247 builtins. A
> follow-up 2026-07-16 runner pass productized a guarded
> `runSteps.match_1` distribution over `Bool.ifThenElse` CEK states.
> A fresh `/tmp/cabol-bank07-ifmatch2-20260716` replay built
> `CabolBlaster.Optimize` with `Optimize.olean` present and lowered the
> optimize-only profile from `total=148505` to `total=148314`, but a
> warmed `timeout 1200 lake build CabolBlaster.Theorems` still exited
> 124 with no `Theorems.olean`. The final theorem profile reached
> `progress@50039000`; treat the helper as reusable CEK normalization,
> not Bank-07 closure. A 2026-07-17 scratch in
> `/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
> rewrote the op-2 residual `xs` through Blaster's equality map before
> mapped-list emptiness checking; `CabolBlaster.Optimize` still built
> quickly, but the real `CabolBlaster.Theorems` rebuild timed out under a
> 600s cap with no theorem artifact. Do not promote equality-map `xs`
> rewriting as Bank-07 closure. A fresh 2026-07-17 replay after the
> `runSteps.match_1` branch beta-reduction patch in
> `/tmp/cabol-bank07-runsteps-beta-head-20260717/bank-07-no-mint-no-problem.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 420s. The manifest remains nonrecursive
> at 142,939 bytes / 1,736 lines / 247 builtins. Treat branch
> beta-reduction as reusable CEK runner support only; Bank-07 still needs
> a prepared CEK/value-output acceptance bridge. A fresh 2026-07-18
> scratch in
> `/private/tmp/cabol-bank07-structural-full-20260717/bank-07-no-mint-no-problem.blaster`
> rebuilt the current structural trace against HEAD. The corrected
> `CabolBlaster.TheoremsBank07ContinueTrace20260718` tail unfolds the
> generated `.prop`, simplifies op-2 input-list nullness, and exposes six
> direct `runSteps default (State.Return ... IfThenElse false ...) 9789`
> goals with embedded `HeadList`, `TailList`, `UnConstrData`, `UnMapData`,
> and `EqualsData` sites
> (`/tmp/cabol-bank07-continue-trace-op2simp-20260718.log`, `exit=0`).
> The deterministic
> `CabolBlaster.TheoremsBank07ContinueBlaster20260718` proof copy still
> timed out under a 420s cap after replaying prep-CEK `Prepared`
> (`/tmp/cabol-bank07-continue-blaster-420-20260718.log`, `exit=124`)
> with no `.olean`. Do not productize theorem-local op-2 simplification
> as Bank-07 closure. A same-day scratch in
> `/tmp/cabol-bank07-false-if-return-20260718/bank-07-no-mint-no-problem.blaster`
> compiled a guarded `fromHaltState.match_1` / reducible-`runSteps`
> wrapper rewrite (`/tmp/cabol-bank07-fromhalt-runsteps-optapp-20260718.log`,
> `exit=0`), but the trace still exposed the same six fuel-9789
> `State.Return ... IfThenElse false` goals and the focused proof timed out
> after 420s after `Prepared`, with no `.olean`
> (`/tmp/cabol-bank07-fromhalt-runsteps-blaster-420-20260718.log`,
> `exit=124`). Do not productize a raw from-halt/runSteps wrapper rewrite;
> the next useful hook is a branch-local `State.Return` frame scanner
> through `IfThenElse` / list and map builtins, tied back to the indexed
> native-asset facts. A
> matching Bank-08 list-normalized trace in
> `/tmp/cabol-bank08-current-run` likewise removes direct
> `cabolRunDataListOpResidual` terms but leaves six `isSuccessful`
> branches below twelve `cabolContinueValue 9785` anchors and still
> times out under a 300s normalized theorem cap with no `.olean`. A
> scratch op-2 nonempty residual success-proposition helper compiles in
> `OptimizeApp`, but the copied theorem still times out under a 300s cap
> after `Prepared` with no `.olean`. A fresh 2026-07-15 current-stack
> strict replay in
> `/private/tmp/cabol-bank08-yolo-current-20260715/bank-08-self-collision.blaster`
> rebuilt prep-CEK `Prepared` and `Obligations` for the nonrecursive
> 199,928-byte / 2,413-line / 341-builtin profile, then timed out only
> in `CabolBlaster.Theorems` after the 300s cap with no
> `Theorems.olean`, so Bank-08 is the same prepared CEK/value-tail class
> rather than mapper, shallow null-list residual, or source
> Blasterization work. A fresh same-day env-compaction replay in
> `/private/tmp/cabol-bank08-env-runner-20260715/bank-08-self-collision.blaster`
> also built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 300s with no theorem/optimize `.olean`.
> The last complete profile reached `progress@41364000`; app traversal
> remained led by `step.match_3`, `List.cons`, `ifBoundOtherwiseError`,
> `evaluateBuiltinFunction.match_1`, `Data.Constr`, `runSteps`, and
> `runSteps.match_1`, with 1167 reduce-match samples over
> `runSteps.match_1`. Plain CEK environment constructor compaction is now
> ruled out as a closure mechanism for both Bank-07 and Bank-08. A fresh
> 2026-07-16 Bank-08 replay in
> `/tmp/cabol-bank08-directbuiltin-safe2-20260716/bank-08-self-collision.blaster`
> productized the recursive known Data/list/pair term destructuring and
> direct builtin evaluator only after tightening soundness: `NullList`
> now returns `none` for unknown list shapes, and known-term builtin
> spines match only direct `Term.builtin` heads rather than
> environment-bound partial `VBuiltin` values. The clean replay rebuilt
> patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 300s cap with no `Theorems.olean` / `Optimize.olean`. The final trace
> reached `progress@47429000`; the current reducer state was
> `runSteps.match_1` over an `IfThenElse` delayed Bool with one builtin
> argument. Treat this as reusable, sounder CEK reducer support, not
> Bank-08 closure; the missing bridge remains the broader prepared
> CEK/value-output continuation tail. A fresh 2026-07-16 strict Bank-08
> replay in `/tmp/cabol-bank08-e28fff39/bank-08-self-collision.blaster`
> under the current runner stack rebuilt patched Blaster dependencies,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. No
> `Theorems.olean` was produced; `Spec`, `Prepared`, and `Obligations`
> `.olean` artifacts are present. This confirms Bank-08 remains final
> theorem/proof-search work under the latest runner, not source
> Blasterization, generated-source, prep-CEK, or obligations failure. A
> follow-up BData-eta replay in
> `/tmp/cabol-bank08-bdata-eta-20260716/bank-08-self-collision.blaster`
> added observed-builtin eta coverage for `MapData`, `ListData`,
> `IData`, and `BData`; it again rebuilt patched `OptimizeApp`,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Theorems` after 300s. The prior
> `cabol-reduce-match-current.log` `step.match_3` anchor over
> `VBuiltin BData` disappeared and `reduceMatch.hit` stayed at zero,
> but app traversal still churns through builtin evaluation/list-data
> structure (`HeadList`, `TailList`, `EqualsData`, `UnConstrData`) and
> deep `runSteps`. Treat this as reusable CEK normalization, not
> Bank-08 closure. A follow-up generated-runner replay in
> `/tmp/cabol-bank08-evalmatch2-20260716/bank-08-self-collision.blaster`
> added a fast path for unfolded `evaluateBuiltinFunction.match_1`
> dispatch over known `BuiltinFun` constructors. It rebuilt patched
> `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s. The app traversal count for `evaluateBuiltinFunction.match_1`
> dropped from 178 to 3 versus the BData-eta trace, but the final profile
> still reached `progress@46066000` with remaining `runSteps.match_1`,
> `ifArgVOtherwiseError.match_1`, selected builtin branch, and list/data
> traversal. Treat this as evaluator-dispatch compaction, not proof
> closure. A follow-up exact `.prop` / `dsimp` trace in
> `/tmp/cabol-bank08-exact-dsimp-trace-20260716d.log` exposes six
> `isSuccessful` goals, each starting at
> `cabolRunDataListOpResidual 9785` over the private V3
> `txInfoInputsToListData.go` worker for three concrete `TxInInfo`
> entries; the matching exact-`dsimp` `blaster (timeout: 10)` copy
> timed out under the 300s shell cap. A guarded runner helper now
> normalizes recognized V3 TxInfo data-list mapper/worker arguments when
> the success-state optimizer sees `cabolRunDataListOpResidual`.
> The fresh non-reused replay in
> `/tmp/cabol-bank08-residual-norm2-20260716/bank-08-self-collision.blaster`
> rebuilt patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize` with `Optimize.olean`
> present, but a warmed `timeout 1200 lake build CabolBlaster.Theorems`
> exited 124 with no `Theorems.olean`. The final theorem profile reached
> `progress@79727000` and app traversal remained led by `List.cons`,
> `runSteps`, `Data.Constr`, `toData`, and `State.Return`, so Bank-08
> remains final theorem/proof-search work rather than shallow
> mapper/residual normalization.
> Bank-09 is past source-witness work: exact `.prop` unfolding exposes
> `cabolRunDataListOpResidual 9776`, the earlier residual-error proof is
> now classified as a hand-isolated negative control, and a scratch
> direct-recursive V3 input-mapper probe removes the private `go✝`
> boundary only for the isolated three-input mapper case; a fresh
> non-reused 2026-07-08 replay in `/tmp/cabol-bank09-next-bridge` still
> rebuilds `Spec`, prep-CEK `Prepared`, and `Obligations`, then times out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap. Its
> trace copy leaves six `isSuccessful` branches, six
> `cabolRunDataListOpResidual 9776` goals over the V3
> `txInfoInputsToListData.go` mapper, no output-mapper residual, twelve
> `UnMapData` occurrences, and the concrete output-list environment
> visible as `dbi_13`. A later current-run list-normalized trace removes
> the direct residual terms but still leaves six `isSuccessful` branches
> below twelve `cabolContinueValue 9776` anchors and a normalized theorem
> timeout under a 300s cap, so the next Bank-09 step is a
> prepared-CEK/value continuation proof bridge rather than source
> Blasterization. A fresh 2026-07-15 current-stack strict replay in
> `/private/tmp/cabol-bank09-yolo-current-20260715/bank-09-twin-bank.blaster`
> rebuilt prep-CEK `Prepared` and `Obligations` for the nonrecursive
> 187,522-byte / 2,263-line / 317-builtin profile, then timed out only
> in `CabolBlaster.Theorems` after the 300s cap with no
> `Theorems.olean`; a same-workdir output-credential split probe
> (`CabolBlaster.TheoremsOutputAddrTrace`) built and exposed the expected
> bank/account script-hash contradictions, but increased the trace from
> six to ten residual branches after local contradiction cleanup, and the
> matching `CabolBlaster.TheoremsOutputAddrBlaster` proof still timed out
> under a 300s cap with no theorem `.olean`. The remaining Bank-09 work is
> still the mapped-input CEK/value continuation bridge, not source
> Blasterization or output-address splitting. A fresh 2026-07-15
> env-compaction replay in
> `/private/tmp/cabol-bank09-env-runner-20260715/bank-09-twin-bank.blaster`
> confirmed that the productized CEK environment constructor guard is not
> the Bank-09 bridge: patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK
> `Prepared`, and `Obligations` built, but `CabolBlaster.Theorems` still
> timed out after 300s with no `Theorems.olean` or `Optimize.olean`. The
> final traced profile reached `progress@40984000`; app traversal remained
> led by `step.match_3`, `List.cons`, `ifBoundOtherwiseError`,
> `evaluateBuiltinFunction.match_1`, `runSteps`, and `runSteps.match_1`,
> with 946 reduce-match samples over `runSteps.match_1`. A fresh
> 2026-07-16 TxInfo residual-normalization optimizer replay in
> `/tmp/cabol-bank09-txinfo-residual-norm-20260716/bank-09-twin-bank.blaster`
> rebuilt patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize`; `Optimize.olean` is present
> and the final optimize profile finished at `total=151873`. Treat this
> as generated-optimizer progress only: Bank-09 still needs strict
> `CabolBlaster.Theorems` closure over its mapped-input CEK/value
> continuation. A fresh non-reused 2026-07-16 current-stack strict replay
> in `/tmp/cabol-bank09-current-strict-20260716/bank-09-twin-bank.blaster`
> rebuilt patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap with no `Theorems.olean`; the final theorem profile
> reached `progress@46420000`, with app traversal still dominated by CEK
> `runSteps`/`step`/`State.Return`, builtin evaluation, `List.cons`, and
> Data/TxInfo serialization heads. Keep Bank-09 open as final
> theorem/proof-search over the mapped-input CEK/value continuation, not
> generated setup or shallow TxInfo residual normalization. A same-workdir
> 2026-07-17 scratch trace
> `/tmp/cabol-bank09-current-trace-20260717.log` rebuilt
> `CabolBlaster.TheoremsCurrentTrace20260717` and reproduces six
> `isSuccessful (cabolRunDataListOpResidual 9776 ...)` branches over the
> private `V3.Contexts.txInfoInputsToListData.go*` worker, with twelve
> `UnMapData` continuation anchors. A scratch generated-Blaster
> private-worker `go*` recognizer compiled, but `CabolBlaster.Theorems`
> still produced no `.olean` before the 600s cap. The narrower
> `CabolBlaster.TheoremsCurrentUnfoldResidual20260717` classifier built
> and unfolds the residual into six branch goals over the private mapper
> and `cabolContinueValue` continuations, not a direct `State.Error`;
> keep Bank-09 below the mapped-input CEK continuation rather than
> reopening source Blasterization, private-mapper recognition, or the old
> hand-isolated residual-error probe. A fresh 2026-07-17 non-reused replay
> in `/tmp/cabol-bank09-fresh-20260717/bank-09-twin-bank.blaster` produced
> `Spec.olean`, `Prepared.olean`, and `Obligations.olean`, but no
> `Theorems.olean`; a warmed direct
> `timeout 120s lake build CabolBlaster.Theorems` replay logged
> `exit=124` in `/tmp/cabol-bank09-fresh-theorem-120-20260717.log`. This
> reconfirms Bank-09 as theorem-phase proof-search below the mapped-input
> CEK/value continuation, not generated setup. Bank-10 now
> has the current exact-one output-count and unique-output lovelace
> lowering in its generated UPLC, but a fresh strict prep-CEK run still
> times out in `CabolBlaster.Theorems` after `Spec`, `Prepared`, and
> `Obligations` build. A follow-up generated-theorem normalization now
> rewrites indexed input/output script-hash projections into broad
> script-hash aggregate source facts and simplifies selected script-hash
> constants, pruning the Bank-10 trace to the residual exploit branch,
> but a stronger source-equality probe still timed out under 600s. A
> follow-up runner-side `UnMapData` / `cabolRunUnMapDataResidual`
> fast path compiled and rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`. A fresh current-stack strict replay in
> `/tmp/cabol-bank10-current-codex/bank-10-transfer.blaster` again
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap with the
> nonrecursive 121,957-byte / 1,487-line / 203-builtin profile. A
> current-run explicit list-normalized theorem copy in
> `/tmp/cabol-bank10-current-run/bank-10-transfer.blaster` now removes the
> direct `cabolRunDataListOpResidual` term but leaves one final
> `isSuccessful` branch below two `cabolContinueValue 9790` anchors, five
> TxInfo list-normalization references, four `UnMapData` occurrences, and
> the older preserved-workdir source value equalities `hSource7Eq` /
> `hSource9Eq` still present there.
> The matching normalized theorem times out under a 300s cap after
> `Prepared` replay with no `.olean`; a follow-up theorem-side
> equality-simp copy in `/tmp/cabol-bank10-valuemap-bridge-codex` that
> feeds those historical `hSource7Eq` / `hSource9Eq` names into the
> reduced tail also times out
> after `Prepared` (`EXIT:124` under a warmed 60s cap, with the earlier
> 300s run producing no `.olean`). Bank-10 now also carries indexed
> per-slot account-token facts for the two account inputs and two account
> outputs. The theorem generator now lowers bounded indexed native-asset
> facts to the same first-policy/first-token scan shape used by the
> compiled lookup when linkage value-map bounds are present, with explicit
> `PlutusCore.Integer.Integer` zero/type annotations to keep generated
> obligations well typed. A regenerated current workdir in
> `/tmp/cabol-bank10-bounded-indexed2-codex/bank-10-transfer.blaster`
> builds `CabolBlaster.Obligations`; direct strict
> `CabolBlaster.Theorems` still times out under the full 1200s cap
> (`exit=124`) with no `Theorems.olean`. The previous
> `/tmp/cabol-bank10-indexed-assets-trace.log` remains useful only as the
> pre-bounded-fact baseline. Bank-10 is now past both source
> Blasterization and the recursive-vs-bounded indexed fact mismatch; the
> remaining gap is still theorem/proof-search over the bounded
> native-asset/value-map CEK continuation. A fresh
> `/tmp/cabol-bank10-bdata-codex/bank-10-transfer.blaster` replay with
> constant-argument CEK reducers for `MapData`, `ListData`, `IData`,
> `BData`, `UnListData`, and `UnBData` compiled the patched
> `Blaster.Optimize.Rewriting.OptimizeApp` and rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 121,957-byte / 1,487-line / 203-builtin profile, but direct strict
> `CabolBlaster.Theorems` still timed out after the full 1200s cap
> (`exit=124`) with no `Theorems.olean`. Keep these reducers as reusable
> CEK proof support, not Bank-10 closure. A fresh opt-trace replay in
> `/tmp/cabol-bank10-opttrace-bdata-codex/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in generated `CabolBlaster.Optimize` after 300s with no
> `Optimize.olean`. The final optimizer profile reached
> `progress@5789000`, with about 1.82M initial expression visits, 1.72M
> implicit app visits, 1.70M explicit app visits, 1.07M function-property
> checks / 956k misses, 536k opaque fallbacks, and 452k structural-cache
> stores. App traversal and fallback samples are led by `List.cons`, CEK
> `Environment.NonEmptyEnvironment`, `Data.Constr` / `Data.List` /
> `Data.Map` / `Data.B` / `Data.I`, `Frame.LeftApplicationToTerm`, and
> TxInfo serializer workers such as V3 `txInfoInputsToListData.go`. This
> confirms the constant data reducers plus bounded facts do not move
> Bank-10 to SMT; the current bottleneck is optimizer structural
> traversal over full context/Data/CEK environments, not missing source
> Blasterization or a single data builtin. A fresh
> `/tmp/cabol-bank10-mapped-empty-codex/bank-10-transfer.blaster` replay
> with a productized known mapped-list emptiness shortcut for op-2
> data-list/pair-data-list residuals compiled the patched optimizer and
> rebuilt `Spec` plus `Obligations`, but strict
> `CabolBlaster.Theorems` still timed out after 1200s (`exit=124`), so
> mapper nonemptiness alone is also reusable proof support rather than
> Bank-10 closure. A fresh 2026-07-09 focused replay in
> `/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster` confirms the
> same phase split under current HEAD; the raw trace log
> `/tmp/cabol-bank10-next-bridge-trace.log` still has one
> `cabolRunDataListOpResidual 9790` input-mapper anchor, one
> `isSuccessful`, and four `UnMapData` occurrences, with current aggregate
> equalities named `hSource7Eq` and `hSource11Eq`. A scratch per-slot
> asset rewrite trace compiles but leaves the same raw anchor counts, so
> the next Bank-10 step remains a guarded bounded native-asset/value-map
> continuation bridge rather than another theorem-prelude asset rewrite.
> A follow-up productized that theorem-prelude asset rewrite in
> `src/blaster_gen.ml`: generated Bank-10 theorems now rewrite
> `hSource8IndexedAsset` / `hSource9IndexedAsset` into `hSource7Eq` and
> `hSource12IndexedAsset` / `hSource13IndexedAsset` into `hSource11Eq`
> before `blaster`, with regression coverage in `test_blaster_theorem`.
> Applying the same block to the preserved
> `/private/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster`
> theorem still timed out under a 300s cap after prep-CEK `Prepared`
> (`/tmp/cabol-bank10-asset-rw-theorems-300.log`, `EXIT:124`), so this is
> proof-shape support, not Bank-10 closure.
> A follow-up productized the contained equality-map support in
> `scripts/run_blaster_manifest.sh`: generated Blaster workspaces now
> collect `PlutusCore.Integer.Integer` (an `Int` alias) equalities,
> rewrite closed Plutus integer builtin operands through the equality map,
> thread that equality map through the guarded CEK success helpers, rewrite
> extracted CEK integer builtin payloads for `AddInteger`, `SubtractInteger`,
> `EqualsInteger`, `LessThanInteger`, and `LessThanEqualsInteger`, and
> normalize the closed CEK success-state argument at the
> `cabolOptimizeSuccessState?` entry point. The manifest-runner fixture
> exact-checks those injected lines. Scratch evidence still showed this
> support compiling but not closing Bank-10, so it is reusable proof support
> rather than a standalone closure; the missing piece is still reifying or
> reducing the bounded value-map scan continuation itself.
> A scratch stack-prefix bridge scaffold in the preserved generated
> dependency checkout matched the `op=2` false continuation shape
> (`IfThenElse`, delayed `0`, delayed bounded scan body, `ForceFrame`,
> `EqualsInteger`, expected integer), but was intentionally left
> fail-closed and unpromoted: the trace's first useful continuation is a
> per-slot `= 1` asset check, while the broad equalities are
> aggregate `hSource7Eq` / `hSource11Eq` `= 2` facts. The scanner body is
> anonymous `dbi_*` CEK structure over mapped `ConstDataList`, so a sound
> bridge must reconstruct the exact per-slot source asset expression from
> the CEK body and environment; matching by value-variable occurrence in
> equality-map keys would be unsound.
> A 2026-07-10 repo-runner follow-up added a conservative concrete
> first-policy/first-token bounded value-map bridge for that op-2 false
> continuation. The patched `Blaster.Optimize.Rewriting.OptimizeApp`
> compiled in a fresh
> `/tmp/cabol-bank10-bounded-bridge-nix/bank-10-transfer.blaster` replay,
> and the lightweight manifest/CTF/audit gates passed, but the fresh
> non-reused Bank-10 optimize run still rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations` before timing out in
> `CabolBlaster.Optimize` after 300s. Keep the helper as reusable
> fail-closed CEK support only; Bank-10's hot list is not closed by a
> concrete first-entry value-map spine.
> A 2026-07-15 fresh non-reused optimizer replay first confirmed that
> Bank-10 still timed out in generated `CabolBlaster.Optimize` after
> `Spec`, prep-CEK `Prepared`, and `Obligations` built, with the baseline
> trace in `/private/tmp/cabol-bank10-yolo-trace-20260715` reaching only
> about `progress@13592000`. A conservative wrapper-only compact helper
> for inert TxInfo serialization applications
> (`Data.List`, `ConstDataList`, `Data.Map`, and `ConstPairDataList` over
> known TxInfo mappers/private workers) compiled through patched
> `OptimizeApp`/`Basic` and a fresh
> `/private/tmp/cabol-bank10-compact-trace-20260715` replay reached about
> `progress@41802000` before the same 300s optimize timeout. A guarded
> follow-up for `List.cons Data ... ...` serialization spines also
> compiled but regressed to about `progress@32153000` in
> `/private/tmp/cabol-bank10-listcompact-trace-20260715`, so it was
> rejected. A follow-up productized the conservative CEK environment
> compact guard beside the frame-list guard: `BLASTER_LAKE_PROOF_FASTPATH`
> now preserves only `EmptyEnvironment` and `NonEmptyEnvironment` apps
> with exact arities through `Basic.lean`'s generic app traversal. A fresh
> generated Bank-10 replay in
> `/private/tmp/cabol-bank10-env-runner-20260715b/bank-10-transfer.blaster`
> compiled patched `OptimizeApp`/`Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` under the
> 180s cap with no `Theorems.olean`; the last complete profile reached
> `progress@36324000`, with app traversal still led by `List.cons`,
> `Data.Constr`, `CekMachine.step.match_3`, `ifBoundOtherwiseError`,
> `evaluateBuiltinFunction.match_1`, `runSteps`, and `runSteps.match_1`.
> Keep the wrapper/frame/environment compact helpers as reusable optimizer
> support; the remaining Bank-10 blocker is structural optimizer/proof
> scale over the CEK `runSteps.match_1` tail, not source-level
> Blasterization or the concrete first-entry value-map bridge.
> A 2026-07-09 private-mapper recognizer scratch in
> `/private/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster`
> widened known TxInfo mapper detection to private generated
> `txInfo*ToListData.go` names. The patched
> `Blaster.Optimize.Rewriting.OptimizeApp` compiles
> (`/private/tmp/cabol-bank10-private-mapper-optapp.log`), but the raw
> trace still shows the pre-Blaster `cabolRunDataListOpResidual 9790`
> anchor, and a real warmed `CabolBlaster.Theorems` rebuild times out
> under a 300s cap after prep-CEK `Prepared`
> (`/private/tmp/cabol-bank10-private-mapper-theorems-300.log`), so
> private mapper-name recognition is not a standalone closure.
> A fresh
> non-reused run with the
> current op-2 success-proposition fastpath in
> `/tmp/cabol-bank10-current-prop-run` still times out only in
> `CabolBlaster.Theorems` after the full 1200s cap, and a scratch
> `Frame.CaseScrutinee` continuation step in
> `/tmp/cabol-bank10-case-scrutinee-codex` compiles
> `Blaster.Optimize.Rewriting.OptimizeApp` but also times out after a
> warmed 1200s theorem replay. CEK-level `AddInteger` / `SubtractInteger`
> stepping in `/tmp/cabol-bank10-addinteger-codex`, and the combined
> Add/Subtract plus CaseScrutinee helper in
> `/tmp/cabol-bank10-case-add-codex`, also compile but time out under
> warmed 1200s theorem replays. Keep Bank-10 classified as
> native-asset/value-map continuation proof work, not missing source
> Blasterization, shallow source-equality rewriting, or a single
> CEK-frame/builtin step.
> A fresh 2026-07-16 Bank-10 current-stack trace replay in
> `/tmp/cabol-bank10-current-20260716` rebuilt patched Blaster
> dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and
> `CabolBlaster.Optimize`; `Optimize.olean` is present and the final
> optimizer profile finishes at `total=153130`. A warmed
> `timeout 1200 lake build CabolBlaster.Theorems` replay in the same
> workspace exited 124 with no `Theorems.olean`. This supersedes the
> older generated-optimizer timeout wording for the current stack:
> Bank-10 is final theorem/proof-search work under the latest runner,
> not generated-source, prep-CEK, obligations, generated optimizer, or
> source-level Blasterization work. A same-workdir scratch trace
> `/tmp/cabol-bank10-current-dsimp-trace-20260716c.log` exact-unfolds the
> prepared prop and confirms the residual still starts at one
> `cabolRunDataListOpResidual 9790` over the private V3
> `txInfoInputsToListData.go` worker, with the native-asset/value-map
> continuation below it. This keeps Bank-10 on the bounded value-map
> continuation/proof-search bridge rather than another shallow mapper
> recognizer. A later fresh non-reused
> `/tmp/cabol-bank10-txinfo-residual-norm-20260716/bank-10-transfer.blaster`
> replay used the TxInfo residual-normalization runner and rebuilt
> patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the full 1200s Lake
> cap with no `Theorems.olean`. The final theorem profile reached
> `progress@63383000`, and app traversal remained led by `List.cons`,
> `runSteps`, `Data.Constr`, `toData`, and `BData`; treat the helper as a
> negative Bank-10 result, not proof closure. A follow-up generic
> `List.isEmpty` known-list reducer probe in
> `/tmp/cabol-bank10-listisempty-20260716/bank-10-transfer.blaster`
> compiled patched `OptimizeApp`, rebuilt `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out in `CabolBlaster.Theorems` under a
> 300s cap with no `Theorems.olean`. Direct `fn=List.isEmpty` traversal
> samples only changed from 13 to 12 versus the current Bank-10 baseline,
> so the experimental runner patch was backed out and should not be
> treated as the next Bank-10 bridge without new trace evidence. A
> scratch `TheoremsTimeout60.lean` copy in
> `/tmp/cabol-bank10-current-20260716/bank-10-transfer.blaster` raised
> only the final `blaster` tactic timeout from 10s to 60s and was stopped
> after the profile climbed past `progress@32387000` on the same
> CEK/list/data traversal family, with no `TheoremsTimeout60.olean`.
> Simple solver-time tuning is ruled out; keep Bank-10 focused on a
> bounded native-asset/value-map continuation bridge.
> A fresh 2026-07-16 Bank-10 op-2 normalization guard probe in
> `/tmp/cabol-bank10-op2-skip-20260716/bank-10-transfer.blaster`
> rebuilt patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap with no `Theorems.olean`. The probe skipped
> recursive known-TxInfo data-list normalization for
> `cabolRunDataListOpResidual` operation `2`, but the final profile still
> reached `progress@82496000` under CEK `runSteps` / `State.Return`,
> `List.cons`, `Data.Constr`, `Data.Map`, and `toData`. A follow-up
> fresh `test-blaster-ctf-06-nix` run with that broad skip regressed the
> known CTF-06 strict gate by timing out in `CabolBlaster.Theorems` after
> the full 1200s cap, so the runner change was reverted and must not be
> promoted without a much narrower proof. A private-worker prefix
> recognizer was not promoted because generated worker names already
> carry an exact `go` component. A scratch one-step TxInfo list normalizer
> in the same workspace compiled but timed out under a 900s cap with no
> `Theorems.olean`, reaching `progress@66722000` on the same CEK/list/data
> family. Bank-10 still needs the bounded native-asset/value-map
> continuation bridge.
> A fresh 2026-07-17 raw optimizer instrumentation pass in
> `/tmp/cabol-bank10-fresh-20260717/bank-10-transfer.blaster` confirmed
> the op-2 data-list emptiness miss is a projection-chain mapper argument
> rather than a missing private-worker name. The theorem-prelude
> `only-optimize` copy timed out after 360s, and a `whnf` reducer over
> that argument produced an invalid free variable `_fvar.328`; do not
> retry projection-chain or `whnf` residual normalization as the next
> Bank-10 bridge.
> A fresh Bank-10 replay with prep-CEK plus
> `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` in
> `/tmp/cabol-bank10-legacy-list-20260716-codex` rebuilt generated source
> and `CabolBlaster.Spec`, then failed in `CabolBlaster.Prepared` after
> Lean reported deep recursion inside `cabolOptimizePrepSpecialized` /
> `cabolRunPairDataListOp`. This rules out the CTF legacy list-case
> profile for Bank-10: it is a preparation-phase regression for this case,
> not a theorem-phase improvement. A same-workdir scratch patch to accept
> multi-argument private TxInfo worker list inputs in the proof fast path
> compiled `Blaster.Optimize.Rewriting.OptimizeApp` and rebuilt
> `CabolBlaster.Optimize` with the unchanged `total=153130` profile, then
> a warmed `timeout 300 lake build CabolBlaster.Theorems` replay still
> exited 124. Do not promote that shallow worker-list recognizer as
> Bank-10 closure.

**Snapshot:** 85 example contracts total, including 52 under
`examples/complex/`; 355 unit/regression `.cabol` contracts under
`test/contracts/`; latest local `pluc` 0.2.0 integration probe on
2026-06-14 reports **621 passed / 62 failed / 0 skipped** (683 total),
with failures concentrated in existing complex valid-path scenarios
reporting "Type mismatch: Expected bytestring constant"; **44 contracts
in `examples/complex/` production-tested end-to-end in CI**; **5 / 5
property tests pass** (determinism / O1-O3 optimized-compilation
determinism / corpus totality). A 2026-07-02 full
`dune build @runtest` rerun passes after the bounded Blaster
theorem-function operand lowering.

2026-07-08 Midnight map-lookup follow-up: valid read-only map lookup
replay evidence now reports
`readOnlyLookupEvidenceComplete: true` and
`adapter-read-only-map-lookup-evidence-complete` only when the ABI
proof contracts, snapshot commitment, selected-entry material,
membership-proof witness, selected-value proof input, and
selected-value membership binding witness all materialize without
proof-semantic spoofing. The official IrSource candidate also records a
lowerer-side selected-value membership hash assertion over the selected
value, selected-entry commitment, and membership proof using
`persistent-hash-selected-value-entry-membership-v1`, with
`selectedValueMembershipBindingHashAssertionBound: true` and opcode
`assert`. This is still not official map lookup promotion:
`membershipProofBound` and `selectedValueMembershipBindingBound` remain
false, and map lookup remains blocked on the official root/path
membership and selected-value membership semantics.
Production `cabol replay` exact checks now also preserve that boundary:
generated map lookup fail-closed replay files must keep
`readOnlyLookupEvidenceComplete: false` / incomplete adapter status and
must not contain `adapter-read-only-map-lookup-evidence-complete`.
The fail-closed matrix now also covers additional pre-membership
boundaries: a selected key evidence boundary that cannot be converted
into a semantic fingerprint, a selected map entry whose `value` is
missing from `value.mapEntries`, and a malformed
`mapLookupEvidence.membershipProof` contract. All fail in the local
input adapter, keep payloads redacted, and prevent membership-proof or
selected-value-membership witness materialization from being mistaken for
official map proof semantics.
Generated properties now pin the clean blocked
`LEDGER-MAP-LOOKUP.lookup_balance` contract as well: the direct plan and
encoder input keep a structured `wire.expr.map-lookup` row, replay
evidence is complete for matched read-only evidence, official/raw ZKIR
emission stays false, and promoted/release-ready statuses are rejected.
The CLI summary and LSP `midnightPreviewSummary.officialDirectText`
projection now have focused parity coverage for the same lowerer-side
selected-value membership hash assertion fields, including the assertion
opcode, algorithm, dependency list, alignment status, and failure code,
so users and editor clients can inspect the staged proof-boundary
evidence without opening the raw official-text sidecar.

2026-07-08 Midnight external-contract evidence follow-up: standalone
proof-runner replay artifacts now list the full selected-evidence row
contract in `propertyReplay.stableFields`, including stable
selection/channel/ledger/authority/source URI/ref/digest fields,
`publicExecutionEvidenceStatus`, `trustBoundary`,
`releaseEligibility`, and `currentHarnessStatus`. The generated
replay-property helper asserts those stable-field declarations alongside
the existing selected ledger package, serializer, proof-tool, and
proof-runner row checks. This is MZK-F/I/J evidence-shape hardening only:
the proof-runner row remains
`public-runner-contract-evidence-unavailable`,
`not-release-eligible-without-audited-runner-evidence`, and
`test-harness-only`, and CABOL still cannot claim release-grade
official success from test-harness runner evidence.

2026-07-08 Midnight generated map-insert replay follow-up: the generated
property harness now includes `verified-map-insert-success`, the first
positive proof-runner replay scenario for a promoted disclosed
`MAP-OF BYTESTRING TO INTEGER` assignment insert. The scenario compiles
the existing `MAP-LEDGER-WRITE` fixture, derives the `account_key`
entry argument from the lowered `inputAdapterContract`, emits one
`mapLedgerWrites` proof output from `proofPlan.localProofOutputs`,
validates the redacted map proof-output row against
`proofRunnerOutputContract`, and is exact-recognized by production
`cabol replay` for both wrapper and raw artifacts. The later guarded
delta, selected branch, Boolean-binary branch-return, Field-equality
branch-return, static vector-length, byte-vector return, uint-vector
return, byte-vector membership, uint-vector membership, byte-vector
indexed-read, uint-vector indexed-read, and read-only ledger vector
follow-ups extend the default proof-runner replay matrix to seventy-eight
scenarios. A retained run validates 78 wrappers plus 78 embedded raw
artifacts, with 156 exact
replays and zero generic entries.

2026-07-08 Midnight read-only ledger vector replay follow-up:
`verified-ledger-vector-success` now promotes
`READ-ONLY-LEDGER-VECTOR-GENERATED.read_keys`, whose `LEDGER-STORAGE`
contains `LEDGER-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`,
through a redacted `ledgerSnapshots.ledger_keys` `Vector<Bytes<32>>`
row and matching `vectorElements` return proof-output.
`ledger-vector-count-mismatch` rejects a two-element snapshot in the
local input adapter with
`official-proof-runner-replay-vector-count-mismatch:input-adapter:ledgerSnapshots:ledger_keys`.
The generated scenario indices are 76 and 77, but the default seed emits
them as replay files 058 and 059 because the harness rotates by
`(seed + iteration) mod scenario_count`.

2026-07-08 Midnight generated map-boundary scenario replay follow-up:
production `cabol replay` now exact-reruns generated invalid
`payloadKind: "scenario"` files whose ABI fixture is
`generated-map-boundary-replay:*`. The validator reconstructs the four
generated map lookup ABIs, parses persisted `value.mapEntries` payloads
into `Input_adapter.boundary_value`, reruns the ledger-snapshot adapter,
and compares the regenerated ABI-boundary diagnostic with the persisted
machine row. A retained 144-file invalid replay corpus reports 144
supported/valid files, 124 exact replays, and 20 generic replays.

2026-07-08 Midnight map-boundary ABI-row replay follow-up: the shared
ABI/model replay-row adapter now accepts `Scenario_map_entries` for
generated ledger-snapshot rows. The four canonical generated
map-boundary replay cases route their two-entry map snapshots through the
normal ABI-derived row path as official `value.mapEntries` payloads,
then reconstruct `Input_adapter.MapEntries` from those rows and validate
against the ABI `mapBoundary`. Valid Field map components are converted
from bytes-backed model values to official replay `integer` payloads;
wrong-domain Field failures keep their invalid `bytesHex` payload so the
input adapter, not the row builder, still owns `MIDNIGHT-INPUT-002`.
This is MZK-P/PBT-H replay-row ownership only. It does not promote map
lookup membership proofs or read-modify map output semantics.

2026-07-08 Midnight remaining invalid scenario exact replay follow-up:
production `cabol replay` now also exact-reruns the remaining current
generated invalid scenario payloads by reconstructing
`privacy-bulletin-board` and `ledger-map-lookup` ABIs. The scenario branch
dispatches persisted boundary values to entry-argument, ledger-snapshot,
or witness-return adapter validation; redacted private witness bytes are
replayed as zero bytes with the persisted byte length, preserving
proof-setup width failures without exposing private payloads. The retained
144-file invalid replay corpus now reports 144 supported/valid files, 144
exact replays, and zero generic replays.

2026-07-08 Midnight map proof-output model-ownership follow-up: the
positive disclosed map assignment/add/subtract proof-output preflight is
now typed-model owned. `Generated_model.map_write_proof_output_case`
carries eight stable case IDs/model IDs, target/backend mode, `MAP-OF`
source declaration text, entry/linkage/rendering intent, operation and
read-modify metadata, promoted-vs-blocked output policy, key/value
semantic domains, boundary kinds, payload shapes, and redaction policy.
The generated skeleton and invariant properties validate those rows
before rendering; the existing replay-schema preflight still compiles the
same CABOL fixtures and validates the derived `mapLedgerWrites` rows
against `proofPlan.localProofOutputs` and `proofRunnerOutputContract`.
This moves ownership from harness-local records to the typed generated
model; it does not promote `ADD`/`SUBTRACT` read-modify map semantics.

2026-07-08 Midnight map read-modify evidence-binding follow-up:
disclosed `ADD`/`SUBTRACT ... TO MAP(KEY) WITH DISCLOSURE` rows now
synthesize a matching `mapLookupEvidence` row from the read-modify
`MapInsert` map/key operands even when the old-value lookup is nested
inside arithmetic. The binding is carried through `localProofInputs`,
`localProofOutputs.mapLedgerWrites`, `proofRunnerOutputContract`, and the
redacted proof-output validation row with
`map-read-modify-lookup-evidence-binding-v1`,
`map-lookup-selected-value-proof-input`,
`map-lookup-membership-proof`, and
`map-lookup-selected-value-membership-binding` references. This is a
fail-closed contract only: read-modify output semantics remain blocked
under `blocked-map-output-semantics-not-lowered`.

2026-07-08 Midnight map-insert replay ownership follow-up: the
`verified-map-insert-success` replay entry argument is now typed-model
owned as `Generated_model.generated_map_insert_replay_scenario`. The
model owns the `account_key` declaration, exact 32-byte value, ABI
fixture name `generated-map-write-proof-output:assign`, entry boundary,
expected ledger write, and stable model IDs. The proof-runner replay
writer now routes the scenario through the shared ABI/model row adapter
instead of a map-insert-specific harness builder. This is replay
ownership only; map lookup and read-modify map writes remain blocked as
described below.

2026-07-08 Midnight Boolean-binary branch-return ownership follow-up:
the generated property harness now owns
`verified-boolean-binary-success` for the already-supported
`PURE-BOOLEAN-BINARY-OFFICIAL.choose_logic` source shape. The typed model
records six public `PIC 9` entry arguments, the nested
`LEFT-VALUE EQUAL RIGHT-VALUE AND (CHECK-VALUE IS GREATER THAN
FLOOR-VALUE OR BACKUP-VALUE EQUAL BACKUP-MATCH)` condition, `GOBACK
RETURNING LEFT-VALUE` / `GOBACK RETURNING FLOOR-VALUE` branch arms, and
the concrete replay values `7, 7, 1, 4, 9, 9` with expected `Uint<64>`
return `7`. The positive renderer parses and lowers the branch-return
shape, replay input generation uses the ABI/model row adapter for all
six redacted public arguments, proof-output generation derives the
return row from `proofPlan.localProofOutputs`, and retained wrapper/raw
replay exact-checks under production `cabol replay`. This is
MZK-P/PBT-G/H replay ownership for existing closed semantics, not a new
Boolean lowering feature.

2026-07-08 Midnight Field-equality branch-return ownership follow-up:
the generated property harness now owns
`verified-field-equality-success` for the already-supported
`PURE-FIELD-EQUALITY-OFFICIAL.run` source shape. The typed model renders
two public scalar Field arguments, `IF LEFT-FIELD EQUAL RIGHT-FIELD`,
and `GOBACK RETURNING LEFT-FIELD` / `GOBACK RETURNING RIGHT-FIELD`
branch arms. Replay uses equal decimal Field values (`42`, `42`) to
exercise the equality path, derives both redacted Field public rows from
`inputAdapterContract`, derives the Field return proof-output from
`proofPlan.localProofOutputs`, asserts scalar Field replay metadata, and
exact-recognizes wrapper/raw production `cabol replay` artifacts. This
is positive equality replay ownership for existing Field comparison
semantics; an asymmetric branch-direction scenario remains a separate
future coverage item.

2026-07-08 Midnight static vector length replay-ownership follow-up:
the generated property harness now owns
`verified-vector-length-success` for the already-supported
`PURE-VECTOR-LENGTH-OFFICIAL.run` source shape. The typed model renders
`ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`,
computes `OUT-LENGTH = LENGTH OF ALLOWED-KEYS`, and returns `3`.
Replay derives the redacted public entry row from `inputAdapterContract`
as `boundaryKind: vector`, `compactType: Vector<Bytes<32>>`,
`occursCount: 3`, `vectorElementType: Bytes<32>`,
`vectorElementKind: bytes`, and `payloadShape: vectorElements`; proof
output derives the `Uint<64>` return row from
`proofPlan.localProofOutputs`; production `cabol replay` exact-recognizes
both wrapper and raw artifacts. This is generated model/replay ownership
for existing source-level static vector `LENGTH OF` lowering, not new
dynamic vector or broad vector-generation semantics.

2026-07-08 Midnight static vector membership replay-ownership
follow-up: the generated property harness now owns
`verified-vector-includes-success` for the already-supported
`PURE-VECTOR-INCLUDES-OFFICIAL.run` source shape. The typed model renders
`ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`,
`ACCOUNT-KEY PIC X(32) USAGE IS OCTET-VECTOR`, and
`IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY` with Boolean `GOBACK RETURNING`
arms. Parser/lowerer assertions bind the source condition to
`allowed_keys.includes(account_key)`. Replay derives the vector and
needle rows from `inputAdapterContract`, validates
`Vector<Bytes<32>>` / `vectorElements` metadata plus the exact
`Bytes<32>` needle, derives the Boolean return proof output from
`proofPlan.localProofOutputs`, and production `cabol replay`
exact-recognizes both wrapper and raw artifacts. This is generated
model/replay ownership for existing static vector membership lowering,
not dynamic vector generation or broad vector semantics.

2026-07-08 Midnight static uint vector membership replay-ownership
follow-up: the generated property harness now owns
`verified-uint-vector-includes-success` for the already-supported
`Vector<Uint<64>>.includes(Uint<64>)` lowering path. The typed model
renders `NUMBERS PIC 9 OCCURS 3 TIMES`, `NEEDLE PIC 9`, and
`IF NUMBERS CONTAINS NEEDLE` with Boolean `GOBACK RETURNING` arms.
Parser/lowerer assertions derive the expected compact condition from the
model arguments as `numbers.includes(needle)`. Replay derives the vector
and needle rows from `inputAdapterContract`, validates
`Vector<Uint<64>>` / `vectorElements` metadata with `occursCount: 3`,
`vectorElementType: Uint<64>`, `vectorElementKind: uint`, and
`needle = 8`, derives the Boolean return proof output from
`proofPlan.localProofOutputs`, and production `cabol replay`
exact-recognizes both wrapper and raw artifacts for
`PURE-UINT-VECTOR-INCLUDES-GENERATED`. This is generated model/replay
ownership for existing static numeric vector membership lowering, not
dynamic vector generation or broad vector semantics.

2026-07-08 Midnight static Boolean vector membership replay-ownership
follow-up: the generated property harness now owns
`verified-boolean-vector-includes-success` for the already-supported
source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>.includes(Boolean)`
lowering path. The typed model renders
`FLAGS PIC BOOLEAN OCCURS 3 TIMES`, `NEEDLE PIC BOOLEAN`, and
`IF FLAGS CONTAINS NEEDLE` with Boolean `GOBACK RETURNING` arms.
Parser/lowerer assertions bind the source condition to
`flags.includes(needle)`. Replay derives the vector and needle rows from
`inputAdapterContract`, validates `Vector<Boolean>` / `vectorElements`
metadata with `occursCount: 3`, `vectorElementType: Boolean`,
`vectorElementKind: boolean`, and `needle = true`, derives the Boolean
return proof output from `proofPlan.localProofOutputs`, and production
`cabol replay` exact-recognizes both wrapper and raw artifacts for
`PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED`. This is generated model/replay
ownership for existing static Boolean vector membership lowering, not
dynamic vector generation or broad vector semantics.

2026-07-08 Midnight static uint vector indexed-read replay-ownership
follow-up: the generated property harness now owns
`verified-uint-vector-index-success` for the already-supported
`Vector<Uint<64>>[Uint<64>]` indexed-read lowering path. The typed model
renders `NUMBERS PIC 9 OCCURS 3 TIMES`, `INPUT-IDX PIC 9`,
`SELECTED-NUMBER PIC 9`, and
`MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER` before returning the
selected element. Parser/lowerer assertions bind the source read to a
typed `index-access` expression. Replay derives the vector and index
rows from `inputAdapterContract`, validates `Vector<Uint<64>>` /
`vectorElements` metadata with `occursCount: 3`,
`vectorElementType: Uint<64>`, `vectorElementKind: uint`, and
`input_idx = 2`, derives the `Uint<64>` return proof output `8` from
`proofPlan.localProofOutputs`, and production `cabol replay`
exact-recognizes both wrapper and raw artifacts for
`PURE-UINT-VECTOR-INDEX-GENERATED`. This is generated model/replay
ownership for existing static numeric vector indexed-read lowering, not
dynamic vector generation or broad vector semantics.

2026-07-08 Midnight generated replay identity-width follow-up: the
generated property harness now includes `PURE-IDENTITY-BYTES5-OFFICIAL`,
the first verified byte-vector `FUNCTION IDENTITY` replay that is not
`Bytes<32>`. Its model renders `SOURCE-VALUE` and `OUTPUT-VALUE` as
`OCTET-VECTOR LENGTH 5`, preserves the intrinsic-function source form,
owns the `0102030405` public entry-argument scenario, and projects the
return proof-output as `Bytes<5>`. The default proof-runner replay
matrix is now seventy-eight scenarios after the guarded delta, selected
branch, Boolean-binary branch-return, Field-equality branch-return,
static vector-length, byte-vector return, uint-vector return,
byte-vector membership, uint-vector membership, byte-vector indexed-read,
uint-vector indexed-read, and read-only ledger vector follow-ups, with
156 exact retained replay
entries.

2026-07-04 Midnight vector follow-up: `LINKAGE SECTION` elementary
`OCCURS N TIMES` arguments now carry static vector metadata through the
direct ZKIR handoff and the official IrSource writer. `LENGTH OF` over
such vectors lowers to a zero-proof-input `Uint<64>` constant. Static
`Vector<Bytes<N>>.includes(Bytes<N>)` now lowers in the official
IrSource success subset by scalarizing vector and needle chunks and
emitting a Boolean `includes-call-output`; membership branches with one
return arm and one `REJECT-TRANSACTION CODE ...` arm now lower to an
official assertion plus the surviving return output. Official replay
validation accepts and validates `value.vectorElements` recursively
against `occursCount` and element boundaries. Focused tests cover direct
metadata, official IrSource length and membership lowering, malformed
vector length/includes rows, vector membership return/reject
authorization branch polarities, replay vector validation, and verified
official-direct lifecycle promotion for both vector length and vector
membership plus vector indexed reads; bad-count and negative-index replay
inputs fail before proof-runner invocation. Source-level dynamic
`WORKING-STORAGE OCCURS` returns over statically materialized local
tables now also have verified official-direct lifecycle promotion: the
local table is lowered to finite `conditional` expressions, not public
vector support, and negative `input_idx` replay rows fail before
proof-runner invocation. A 2026-07-05 follow-up also promotes straight
source-level static public `Vector<Bytes<N>>` returns through verified
official-direct lifecycle replay by scalarizing the counted public vector,
carrying the returned declaration's `OCCURS` count into the return
boundary / ABI metadata, validating redacted `vectorElements` proof
outputs, and emitting one return output per field. Static public
`Vector<Uint<64>>` returns now follow the same official-direct path with
one 8-byte scalar proof input/output per occurrence and structured
integer `vectorElements` replay validation; negative integer vector
elements fail in the input adapter before proof-runner invocation.
Static public `Vector<Uint<64>>.includes(Uint<64>)` and
`Vector<Uint<64>>[Uint<64>]` reads now also promote by scalarizing each
occurrence as one 8-byte field, while keeping the existing indexed-read
range assertions. Static public `Vector<Field>` returns,
`Vector<Field>.includes(Field)`, and `Vector<Field>[Uint<64>]` reads now
join that official-direct subset using the native one-field 32-byte
scalar slot layout per occurrence or needle. A 2026-07-06 follow-up
promotes source-level `PIC BOOLEAN OCCURS` static public
`Vector<Boolean>` returns, `Vector<Boolean>.includes(Boolean)`, and
`Vector<Boolean>[Uint<64>]` reads through parsed CABOL official-direct
lifecycle replay. The parser accepts `PIC BOOLEAN` as a dedicated PIC
spelling in PIC mode; it does not add a global Boolean `USAGE`
constructor. Generic validation accepts the spelling only for
`MIDNIGHT-ZKIR-V1`; `CARDANO-UPLC-V3` emits `TARGET018`, and explicit
`USAGE` clauses on `PIC BOOLEAN` fail with `MIDNIGHT-TYPE-006`. Boolean
vectors scalarize to one one-byte proof field per occurrence or needle,
but the IrSource map and proof-input constraints now preserve the
semantic one-bit width; replay validation accepts only Boolean
`vectorElements`, and a non-Boolean element fails before proof-runner
invocation. The same source spelling now also covers scalar
`PIC BOOLEAN` public inputs in the checked-copy identity path:
`MOVE FUNCTION IDENTITY(FLAG) TO OUT-FLAG` followed by
`GOBACK RETURNING OUT-FLAG` lowers as
`identity<Boolean>`, emits one one-bit-constrained proof input,
promotes through verified official-direct replay for both `true` and
`false` Boolean inputs, and rejects a
non-Boolean replay payload with
`official-proof-runner-replay-missing-boolean` before proof-runner
invocation. The spelling now also has focused
declaration-initializer coverage: `VALUE TRUE` / `VALUE FALSE` parse as
COBOL-85-style Boolean operands, initialize source-level Boolean
constant wires with one-byte storage plus one-bit IrSource metadata, and
are type-checked by the same assignment rules, so `PIC 9 VALUE TRUE`
and `PIC BOOLEAN VALUE 1` fail with `MIDNIGHT-TYPE-002` instead of
being coerced or truncated.
The same `PIC BOOLEAN` storage spelling now also has focused
selected same-target ledger-write replay evidence under MZK-L: exhaustive
public `IF` disclosure into a Boolean ledger target lowers to
field-wise `cond_select`, keeps one-bit IrSource constraints, and
validates structured Boolean `ledgerWrites` proof-output payloads.
Malformed typed IR whose wire `type` disagrees with
`vectorElementType` is rejected during typed model validation before
IrSource emission. Data vectors, nested vectors, private vectors,
dynamically constructed vectors, broader Field usage, and general vector
return/scalarization shapes remain open.
Standalone scalarized
expression-level conditionals over public `Boolean`, exact `Bytes<32>`,
and native scalar `Field` values now also have synthetic-IR verified
official-direct lifecycle promotion, with `wire.expr.conditional` lowered
to field-wise `cond_select` and bad exact-width or out-of-range branch
inputs rejected before proof-runner invocation. Parsed source-level
`IF FLAG ... GOBACK RETURNING YES-FIELD ELSE ... NO-FIELD` over public
`ZK-FIELD-ELEMENT` / `COMPUTATIONAL-X` branch arms now uses the same
native one-slot Field layout for the two return arms, lowers the
`wire.branch` row to `cond_select` plus `output`, promotes through
verified official-direct replay for both the true and false branches,
and rejects out-of-range scalar Field branch-arm replay inputs before
proof-runner invocation. Public native scalar Field equality now also
lowers for the narrow `Field == Field` / `Field != Field` IrSource
shape. Verified lifecycle replay covers the source-level
`IF LEFT-FIELD IS EQUAL TO RIGHT-FIELD` and
`IF LEFT-FIELD IS NOT EQUAL TO RIGHT-FIELD` Boolean-return shapes, which
lower to `test_eq`, `not` for inequality, Boolean branch selection, and
a Boolean return with two 32-byte scalar Field proof inputs and local
scalar Field range validation. General Field/Data scalarization remains
open. Working-storage native scalar Field constants such as
`PIC 9(78) USAGE IS ZK-FIELD-ELEMENT VALUE 42` now initialize as
zero-input 32-byte `load_imm` constants, and decimal literals assigned
to Field targets, such as `MOVE 42 TO RESULT-FIELD`, are target-typed as
native scalar Field `wire.expr.uint-literal` rows. Both paths validate
against the pinned Compact v1 scalar range and fail closed for negative,
malformed, or over-modulus values before promotion. Parsed source-level
public scalar Field return/reject authorization branches now also
promote for the narrow `IF FLAG` shape with one immediate
`GOBACK RETURNING SOURCE-FIELD` arm and one immediate
`REJECT-TRANSACTION CODE ...` arm; both branch polarities emit an
authorization `assert` (with `not` for the inverted form), one native
32-byte return output, and local scalar Field replay range checks.
Straight-line source-level public scalar Field disclosed ledger writes
now also use the native one-slot layout for `MOVE PASSING-FIELD TO
CURRENT-FIELD WITH DISCLOSURE`, emit a v2 IrSource `ledger-write`
`output` with `fieldByteWidths: [ 32 ]`, promote through verified
official-direct replay, and reject negative or over-modulus scalar Field
replay inputs before proof generation. Selected same-target
path-sensitive Field ledger writes now use the same native one-slot
layout under `select-exhaustive-same-target-set-if-else-ledger-write-v1`:
the branch emits a `cond_select`, writes one `ledger-write` output with
`fieldByteWidths: [ 32 ]`, validates structured scalar Field proof
outputs, and promotes through verified official-direct replay for both
arms.

2026-07-08 Midnight selected branch replay-ownership follow-up:
generated proof-runner replay now owns the already-promoted selected
same-target ledger-write Boolean and exact `Bytes<32>` cases.
`BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL` renders `PIC BOOLEAN`
`CURRENT-FLAG` / `THEN-FLAG` / `ELSE-FLAG`, uses `selector=1`, and
validates a structured Boolean `ledgerWrites/current_flag` proof output.
`BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL` renders
`OCTET-VECTOR LENGTH 32` `CURRENT-KEY` / `THEN-KEY` / `ELSE-KEY`,
preserves byte-vector semantic domains in typed scenario values, and
validates the exact `Bytes<32>` branch proof output. The default
proof-runner replay matrix is now 78 scenarios after the later
Boolean-binary, Field-equality, static vector-length, byte-vector return,
uint-vector return, byte-vector membership, uint-vector membership,
byte-vector indexed-read, uint-vector indexed-read, and read-only ledger
vector replay ownership
follow-ups; retained replay-file and production `cabol replay` validation
cover 78 wrappers plus 78 raw artifacts, with 156 exact replays and zero
generic entries.

2026-07-04 Midnight packed byte-split follow-up:
`SLICE-BYTES(1, 1, SOURCE-VALUE)` over a fixed public `Bytes<N>` /
`OCTET-VECTOR LENGTH N` argument now has a narrow official IrSource
path. The public input is scalarized as one proof input per byte with
`bindingKind: "public-input-byte-split"`, the selected byte is recorded
as a `slice-output` with field width `[1]`, and the source-level replay
fixture promotes through the verified official-direct lifecycle. Static
multi-byte packed slices that cut across canonical field chunks now use
the same representation: the promoted `SLICE-BYTES(2, 2, SOURCE-VALUE)`
fixture over exact `OCTET-VECTOR LENGTH 5` returns a `Bytes<2>` value as
two one-byte proof fields `[1, 1]`, validates exact replay width, and
promotes through verified replay. Runtime fixed-byte indexed reads now
also use this byte-split proof input layout for one-byte public reads:
`SOURCE-BYTES(INPUT-IDX)` over an exact `OCTET-VECTOR LENGTH N` argument
lowers to range assertions, finite `test_eq` / `cond_select` selection,
an `index-access-output` with field width `[1]`, and verified replay
promotion; negative indexes and wrong exact byte widths fail before
proof-runner invocation. Static public fixed-byte concat now has the
same byte-split path when byte-splitting is the complete representation:
`OCTET-VECTOR LENGTH 2` plus `OCTET-VECTOR LENGTH 3` into
`OCTET-VECTOR LENGTH 5` is carried as five one-byte proof fields and
promotes through verified replay. Byte-split fixed-byte layouts now also
propagate through copy-only local chains before concat: a public
`PART-A` copied by `FUNCTION IDENTITY(PART-A)` and `MOVE` into
`LEFT-COPY` remains `[1, 1]`, then joins public `PART-B` as a split
`Bytes<5>` output through verified replay. Fixed `LENGTH OF PART-A` and
static `SLICE-BYTES(1, 1, PART-A)` side consumers are now
layout-compatible with that byte-split path because they lower to an
exact `Uint<64>` constant and direct one-byte copies, respectively, and
do not require canonical byte-field memory; the verified replay fixture
covers the combined length-plus-slice-plus-identity-concat shape.
Dynamic/private slices, true byte packing, non-copy local packed concat,
and mutable merge/indexing shapes remain blocked/open.

2026-07-06 Midnight fixed-byte `INSPECT REPLACING` official-direct
follow-up: the parsed source-level shape
`MOVE PASSING-TEXT TO TEXT-DATA` followed by
`INSPECT TEXT-DATA REPLACING ALL SEARCH-BYTE BY REPLACEMENT-BYTE` and
`GOBACK RETURNING TEXT-DATA` now reaches the official IrSource success
subset. The emitter preserves the sequential local assignment by
allowing same-target nondisclosure `wire.assign` updates only for
internal assignment chains, evaluates the replacement expression at the
assignment use site, byte-splits the public `PASSING-TEXT` input into
five one-byte proof fields, and carries the reconstructed `Bytes<5>`
return as `[1, 1, 1, 1, 1]`. Verified official-direct replay now covers
the fixture with `test_eq`, `cond_select`, `copy`, generated official
binary/proof artifacts, and proof-runner output validation. This is not
general mutable SSA versioning: broader mutable local merge/indexing
shapes remain open. Straight-line source-level fixed-byte
`INSPECT ... TALLYING` over public bytes now also reaches the official
IrSource success subset: the emitter byte-splits the public `PIC X(5)`
text into five one-byte proof fields, uses finite `test_eq` /
`cond_select` chains for the bounded counter increments, returns the
counter as `Uint<64>`, and promotes through verified proof-runner replay
plus generated replay-schema coverage. Public `Uint<64>` guarded
arithmetic now also has narrow source-level IrSource paths when a
preceding `REJECT-TRANSACTION` guard pins the same public input/reference
family to a small finite range. The generated-property harness owns the
`IDX + 1` and `IDX - 1` shapes through
`PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
`verified-uint64-guarded-increment-success`, `idx=2`, return `3`, plus
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL`,
`verified-uint64-guarded-decrement-success`, `idx=2`, return `1`, and a
shared `IDX-RANGE` guard assertion. The decrement twin also keeps focused
Midnight positive and wide-range blocker coverage. The direct emitter now
also accepts positive literal deltas such as `IDX + 2`, `2 + IDX`, and
`IDX - 2` under the same finite-range cap, lowering the guard assertion
first and using finite `test_eq` / `cond_select` muxes for the bounded
add/subtract-delta value. Wide guarded ranges such as `IDX <= 300` and
other runtime arithmetic still fail closed with the unsigned arithmetic
range-policy blocker. Dynamic-loop tallying keeps the separate
`official-irsource-source-dynamic-inspect-tallying-not-lowered` blocker.

2026-07-04 Midnight replay/proof schema follow-up: replay and
proof-output value rows now carry stable redacted payload-shape metadata.
The backend classifies `bytesHex`, `integer`, `boolean`,
`vectorElements`, `mapEntries`, and `valueRef`, emits
`payloadShape`, `payloadShapeStatus`, `payloadValueFields`,
`payloadValueFieldCount`, and `payloadValueRefStatus`, and reuses the
same classification for replay inputs, witness returns, proof-output
return values, ledger writes, and map ledger-write key/value payloads.
Ambiguous `valueRef`+value and multi-kind payloads keep the existing
fail-closed replay/output diagnostic codes, while summaries remain
redacted and do not echo raw witness bytes, map keys, map values, or
proof outputs.

2026-07-04 Midnight proof-output semantic digest follow-up: proof-output
return values, scalar ledger writes, and map ledger-write key/value
payloads can now carry optional expected semantic value digests in the
proof-output contract. Validation computes an internal SHA-256 digest of
the normalized accepted payload fingerprint only after ordinary schema
validation succeeds. Normalized semantic fingerprints now recurse through
validated `vectorElements` and `mapEntries`, so vector-valued proof-output
map keys can be digest-redacted and duplicate-checked instead of being
classified as unfingerprintable. The check rejects missing/unsupported
digest algorithms, rejects mismatches with stable
`official-proof-runner-output-semantic-value-*` codes, and records
redacted presence/algorithm/match-status metadata without echoing digest
strings or raw low-cardinality values. This is still a local contract
check; final binding to the real runner's proof-output format remains
open.

2026-07-05 Midnight MZK-O diagnostic follow-up: official-text staging
for `wire.map-insert`, `wire.display`, and `wire.reject` no longer falls
through the generic IrSource opcode blocker when those operation rows are
not part of an already-lowered assertion/write shape. At that point,
disclosed and non-disclosed map insert operation rows failed closed with
`official-irsource-map-insert-semantics-not-lowered`; the 2026-07-07
assignment-insert slice supersedes that for straight-line disclosed
assignment inserts. Public diagnostic
`DISPLAY` rows now remain in the official-text/raw diagnostic sidecars but
lower as IrSource no-ops, so they no longer carry
`official-irsource-display-diagnostic-not-lowered`.
Branch-guard `REJECT-TRANSACTION` promotion remains the conditional
assertion path, and unskipped standalone `REJECT-TRANSACTION` rows now
lower to `load_imm "00"` plus `assert`, preserving `wire.reject` source-map
provenance. Malformed reject rows still fail before lowering through the
payload validator (`official-encoder-payload-missing` /
`official-payload-field-missing`). Unknown serialized
wire opcodes now keep the typed-model `official-wire-opcode-unknown`
classification, preserve the observed opcode in the scope blocker, and no
longer report the legacy `unsupported-wire-opcode:*` or generic IrSource
opcode fallback. Known cryptographic helper function-call rows such as
`sha_256(...)` and BLS12-381 helper rows such as
`bls12_381_g1_equal(...)`, `bls12_381_mulMlResult(...)`, and
`BLS12-381-FINALVERIFY(...)` now keep the typed official-text handoff
but fail closed in the IrSource candidate layer with
`official-irsource-crypto-helper-semantics-not-pinned:<name>` until the
official builtin/proof semantics are pinned.
Raw `USAGE DATA` values that reach the official IrSource boundary no
longer fall through generic `official-irsource-type-unsupported` or
`official-irsource-wire-memory-unbound` failures: raw Data identity
flows now report
`official-irsource-data-identity-semantics-not-lowered`, and raw Data
return/ledger boundary flows report
`official-irsource-data-boundary-semantics-not-lowered`. Staged
`CALL "data-constr-*"` extraction remains governed by the existing
`official-irsource-data-constr-*` blockers and proof-input staging rows.

2026-07-07 Midnight disclosed `MAP-OF` assignment insert follow-up:
straight-line `MOVE value TO MAP-NAME(KEY) WITH DISCLOSURE` rows now
promote beyond the map-output semantic blocker. The direct IrSource
candidate lowers the key and value expression wires as ordinary v2
`output` instructions, labels them `map-ledger-write-key` /
`map-ledger-write-value` in the source map, and records map grouping
metadata (`mapName`, map operation/source/semantics, promoted status, and
the structured-output policy) so downstream tooling can reassemble the
single `mapLedgerWrites` proof-output row. Boundary and proof-output
contract rows for non-read-modify map assignment now use
`promoted-map-output-insert-v1` plus
`accept-structured-map-insert-outputs-v1`; disclosed `ADD` / `SUBTRACT`
read-modify map updates now carry explicit
`mapReadModifyEvidenceStatus`,
`mapReadModifyOldValueStatus`, required-evidence, promotion-blocker, and
IrSource-blocker metadata while remaining blocked under
`blocked-map-output-semantics-not-lowered` and
`official-irsource-map-insert-read-modify-semantics-not-lowered`.
The required-evidence list is `mapLookupEvidence`,
`map-lookup-selected-value-proof-input`, `map-lookup-membership-proof`,
and `map-lookup-selected-value-membership-binding`; this documents the
old-value/membership proof obligations without pretending those
obligations are lowered yet.
Non-disclosed or non-ledger map insert rows now fail closed with precise
IrSource blockers such as
`official-irsource-map-insert-disclosure-required` and
`official-irsource-map-insert-ledger-write-required` rather than the old
catch-all map-insert blocker.

2026-07-05 Midnight MZK-G/O unit-completion follow-up: pure
`EXIT-CIRCUIT` / bare `GOBACK` circuits with return type `[]` now
promote through verified official-direct replay. The `wire.return-unit`
row remains present in the official-text AST and direct handoff
artifacts, while IrSource lowering emits the closed zero-input,
zero-instruction program (`num_inputs: 0`, `instructions: []`) plus an
explicitly empty memory layout/map. The serializer candidate-input gate
now admits that empty IrSource shape only when the typed official-text
AST is a one-instruction `wire.return-unit` circuit with return type
`[]`; other empty IrSource candidates remain invalid. Focused lifecycle
fixtures cover both `EXIT-CIRCUIT` and bare `GOBACK`, validate zero
replay inputs and zero proof/return outputs, and promote to
`officialZkir: true` / `rawZkirEmitted: true` under verified fake-tool
pins without inventing an IrSource no-op instruction.

2026-07-05 Midnight MZK-O source-shape blocker follow-up: official
IrSource candidate readiness now has an additional source-shape blocker
layer computed from the lowered Midnight IR before the typed official
text model is serialized. Bounded dynamic `PERFORM VARYING` and
`PERFORM UNTIL` marker rows, dynamic nested `EXIT PERFORM` control,
dynamic-loop `STRING` delimiter/pointer handling, dynamic-loop
`UNSTRING` delimiter/pointer handling, and dynamic-loop `INSPECT`
tallying/replacing shapes now keep official text/direct handoff artifacts
intact but force `officialIrSourceJsonCandidateReady: false` with named
`official-irsource-source-*` blockers until those source semantics are
explicitly promoted. This does not block the already-promoted
source-level local materialized `WORKING-STORAGE OCCURS` finite
conditional return path, which has verified official-direct replay
evidence and does not rely on dynamic `PERFORM` marker rows.
Fixed source `SEARCH` / `SEARCH ALL` over statically counted local
`OCCURS` tables now promotes through official IrSource when the unrolled
branch tree only selects non-disclosed `WORKING-STORAGE` assignment
results and then returns the selected value. The recursive branch
selection lowerer emits field-wise `cond_select` rows, records
`bindingKind: "branch-selected-working-assignment-output"`, and removes
the generic search-unrolled and mutable-branch source blockers for that
closed shape. SEARCH table reads materialized through finite dynamic
conditionals still fail closed with
`official-irsource-source-search-dynamic-table-materialization-not-lowered`.
Straight-line source-level fixed-byte `INSPECT ... TALLYING` now promotes
through official IrSource when the count is a compiler-bounded public
byte scan with a local `Uint<64>` counter. The lowering uses byte-split
public inputs and bounded `+ 1` counter selection instead of enabling
general runtime arithmetic; dynamic-loop tallying remains source-shape
blocked.
Straight-line fixed-width runtime `STRING` and `UNSTRING` source shapes,
including bounded `WITH POINTER` forms, now promote for the first narrow
official IrSource subset.
The direct-plan expression parser now treats `slice<N>(...)` as a child
when it is followed by an enclosing indexed read or binary operator. This
keeps nested shapes such as `slice<3>(source_value, 1)[input_idx]` and
runtime delimiter guards such as `slice<1>(source_value, 0) == delim`
typed as `index-access` / `binary-op` parent nodes with structured slice
children, instead of misclassifying the whole expression as a malformed
slice and blocking direct handoff readiness.
The emitter tracks fixed byte constants through local references and
byte bindings, falls back to declaration constants when necessary, emits
constant `slice-output` chunks for delimiter-selected prefixes, and
keeps delimiter and pointer checks as explicit `test_eq` / `assert`
rows. Verified official-direct replay covers delimiter-only
`STRING SOURCE-VALUE DELIMITED BY DELIM` returning the selected prefix
and delimiter-only `UNSTRING SOURCE-VALUE DELIMITED BY DELIM` followed
by byte reconstruction. Focused backend coverage now additionally proves
source-level runtime `STRING ... WITH POINTER` and
`UNSTRING ... WITH POINTER` reach official IrSource readiness with
conditional selection, byte slices, pointer assertions, and return
boundaries. The generated property harness owns the two delimiter-only
cases and the two bounded pointer cases in the typed model, positive
renderer, parser/lowerer intent guard, replay-schema property, and
replay determinism property as `verified-runtime-string-delimiter-success`,
`verified-runtime-unstring-delimiter-success`,
`verified-runtime-string-pointer-success`, and
`verified-runtime-unstring-pointer-success`. Dynamic-loop
delimiter/pointer marker rows keep their dynamic source-shape blockers.
Source `IF` / `EVALUATE` / `EVALUATE MATCHING` shapes that assign
`WORKING-STORAGE` state in branch arms and later return, display, or
write that branch-merged value now also keep direct/raw handoff readiness
while blocking official IrSource readiness with
`official-irsource-source-mutable-branch-state-merge-not-lowered`, except
for the narrow value-select shapes whose arms contain only non-disclosed
assignments, generated nested fixed-SEARCH branch trees, or local display
no-ops over compatible `WORKING-STORAGE` target sets and whose assignment
sources either avoid that target set or read only their own target's
pre-branch value. Ordinary public `EVALUATE` joins now use the same
recursive selection lowerer, including `WHEN OTHER` and non-exhaustive
forms where a missing arm preserves the target's pre-branch working
value. Those promoted shapes lower each scalarized field with
`cond_select` and record
`bindingKind: "branch-selected-working-assignment-output"`. Verified
official-direct proof-runner replay now covers both the original
same-target `IF` selection and the ordinary `EVALUATE` selection: the
EVALUATE replay supplies `MODE-IN = 3`, validates one structured return
output, emits `.zkir` / `.bzkir` / key / proof / verification artifacts,
and keeps the mutable-branch source blocker absent. Mixed regression
coverage proves a promoted EVALUATE cannot hide an unrelated unsupported
mutable branch join or unrelated dynamic SEARCH materialization blockers.
This does not block already-promoted branch-return/reject, selected
same-target ledger-write, vector, fixed-byte index, or local materialized
`OCCURS` return shapes that do not rely on broader mutable local state
joins. It also does not promote `EVALUATE MATCHING` mutable joins,
cross-target working-assignment dataflow, path-sensitive ledger writes,
or generic SSA conversion.

2026-07-05 Midnight MZK-N contract-reject follow-up: the versioned
`contractInterface` object now projects declared
`REJECT-TRANSACTION CODE ...` branches as machine-readable rows in the
standalone ABI, manifest, and proof artifact index. These rows preserve
the legacy rejection entry code/reason/location while also exposing
`machineDiagnostics` / `machineDiagnosticCount`, stable
`MIDNIGHT-CONTRACT-REJECT` machine code, `contractRejectCode`,
target/backend/contract/circuit/source metadata, source location, ABI
artifact location, public-metadata redaction status, and human message.
Because this is static interface metadata, not an observed replay
failure, rows explicitly carry
`diagnosticKind: "declared-contract-reject-point"`,
`observationStatus: "declared-not-observed"`, and
`observedFailure: false`.

2026-07-05 Midnight MZK-N observed contract-reject follow-up:
proof-runner replay now distinguishes verifier rejection from an
observed contract branch. A verifier output with
`failurePhase: "contract-reject"` and a non-empty `contractRejectCode`
now yields `verifierResult.status: "contract-rejected"`,
`proof-runner-contract-rejected` runner status, replay artifact machine
rows with `phase: "contract-reject"`, stable
`MIDNIGHT-CONTRACT-REJECT` code,
`diagnosticKind: "observed-contract-reject"`, `observedFailure: true`,
and the authored reject code. Focused unit coverage and generated
property replay coverage both assert this path remains separate from
static declared `contractInterface` rows, which continue to carry
declared-not-observed markers.

2026-07-05 Midnight MZK-N manifest/proof-index proof-runner projection:
`contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
now include an additive `officialDirectProofRunnerMachine` object. It
names `contract.midnight-proof-runner-replay.json` and projects
`machineStatus`, `machineDiagnostics`, and `machineDiagnosticCount` from
the same proof-runner replay classifier used by the standalone replay
artifact. The redacted `officialDirectProofRunner` object is unchanged,
and `officialDirectProofArtifacts.machineDiagnostics` remains scoped to
stale official proof/source-map artifact lifecycle rows. Generated
replay-schema properties now assert manifest/proof-index projection
parity across the full deterministic replay scenario set.

2026-07-07 Midnight external proof-runner lifecycle hardening:
official-direct replay compiles now reuse the same-compile
proof-runner preflight version probe when the runner command and version
argument are unchanged. The proof-runner contract and standalone
`contract.midnight-proof-runner-replay.json` artifact expose
`versionProbeReuseStatus` and `versionProbeReused`, distinguishing fresh
preflight probes from replay passes that reuse that exact probe result.
The focused external lifecycle test covers both the fresh preflight state
and verified replay reuse state.

2026-07-05 Midnight MZK-Q LSP proof-runner navigation follow-up:
`cabol.compileToMidnight` in-memory previews keep filesystem writes and
official toolchain invocation disabled, but `midnightPreviewSummary` now
contains a preview-only `officialDirectProofRunnerMachine` object with
not-run machine status and empty diagnostics. The
`officialProofRunnerReplay` block also names
`officialDirectProofRunnerMachine`, the manifest and proof-index artifacts
that contain the filesystem projection, and the exact machine-status,
machine-diagnostics, and machine-diagnostic-count JSON paths. This is
navigation/status metadata only; it does not run the proof runner from
LSP preview mode.

2026-07-05 Midnight MZK-Q CLI summary follow-up:
`cabol compile --midnight-summary-json` now emits a compact
`cabol-midnight-cli-summary` JSON object to stdout after Midnight
artifact generation, while diagnostics and ordinary "Wrote Midnight
artifacts" messages remain on stderr. The same opt-in flag is carried
through `cabol batch` and watch-triggered batch commands. The summary is
derived from `contract.midnight-artifacts.json`, records sha256 status
rows for the manifest, proof index, ABI, replay, comparison, and
diagnostics artifacts, and names the manifest/proof-index locations of
`officialDirectProofRunnerMachine.machineStatus`,
`officialDirectProofRunnerMachine.machineDiagnostics`, and
`officialDirectProofRunnerMachine.machineDiagnosticCount`. Cardano UPLC
compiles reject the flag with `MIDNIGHT-SUMMARY-001` instead of mixing a
Midnight-only summary with UPLC output.

2026-07-05 Midnight MZK-Q proof-file discovery follow-up:
`contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
now include a `proofFileDiscovery` object. It records Compact-managed
`zkir/` and `keys/` proof-file paths, official-direct
`direct-zkir/official/` text/source-map/binary/prover/verifier paths,
per-file status JSON paths back into `proofArtifactStatus` and
`officialDirectProofArtifacts`, stale-artifact metadata, and the
proof-runner replay/machine-summary JSON paths. The opt-in CLI summary
forwards this field from the manifest. LSP Midnight previews now expose a
preview-only `proofFileDiscovery` object with the same planned path
families but explicit no-filesystem/no-toolchain status, so editors can
show future proof-file locations without writing artifacts.

2026-07-05 Midnight MZK-Q LSP official proof-artifact parity follow-up:
`midnightPreviewSummary` now also includes an exact-name
`officialDirectProofArtifacts` preview object. It mirrors the
manifest/proof-index field name while using a preview-specific format and
explicit `not-written-lsp-preview`, `not-scanned-lsp-preview`, and
`not-invoked-lsp-preview` statuses. The object exposes planned
per-circuit official text/source-map/binary/prover/verifier artifact rows,
required artifact names, proof-runner status placeholders, and empty
machine diagnostics without reading the filesystem, invoking an official
proof tool, or marking any artifact present/trusted.

2026-07-05 Midnight MZK-Q artifact staleness summary follow-up:
`contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
now include `artifactStalenessSummary`, and `--midnight-summary-json`
forwards it from the manifest. The summary separates
Compact-managed `zkir/`/`keys/` artifacts, digest-bound candidate direct
artifacts, and official-direct `direct-zkir/official/` artifacts.
Candidate direct files are confirmed stale only when a present file no
longer matches CABOL's current expected digest; official direct files are
confirmed stale through the existing official lifecycle/trust boundary;
Compact-managed files are reported separately as potential stale only
when present without a successful current managed toolchain run. LSP
Midnight previews expose the same family taxonomy as
`artifactStalenessSummary` with explicit `not-scanned-lsp-preview`
status and no filesystem reads.

2026-07-06 Midnight MZK-Q map lookup evidence summary follow-up:
`officialDirectText` summaries now include
`mapLookupEvidenceLoweringSummary`, a public, redacted projection of the
candidate IrSource `mapLookupEvidenceLowering` rows. The summary records
format/version, `MIDNIGHT-ZKIR-V1`, absent/present status,
`officialZkirPromoted: false`, row and blocked-row counts, affected
circuits, candidate blocker codes, a fixed
`fail-closed-until-official-map-membership-semantics` promotion policy,
and per-row proof-boundary flags such as selected-value proof input,
snapshot-root proof input, selected-entry commitment assertion,
duplicate-key adapter policy, and the staged membership proof witness
binding.
It deliberately does not echo replay payloads, map entries, selected key
bytes, selected values, witness data, or generated proof artifacts. The
CLI summary now forwards `officialDirectTextArtifact` /
`officialDirectText` from the manifest and names
`artifactNavigation.officialDirectText` plus the matching
`artifactStatus.officialDirectText` SHA-256 status row; LSP Midnight
previews expose the same summary in-memory without filesystem writes or
official toolchain invocation.

2026-07-07 Midnight MZK-K membership proof materialization slice:
valid map lookup replay now materializes a fourth adapter-derived
`derivedProofInputs` row with derivation kind
`map-lookup-membership-proof`. The row is a redacted proof witness, not
a replay-supplied public payload, and is materialized only when the
replay adapter has both a valid snapshot-root commitment and selected-entry
commitment material. Replay-supplied `derivedProofInputs`,
`mapLookupEvidence`, `membershipProof`, and
`selectedValueMembershipBinding` payloads remain rejected as
proof-semantic spoofing. IrSource `mapLookupEvidenceLowering` rows now
report `membershipProofInputBound: true`,
`membershipProofWitnessInputMaterialized: true`,
`membershipProofBound: false`,
`membershipProofStatus:
adapter-membership-proof-witness-input-materialized`, and remove
`official-irsource-map-lookup-membership-proof-missing` from well-typed
map lookup candidate blockers. Map lookup still does not promote:
official membership proof constraints remain blocked as
`official-irsource-map-lookup-membership-proof-constraints-not-lowered`,
`selectedValueMembershipBindingStatus` remained
`blocked-map-membership-proof-not-lowered`, and the selected-value
membership blocker remained
`official-irsource-map-lookup-selected-value-membership-binding-missing`
until the follow-up boundary slice below.

2026-07-07 Midnight MZK-K selected-value membership binding boundary
slice: valid map lookup replay now materializes a fifth redacted
adapter-derived `derivedProofInputs` row with derivation kind
`map-lookup-selected-value-membership-binding`. It is a proof-witness
boundary row, not replay-supplied proof material, and is emitted only
after selected-value proof input, selected-entry commitment, and
membership-proof witness rows are all materialized. IrSource
`mapLookupEvidenceLowering` rows now report
`selectedValueMembershipBindingInputBound: true`,
`selectedValueMembershipBindingWitnessInputMaterialized: true`, and
`selectedValueMembershipBindingBound: false`; the old well-typed
`official-irsource-map-lookup-selected-value-membership-binding-missing`
blocker is replaced by
`official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered`.
Map lookup still does not promote: both official map membership proof
constraints and selected-value membership binding constraints remain
unlowered.

2026-07-06 Midnight MZK-Q LSP artifact-navigation parity follow-up:
`midnightPreviewSummary` now includes additive `artifactNavigation` and
`artifactStatus` objects matching the CLI summary's artifact names. The
navigation object names the manifest, proof index, ABI, official text
candidate, direct comparison, diagnostics, proof-runner replay, machine
summary paths, and official/direct raw artifact directories. The status
object keeps the same top-level artifact keys but marks every row
`not-written-lsp-preview`, `present: false`, and
`filesystemArtifactsWritten: false`, with no content digest, because LSP
preview mode still does not write artifacts or invoke the official
toolchain. The older `officialArtifacts` preview field remains for
compatibility.

2026-07-01 bank cheque follow-up: the cheque theorems now carry explicit
successful `VERIFY-ED25519-SIGNATURE` premises, and the local prep-CEK
patch handles `SerializeData`, `VerifyEd25519Signature`, and
`Blake2b_224` as compact residuals. Bank-11 built `Prepared`,
`Obligations`, and `Diagnostics`, while `CabolBlaster.Theorems` timed
out after 1200s. A prior bank-12 run built `Prepared` in 288s plus
`Obligations` and `Diagnostics`, while `CabolBlaster.Theorems` timed
out after 1200s. After the symbolic list residualization follow-up,
bank-13 also built `Prepared`, `Obligations`, and `Diagnostics`, while
`CabolBlaster.Theorems` timed out after 1200s. At that checkpoint, these
cheque fixtures were open at theorem-side proof-search scale, not at
source Blasterization; the Bank-11 closure note below supersedes its part
of this status.

2026-07-02 bank-11 pruning follow-up: the unbound-key cheque theorem now
drops proof-only config-reference, victim-owner mirror, attacker-key
mirror, and bank-continuation-lovelace assumptions plus matching unused
metadata. It keeps the runtime cheque amount/key/signature, bank input
presence, account balance transition, owner preservation, and attacker
payout shape. A fresh `/tmp/cabol-bank11-lower-bound-fields` run rebuilds
`Prepared`, `Obligations`, and `Diagnostics` for a nonrecursive
94,262-byte / 1,152-line / 181-builtin profile after the account datum
witnesses were lowered to `COUNT AT LEAST 1`; the generated theorem has
12 source hypotheses and 250 lines. Warmed `CabolBlaster.Theorems` still
times out after 300s. A later bank-input witness pass changed the bank
input premise from exact `COUNT 1` to `COUNT AT LEAST 1`, matching the
runtime `WS-BANK-INPUTS < 1` guard. A fresh
`/tmp/cabol-bank11-bank-input-lower-bound` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` with the same nonrecursive profile and
the same 12-source-hypothesis / 250-line theorem shape; the bank-input
hypothesis is now lower-bound. Warmed `CabolBlaster.Theorems` still times
out after 300s; later optimizer splits supersede this as an
optimizer/proof-shape classification.

2026-07-05 bank-11/12/13 indexed-slot follow-up: the cheque theorem
sources now keep exact account input/output counts aggregate, but use
concrete slot predicates for the bank input (`INPUT 0`), account input
datum fields (`INPUT 1`), account continuation datum fields (`OUTPUT 0`),
and attacker payout (`OUTPUT 2`). Fresh
`/tmp/cabol-bank11-13-indexed-slot-proof` generated projects rebuild
`Prepared`, `Obligations`, and `Diagnostics` for bank-11, bank-12, and
bank-13 under `BLASTER_LAKE_PREP_CEK=1`; the generated theorem modules
project indexed input, datum-field, and output/payout facts. This closed
the remaining cheque source-witness co-location cleanup, but at that
checkpoint it did not close strict proofs; Bank-12/13 stayed on the
existing optimizer/proof-shape track. That status is superseded by the
Bank-12/13 closure below.

2026-07-03 bank-11 cheque/source simplification probe: the same
`/tmp/cabol-bank11-bank-input-lower-bound` scratch theorem added a
post-structural-split `try simp` over the current-redeemer, datum-field,
signature, and account-balance-equation facts (`hSource1` through
`hSource4`, `hSource12Eq`, and the matching datum/redeemer
valid-context facts) before the final `blaster`. The edit elaborated and
replayed `Prepared`, but warmed `CabolBlaster.Theorems` still timed out
under a 180s shell cap. A warmed `CabolBlaster.Optimize` diagnostic on
the same generated obligations also timed out under 120s. Do not promote
post-split cheque/source `simp` as a standalone Bank-11 fix; treat the
next Bank-11 pass as optimizer/proof-shape work, not missing source
Blasterization or a trivial source-fact simplification.

2026-07-03 bank-11 witness-join probe: a fresh
`/private/tmp/cabol-bank11-witness-join` run rebuilt Bank-11 with
`BLASTER_LAKE_PREP_CEK=1`; `Spec`, `Prepared`, `Obligations`, and
`Diagnostics` all pass. A trace-only theorem copy showed the relevant
post-split proof state is still four broad branches with disjunctive
input/output datum witnesses. A scratch theorem that copied and
destructured the account-input and account-output datum witnesses
(`hSource7`, `hSource9`, `hSource10`) before the generated structural
tail needed `set_option maxHeartbeats 0` and then timed out under a 600s
wall cap; a 30s pipefail rerun returned `exit=124`. Do not promote
witness-copy destructuring as the Bank-11 fix.

2026-07-04 bank-11 input/output proof-shape probes: a scratch
`/tmp/cabol-bank11-bank-input-lower-bound` theorem added local
bank/account script-hash disjointness, split the Bank-11 bank/account
input contradiction, and cleared the proof-only account-input datum and
attacker-payout witnesses before the output/final tail. It replayed
`Prepared` and entered
`CabolBlaster.TheoremsInputContradictionClearUnused`, but timed out under
a 600s wall cap. A second scratch theorem in
`/private/tmp/cabol-bank11-witness-join` drove the output side from the
exact account-output count witness (`hSource8`) and copied/destructured
only the account-output balance/owner datum witnesses (`hSource9`,
`hSource10`) after output-list splitting. It also replayed `Prepared`
and timed out in `CabolBlaster.TheoremsOutputSlot` under a 600s wall cap.
Do not promote input-role contradiction, unused source clearing, or
selected account-output witness co-location alone as the Bank-11 fix.

2026-07-04 bank-11 fresh strict/optimizer recheck: a fresh
`/tmp/cabol-bank11-current-proof/bank-11-cheques.blaster` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake cap
rebuilt the current nonrecursive 94,262-byte / 1,152-line / 181-builtin
profile. `Spec`, prep-CEK `Prepared`, and `Obligations` built; strict
`CabolBlaster.Theorems` timed out after the full 1200s cap. Direct warmed
`CabolBlaster.Optimize` then timed out under a 900s shell cap and left no
`Optimize.olean`. At that checkpoint Bank-11 was optimizer/proof-shape
scale after successful preparation and obligations, not missing source
Blasterization or final-SMT-only work.

2026-07-05 bank-11 guarded bounded-tail theorem follow-up: a fresh
`/tmp/cabol-bank11-current-head-proof/bank-11-cheques.blaster` run first
exposed malformed generated theorem splitting (`too many variable names
provided`, then unknown optional `outputData2`/`outputData3` locals).
The theorem generator now guards bounded tail renames and extra output
record/address/datum destructuring. Replaying the patched workdir at
`/tmp/cabol-bank11-guarded-tail-proof/bank-11-cheques.blaster` builds
`Prepared` and `Obligations`; `CabolBlaster.Theorems` got past the bad
local-name errors and stopped at a deterministic `whnf` heartbeat at
the theorem proof state after 21s. At that checkpoint Bank-11 was
proof-shape work, not a malformed generated-theorem failure.

2026-07-05 bank-11 split-fact narrowing follow-up: the theorem generator
now keeps the attacker-payout `cabolOutputAddressMatches` fact out of the
early script-info and bounded output-list split-time `simp` calls for the
non-indexed multi-input / three-output address-payout shape, while still
using that fact in later record/datum/redeemer simplification. The
patched `/tmp/cabol-bank11-list-split-patched/bank-11-cheques.blaster`
workspace rebuilds `Prepared` and `Obligations`; default
`CabolBlaster.Theorems` still hits the 200k-heartbeat `whnf` limit at
the theorem declaration. A scratch high-heartbeat trace module builds in
63s with six residual `have x` goals and 6,161 log lines; a matching
high-heartbeat strict theorem still times out under a 300s cap. Bank-11
therefore remains open, but the split-time theorem layout is smaller.

2026-07-06 bank-11 final-goal `dsimp` scratch: replaying
`/tmp/cabol-bank11-redeemer-narrow/bank-11-cheques.blaster` with a
trace-only `dsimp` immediately after
`unfold cabolBlasterDiagnostic_attacker_cheque_key_can_spend_victim_account_goal`
removed the generated `have x := ctx` wrapper but left the same six
residual `isSuccessful` goals across the 1/2 input by 1/2/3 output
branches (`/tmp/cabol-bank11-redeemer-narrow-dsimp-trace.log`, 4,646
lines). A matching high-heartbeat strict theorem with the same `dsimp`
produced only startup warnings under a 360s shell cap and no
`TheoremsHighHB.olean`. Do not promote theorem-local `dsimp` as a
Bank-11 fix; the remaining work is still a prepared-residual/final
theorem bridge.

2026-07-06 bank-11 script-hash disjointness scratch: a scratch helper in
`/tmp/cabol-bank11-redeemer-narrow/bank-11-cheques.blaster` proves that
one resolved `TxOut` cannot simultaneously match the fixed bank and
account script hashes. Splicing that helper before first-input
destructuring in `CabolBlaster.TheoremsDisjointTrace` closed the
one-input contradiction branches and reduced the trace from six residual
`isSuccessful` goals / 4,646 lines to three two-input residual goals /
2,662 lines (`/tmp/cabol-bank11-disjoint-trace.log`). The matching
strict `CabolBlaster.TheoremsDisjoint` run still timed out under a 300s
shell cap and left no `TheoremsDisjoint.olean`
(`/tmp/cabol-bank11-disjoint-strict.log`), so this is a useful
branch-reduction bridge but not Bank-11 closure.

2026-07-06 bank-11 redeemer-tag closure: the theorem generator now pairs
source-level current-redeemer tag facts with direct
`ctx.scriptContextRedeemer` / `Data.Constr` valid-context guards and emits
a post-split rewrite/simp bridge before the final SMT call. Generated
`CabolBlaster.Theorems` modules also set `maxHeartbeats` to 2,000,000,
matching the bounded headroom needed by the successful scratch proof. A
fresh non-reused prep-CEK run in
`/tmp/cabol-bank11-tag-conflict-proof2/bank-11-cheques.blaster` built
`Prepared`, `Obligations`, `Theorems` (46s), and `Diagnostics`, and the
strict driver reported all targets complete. Bank-11 is now strict
focused/Nix Blaster `Valid`; the existing `make test-blaster-bank-11-nix`
wrapper runs the same prep-CEK profile.

2026-07-06 bank-12/13 redeemer-tag closure: the same current-redeemer
tag bridge also closes the free-pass and almost-there cheque proofs after
fresh non-reused prep-CEK regeneration. Bank-12 built `Prepared`,
`Obligations`, `Theorems` (54s), and `Diagnostics` in
`/tmp/cabol-bank12-post-bank11-proof/bank-12-free-pass.blaster`; Bank-13
built the same strict targets with `Theorems` in 284s in
`/tmp/cabol-bank13-post-bank11-proof/bank-13-almost-there.blaster`. Both
strict drivers reported all targets complete. Bank-12 and Bank-13 are now
strict focused/Nix Blaster `Valid`; the existing
`make test-blaster-bank-12-nix` and `make test-blaster-bank-13-nix`
wrappers run the same prep-CEK profile.

2026-07-02 bank-12 pruning follow-up: the free-pass cheque theorem now
drops proof-only config-reference, owner mirror, and
bank-continuation-lovelace assumptions plus matching unused metadata. It
keeps the runtime cheque amount/key/signature, owner-hash binding,
account balance transition, owner preservation, and attacker payout
shape. The exact account input/output counts stay exact, while the three
account datum-field witnesses now use `COUNT AT LEAST 1`. A fresh
`/tmp/cabol-bank12-lower-bound-fields` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 95,551-byte /
1,167-line / 185-builtin profile; the generated theorem has 13 source
hypotheses, 30 valid-context hypotheses, and 254 lines. Warmed
`CabolBlaster.Theorems` still times out after 300s. A later bank-input
witness pass changed the bank input premise from exact `COUNT 1` to
`COUNT AT LEAST 1`, matching the runtime `WS-BANK-INPUTS < 1` guard. A
fresh `/tmp/cabol-bank12-13-bank-input-lower-bound` Bank-12 run rebuilds
`Prepared`, `Obligations`, and `Diagnostics` with the same nonrecursive
profile and 13-source-hypothesis / 254-line theorem; warmed
`CabolBlaster.Theorems` still timed out after 300s, so at that checkpoint
Bank-12 stayed theorem-side proof-search work.

2026-07-03 bank-12 hash-binding theorem probe: simplifying the
owner-hash binding (`FUNCTION EQ-BYTES(FUNCTION BLAKE2B-224(...), ...)`)
after the structural splits exposed a generated `Theorems.lean`
well-formedness gap: the theorem module referenced `equalsByteString`
but did not open `PlutusCore.ByteString`, unlike `Obligations.lean`.
The theorem generator now mirrors the ByteString comparison open in
`Theorems.lean`, and a regenerated
`/tmp/cabol-bank12-byte-open-regression` Bank-12 project confirms the
open is emitted next to the existing hash-binding hypothesis. With the
open added in scratch, warmed `CabolBlaster.Theorems` gets past Lean name
resolution and still timed out under a 180s cap, so at that checkpoint
Bank-12 stayed proof-search work after the generator well-formedness fix.

2026-07-03 bank-12 current-HEAD optimizer/proof-shape recheck: a fresh
`/tmp/cabol-bank12-next-proof` project rebuilds `Spec`, `Prepared`, and
`Obligations` for the same nonrecursive 95,551-byte / 1,167-line /
185-builtin profile; the generated theorem now has 13 source
hypotheses, 30 valid-context hypotheses, and 255 lines. Warmed
`CabolBlaster.Optimize` times out under a 180s shell cap after
`Prepared` replays in 982ms and `Obligations` builds in 1.1s, so the
current blocker is optimizer/proof-shape scale, not theorem-module
well-formedness. Scratch generated-theorem edits that unfold script
address helpers and split input/output datum cases elaborate and prune
earlier trivial branches, exposing a single-input branch where the same
input is forced to match both the bank and account script hashes. Further
unfolding turns those into concrete unequal hash equalities, but a
localized `simp_all` probe hits Lean's 200k-heartbeat `whnf` limit
before Blaster; do not promote that scratch simplification as a
standalone Bank-12 fix.

2026-07-03 bank-12 datum-field split follow-up: the theorem generator now
promotes datum-case splitting for bounded input/output source hypotheses
that use `cabolOutputInlineDatumEquals` or
`cabolOutputInlineDatumFieldEquals`, instead of only splitting whole
output datums or spending transparent datums. A fresh
`/tmp/cabol-bank12-datum-split-proof` dry-run regeneration confirms
`Theorems.lean` now emits both `cases outputDatum` and `cases inputDatum`
before the final `blaster`. Reusing the warmed Bank-12 Lake cache,
`CabolBlaster.Theorems` still times out under a 180s cap, so this is a
proof-shape cleanup but not Bank-12 proof closure.

2026-07-03 bank-12 script-hash disjointness probe: the preserved
`/tmp/cabol-bank12-datum-split-proof/bank-12-free-pass.blaster`
workspace now has scratch `cabolBankAccountScriptCredentialNotBoth` and
`cabolBankAccountTxOutNotBoth` lemmas proving the concrete bank/account
script hashes cannot both match one script credential. The standalone
lemma file elaborates, but adding the first-input fact to the generated
theorem still timed out under a 300s shell cap; a second variant that
also names/destructures the second input branch and adds the same
disjointness fact timed out under a 120s cap. Do not promote the
disjointness bridge alone; at that checkpoint Bank-12 still needed a
broader theorem-shape or residual-proof bridge.

2026-07-03 bank-12 input contradiction probe: the same preserved
workspace now also has scratch `TheoremsInputContradiction.lean`, which
closes the one-input branch where `hSource5` and `hSource6` force the
same input to match both bank and account script hashes, and closes the
two-input same-position bank/account cases before output splitting. The
full theorem still times out under a 300s wall cap (`exit=124`). A
trace-only checkpoint immediately after that input split prints
`after input contradiction split` and exits with `exit=0`, so the split
itself is cheap; at that checkpoint the blocker was downstream
output/final proof-search scale.

2026-07-04 bank-12 payout-hypothesis clearing probe: a scratch
`TheoremsInputContradictionClearPayout.lean` variant in the same
preserved workspace keeps the cheap input contradiction split, then
clears the attacker-output/lovelace theorem premise `hSource11` before
output splitting because the Bank-12 validator body never reads
`ATTACKER-ADDRESS`. The module replayed `Prepared` and entered
`CabolBlaster.TheoremsInputContradictionClearPayout`, but the theorem
tail still timed out under a 600s wall cap (`exit=124`). Do not promote
the payout relevance cut alone; at that checkpoint Bank-12 still needed a
broader output/final theorem-shape or residual-proof bridge.

2026-07-04 bank-12 output-witness co-location probe: starting from the
same preserved input-contradiction workspace, scratch
`TheoremsOutputCoLocate.lean` copied and destructured the exact
account-output count witness (`hSource8`) plus the account-output
balance/owner datum witnesses (`hSource9`, `hSource10`) after output-list
splitting while leaving the attacker-payout premise intact. It replayed
`Prepared` and entered `CabolBlaster.TheoremsOutputCoLocate`, but still
timed out under a 600s wall cap (`exit=124`). Do not promote output
witness co-location alone as Bank-12 closure.

2026-07-04 bank-12 fresh strict/optimizer recheck: a fresh
`/tmp/cabol-bank12-current-proof/bank-12-free-pass.blaster` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt the current nonrecursive 95,551-byte / 1,167-line /
185-builtin profile. `Spec`, `Prepared`, and `Obligations` all built, but
strict `CabolBlaster.Theorems` still timed out after 1200s. Unlike
Bank-00 and Bank-02, the direct warmed `CabolBlaster.Optimize` split also
timed out under a 900s shell cap, leaving no `Optimize.olean`; at that
checkpoint Bank-12 stayed optimizer/proof-shape scale work after
preparation, not generated source or CEK-preparation work.

2026-07-02 bank-13 pruning follow-up: the almost-there cheque-id theorem
now drops proof-only config-reference, owner mirror, and
bank-continuation-lovelace assumptions plus matching unused metadata. It
keeps the runtime cheque amount/key/signature, owner-hash binding,
account balance transition, owner preservation, valid-cheque-id
before/after datum witnesses, and attacker payout shape. The exact
account input/output counts stay exact, while the five account
datum-field witnesses now use `COUNT AT LEAST 1`. A fresh
`/tmp/cabol-bank13-lower-bound-fields` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 136,161-byte /
1,654-line / 245-builtin profile; the generated theorem has 16 source
hypotheses, 33 valid-context hypotheses, and 278 lines. Warmed
`CabolBlaster.Theorems` still times out after 300s. A later bank-input
witness pass changed the bank input premise from exact `COUNT 1` to
`COUNT AT LEAST 1`, matching the runtime `WS-BANK-INPUTS < 1` guard. The
same fresh `/tmp/cabol-bank12-13-bank-input-lower-bound` run rebuilds
Bank-13 `Prepared`, `Obligations`, and `Diagnostics` with the same
nonrecursive profile and 16-source-hypothesis / 278-line theorem; warmed
`CabolBlaster.Theorems` still timed out after 300s, so at that checkpoint
Bank-13 stayed theorem-side proof-search work.

2026-07-03 bank-13 hash-binding generator follow-up: a fresh
`/tmp/cabol-bank13-byte-open-regression` dry-run regeneration confirms
`Theorems.lean` now opens `PlutusCore.ByteString` before the
`equalsByteString` owner-hash binding hypothesis. A first 180s Lake run
spent its budget building the fresh dependency closure; a warm rerun
built `CabolBlaster.Spec` and `CabolBlaster.Obligations`, then timed out
in `CabolBlaster.Theorems` after 180s. At that checkpoint, Bank-13 was
also past the theorem-module ByteString well-formedness issue and stayed
theorem-side proof-search work.

2026-07-03 bank-13 source/hash simplification probe: the same
`/tmp/cabol-bank13-byte-open-regression` scratch theorem added a
post-address-split `try simp` over the current-redeemer, signature,
balance-equation, owner-hash binding, and matching valid-context facts
before the final `blaster`. The edit elaborated and reached theorem
search, but warmed `CabolBlaster.Theorems` still timed out under the
same 180s cap. Do not promote this local source/hash simplification as a
standalone Bank-13 fix.

2026-07-03 bank-13 current-HEAD optimizer recheck: a fresh
`/tmp/cabol-bank13-next-proof` project rebuilds `Spec`, `Prepared`, and
`Obligations` for the same nonrecursive 136,161-byte / 1,654-line /
245-builtin profile; the generated theorem now has 16 source
hypotheses, 33 valid-context hypotheses, and 279 lines. Warmed
`CabolBlaster.Optimize` times out under a 180s shell cap after
`Prepared` replays in 958ms and `Obligations` builds in 1.1s. Bank-13 is
therefore classified with the cheque optimizer/proof-shape scale work,
not missing source Blasterization or a stale ByteString theorem-module
import issue.

2026-07-04 bank-13 input script-hash contradiction probe: in the same
`/private/tmp/cabol-bank13-next-proof` workspace, a scratch
`TheoremsInputContradiction.lean` added bank/account script-hash
disjointness lemmas and used them after the generated input split to
close the one-input and same-position two-input branches. A trace-only
checkpoint after that split prints `after input contradiction split` and
exits with `exit=0`, so the contradiction matrix is cheap. The full
scratch theorem still timed out under a 300s wall cap (`exit=124`), so at
that checkpoint Bank-13 stayed downstream output/final proof-search or
optimizer-shape work.

2026-07-04 bank-13 prune-unused source probe: a scratch
`TheoremsInputContradictionPruneUnused.lean` variant in the same
preserved workspace keeps the cheap input contradiction split, then
clears the account-input datum witnesses (`hSource7`..`hSource9`) and
attacker-output/lovelace premise (`hSource14`) before output splitting;
the Bank-13 validator body relies on the spending datum and continuation
output reads, not those theorem-only witnesses. The module replayed
`Prepared` and entered
`CabolBlaster.TheoremsInputContradictionPruneUnused`, but still timed
out under a 600s wall cap (`exit=124`). Do not promote this relevance
cut alone; at that checkpoint Bank-13 still needed a broader output/final
theorem-shape or optimizer residual bridge.

2026-07-04 bank-13 output-witness co-location probe: scratch
`TheoremsOutputCoLocate.lean` in the same preserved workspace kept the
cheap input contradiction split, then copied/destructured the exact
account-output count witness (`hSource10`) plus the account-output
balance, owner, and valid-cheque-id-after datum witnesses
(`hSource11`..`hSource13`) after output-list splitting. It left the
attacker-payout premise intact, replayed `Prepared`, and entered
`CabolBlaster.TheoremsOutputCoLocate`, but still timed out under a 600s
wall cap (`exit=124`). Do not promote output witness co-location alone
as Bank-13 closure.

2026-07-04 bank-13 fresh strict/optimizer recheck: a fresh
`/tmp/cabol-bank13-current-proof/bank-13-almost-there.blaster` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt the current nonrecursive 136,161-byte / 1,654-line /
245-builtin profile. `Spec`, `Prepared`, and `Obligations` all built, but
strict `CabolBlaster.Theorems` failed with a deterministic `whnf`
heartbeat timeout at `CabolBlaster/Theorems.lean:14`. A direct warmed
`CabolBlaster.Optimize` split then timed out under a 900s shell cap and
left no `Optimize.olean`, so at that checkpoint Bank-13 stayed
optimizer/proof-shape scale work after preparation, not generated source,
ByteString import, or source Blasterization work.

2026-07-02 bank payout lower-bound follow-up: scratch lower-bound probes
tested attacker/cheque payout witnesses as `COUNT AT LEAST 1` instead
of exact `COUNT 1` when the exact cardinality is not part of the
validator guard. This preserves the exploit signal while removing
unnecessary non-match obligations from the generated theorem hypotheses.
A fresh `/tmp/cabol-bank00-lower-bound`
run rebuilds `Prepared`, `Obligations`, and `Diagnostics` for the same
nonrecursive 61,848-byte / 763-line / 99-builtin profile; the generated
Bank-00 theorem still has 6 source hypotheses and 27 valid-context
hypotheses, but the payout hypothesis is smaller. Warmed
`CabolBlaster.Theorems` still times out after 300s; a scratch generated
theorem probe that additionally cleared the exploit-only negative-balance
datum witness before `blaster` also timed out after 300s. A later source
pass kept Bank-00's exact account output count but changed the
negative-balance account output datum witness to `COUNT AT LEAST 1`. A
fresh `/tmp/cabol-bank00-lower-bound-field` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for the same nonrecursive profile; the
generated theorem still has 6 source hypotheses and now spans 179 lines.
Warmed `CabolBlaster.Theorems` still times out after 300s. A later
`/tmp/cabol-bank00-current` probe rebuilt `Prepared`, `Obligations`, and
`Diagnostics` from current HEAD, then confirmed that scratch output-only
txInfo output/address splitting, reduced-hypothesis clearing
(`hValidContext6`, `hValidContext13`, `hValidContext14`, and the
negative-balance datum witness), and `CabolBlaster.Optimize` each still
time out after 300s. A later `/tmp/cabol-bank00-lt-negative-probe`
replaced the proof-only negative-balance datum scan with a direct
`FUNCTION LT-INTEGER(NEGATIVE-BALANCE, 0) IS TRUE` premise; fresh
`Prepared`, `Obligations`, and `Diagnostics` still build for the same
nonrecursive 61,848-byte / 763-line / 99-builtin profile, but warmed
`CabolBlaster.Theorems` still times out after 300s. Scratch generated
theorem variants that derived explicit bank/account output-count
equalities and an attacker-payment lower bound, unfolded residual
list-operation helpers before `blaster`, or retained the full
valid-context fact set also timed out. The strict bank proof matrix is
unchanged.

2026-07-02 bank-00 prep-CEK trace follow-up: the manifest runner now has
an opt-in `BLASTER_LAKE_PREP_CEK_TRACE=1` patch for already-specialized
CEK preparation. A fresh `/tmp/cabol-bank00-inspect` run first exhausted
the 600s cold dependency budget at `CabolBlaster.Spec`; after warming,
`Spec` and `Obligations` built in 2.891s and 1.541s. A direct
`CabolBlaster.Prepared` run without trace then timed out after 900s, but
after applying the trace patch and rebuilding `PreProcess.lean`, the
warmed `Prepared` target completed in 79.954s. The trace shows fuel
10000 entering a `State.Eval` body at depth 149 and finishing as a
compact `cabolDataCaseState` residual at depth 118. In the same warmed
workspace, `Diagnostics` completed in 12.212s, `Optimize` completed in
7.391s and reported `Undetermined`, while `CabolBlaster.Theorems` still
timed out after 300.232s. Treat Bank-00 as theorem-side proof-search
work over a terminating specialized CEK preparation path; the strict
bank proof matrix is unchanged.

2026-07-02 bank-00 signatory-mapper probe: a fresh
`/tmp/cabol-bank00-signatory-map` run tested a local Blaster proof
fastpath that recognized the V1 signatory list-data mapper and
ByteString `toData`; fresh non-theorem targets stayed green, warm
`Optimize` completed in 6.3s with `Undetermined`, and warmed
`Theorems` still timed out after 300.171s. A deeper fresh
`/tmp/cabol-bank00-symbolic-signatory` probe added a symbolic signatory
list-case split and still built `Prepared`, `Obligations`, and
`Optimize` (`Optimize` 4.0s), but `OptimizeTrace` still contained the
source `cabolDataListContainsBounded 1 ... txInfoSignatoriesToListData.go✝`
predicate and the prepared `cabolDataListCaseState ... 2
txInfoSignatoriesToListData.go✝` residual. The experimental runner
patch was reverted. Bank-00 remains theorem-side proof-search work; do
not retry this signatory-mapper path without a different residual-shape
change.

2026-07-03 bank-00 theorem-side probe: a fresh
`/tmp/cabol-bank00-theorem-scratch` workspace rebuilt Bank-00 `Spec`,
`Prepared`, `Obligations`, and `Diagnostics` under the current local
Blaster patch stack. Warmed `CabolBlaster.Optimize` completed in 1.9s
and reported `Undetermined`, confirming the current blocker is still the
final theorem proof rather than preparation or optimizer scale. A warmed
baseline `CabolBlaster.Theorems` build timed out under a 180s shell cap.
Two scratch theorem modules also timed out: `TheoremsSolver30.lean`,
which raised the final `blaster` solver timeout from 10s to 30s under a
240s shell cap, and `TheoremsSimpOmega.lean`, which inserted
`try simp_all` and `try omega` before the final `blaster` under the same
cap. Do not treat Bank-00 as under-budgeted at the final SMT call or as
a simple pre-Blaster arithmetic simplification issue.

2026-07-03 bank-00 typed-signatory residual probe: the same scratch
workspace changed only generated `Spec.lean` so bounded
`cabolTxSignedByBounded` walks `ctx.scriptContextTxInfo.txInfoSignatories`
as a typed `List PubKeyHash`, avoiding the serialized
`txInfoSignatoriesToListData` source predicate shape. `Spec`,
`Prepared`, and `Obligations` rebuilt cleanly; warmed `Prepared` replayed
in 880ms. Warmed `CabolBlaster.Optimize` still completed quickly in 2.3s
with `Undetermined`, but warmed `CabolBlaster.Theorems` timed out under
a 180s shell cap. Treat the typed bounded-signatory helper as
insufficient on its own for Bank-00 closure; do not promote it without a
larger theorem/proof-shape win and closed-CTF regression evidence.

2026-07-03 bank-00 current-head continuation probe: a fresh
`/tmp/cabol-bank00-current-head` workspace rebuilt the current
nonrecursive 61,848-byte / 763-line / 99-builtin profile with
`BLASTER_LAKE_PREP_CEK=1` plus `BLASTER_LAKE_PREP_CEK_TRACE=1`. The
first cold runner pass exhausted a 600s `CabolBlaster.Spec` budget while
building dependencies; a direct warmed `lake build CabolBlaster.Spec`
then completed, and warmed `Prepared`, `Obligations`, and `Optimize`
completed in 11s, 12s, and 9.7s respectively (`Optimize`:
`Undetermined`). A direct baseline `CabolBlaster.Theorems` replayed
`Prepared` and timed out under 180s. A scratch-only generated Blaster
patch then taught `cabolContinueValueSuccess` to consume shallow concrete
return frames (`ForceFrame`, application frames, lambdas, delays, consts,
and builtins) before falling back to the original residual. The patch
compiled and kept `CabolBlaster.Optimize` green (`Undetermined`, 5.7s
warm), but `CabolBlaster.Theorems` still timed out under 240s after
replaying `Prepared`. Do not promote this shallow continuation bridge
alone; Bank-00 still needs a deeper theorem/proof-shape bridge across
the remaining CEK/Data residual, not source Blasterization, signatory
rewrites, or a trivial continuation-frame reducer.

2026-07-03 bank-00 output script-hash contradiction probe: in the
preserved `/tmp/cabol-bank00-theorem-scratch` workspace, a scratch
`TheoremsOutputContradiction.lean` added concrete bank/account
script-hash disjointness lemmas and used them after the bounded output
split to close same-output bank/account branches. A trace-only
checkpoint after that branch split prints `after output contradiction
split` and exits with `exit=0`, so the contradiction matrix is cheap.
The full scratch theorem still times out under a 300s wall cap
(`exit=124`), leaving downstream output/address/datum/final proof-search
scale as the Bank-00 blocker.

2026-07-04 bank-00 branch-role split probe: a scratch
`TheoremsBranchCanonical.lean` variant in the same preserved workspace
keeps the output script-hash contradiction lemmas, then splits the
bounded output tail to the exact two/three-output cases and destructures
the bank/account output-count witnesses so same-slot bank/account role
collisions are closed for the third output as well. The module replayed
`Prepared` and entered `CabolBlaster.TheoremsBranchCanonical`, but still
timed out under a 300s wall cap (`exit=124`). Do not promote exact
tail/role splitting alone; the next Bank-00 proof needs a smaller
branch-local theorem or a deeper CEK/Data residual bridge.

2026-07-04 bank-00 fresh strict recheck: a fresh
`/tmp/cabol-bank00-current-proof/bank-00-core-invariant.blaster` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt the current nonrecursive 61,848-byte / 763-line /
99-builtin profile. `Spec`, `Prepared`, and `Obligations` all built, and
the direct warmed `CabolBlaster.Optimize` target completed in 7.0s with
`Undetermined`. The strict `CabolBlaster.Theorems` target still timed out
after 1200s, so Bank-00 remains theorem/SMT proof-search work after
optimization, not generated source, CEK preparation, or optimizer scale.

2026-07-05 bank-00 indexed-output recheck: a fresh
`/tmp/cabol-bank00-indexed-output-proof/bank-00-core-invariant.blaster`
run kept the exact bank/account output-count witnesses but used indexed
output witnesses for the bank continuation, negative account datum, and
attacker payout. The generated theorem now performs output-only bounded
output splitting and projects indexed output source facts after output
record/address/datum splitting. `Spec`, `Prepared`, and `Obligations`
all built for the same nonrecursive 61,848-byte / 763-line / 99-builtin
profile, but strict `CabolBlaster.Theorems` still timed out after the
full 1200s Lake cap. Bank-00 therefore remains theorem/SMT proof-search
work, not missing indexed-output Blasterization.

2026-07-06 bank-00 payout count-at-least scratch probe: a fresh
`/tmp/cabol-bank00-count-atleast-proof/bank-00-core-invariant.blaster`
generation replaced only the attacker payout theorem premise with
`OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT AT LEAST 1`.
The generated manifest stayed nonrecursive at the same 61,848-byte /
763-line / 99-builtin profile. Warmed `Spec`, `Prepared`, and
`Obligations` built, but strict `CabolBlaster.Theorems` timed out under
the full 1200s cap and produced no `Theorems.olean`. Keep the tracked
Bank-00 source on the indexed-output payout shape; do not promote the
count-at-least rewrite as a Bank-00 closure.

2026-07-05 bank-00 redeemer-split guard follow-up: the generic theorem
prelude now only performs deep redeemer field splitting when the theorem
source predicates explicitly mention the current redeemer. This keeps the
Bank-02 current-redeemer-tag split below, but prevents Bank-00's
redeemer-field valid-context guards from triggering the broad split. A
regenerated Bank-00 theorem in `/tmp/cabol-bank00-after-redeemer-guard`
has the indexed output projections without `cases redeemer`; replaying it
in the warmed `/tmp/cabol-bank00-theorem-scratch` workspace entered
`CabolBlaster.Theorems` and timed out under a 180s shell cap, instead of
the deterministic `whnf` heartbeat and stack overflow seen with the broad
redeemer split. Bank-00 is back to final theorem/SMT search.
A later warmed trace-only probe in the same theorem scratch workspace
replaced only the final `blaster` tail with `trace_state; admit`; it
built in about 15s and printed six residual spending goals. Clearing the
broad exact bank/account output-count scans (`hSource2`/`hSource4`) or
the exploit-only negative-balance indexed datum projection before the
real final solver still timed out under a 300s shell cap after replaying
`Prepared`. Naively splitting the exact bank/account count disjunctions
increased the trace to 24 residual goals. Do not promote count-source
clearing, exploit-datum projection clearing, or broad count-branch
splitting as standalone Bank-00 fixes; target a smaller branch-local
acceptance bridge or deeper prepared-residual bridge.

2026-07-06 bank-00 signer-boundary CEK follow-up: in
`/tmp/cabol-bank00-opaque-payout-tail-proof/bank-00-core-invariant.blaster`,
a trace-only theorem stopped at the prepared
`cabolRunDataListOpResidual ... 2 signatories` boundary and printed one
direct residual in 2,212 lines. Raw `blaster` at that boundary timed out
under a 300s direct Lean cap. A narrower scratch script then unfolded
`expectedArgs`, `HeadList`, `tryCatchSome`, and `Except.pure` far enough
to replay the one-signatory membership branch; the trace moved to the
compiled output/datum/value checks in 2,184 lines. The matching strict
reduced-boundary theorem still timed out under 300s. Bank-00 is therefore
not missing signer blasterization; its current blocker is the output/value
CEK residual after signer membership has been replayed.

2026-07-06 bank-00 data/integer CEK tail probe: in the same
`/tmp/cabol-bank00-opaque-payout-tail-proof/bank-00-core-invariant.blaster`
workspace, `CabolBlaster.ProbeNamesDataInteger` confirmed the additional
data/integer/pair builtin reducer names used by the generated CEK tail.
`CabolBlaster.TheoremsSignerRedeemerDataIntegerTrace` then extended the
post-signature reducer with `unConstrData`, `unMapData`, `unIData`,
`equalsData`, integer arithmetic/comparison, and pair projection
unfolding. The trace still has one `isSuccessful` residual and grows to
2,296 lines, but it moves lower: the leading `ForceFrame` /
`IfThenElse` return frames are gone, and the residual now starts at a
direct `EqualsInteger` output/data-count CEK application. The matching
strict `CabolBlaster.TheoremsSignerRedeemerDataInteger` theorem still
timed out under a 300s direct Lean cap with no type or import error. Do
not retry the broad data/integer reducer as closure; the next Bank-00
step should isolate that lowered equality/data-count tail or add a more
local prepared CEK helper.

2026-07-07 bank-00 lowered payout-facts follow-up: in the same
`/tmp/cabol-bank00-opaque-payout-tail-proof/bank-00-core-invariant.blaster`
workspace, adding the already-derived output 2 data-level address-match
and lovelace lower-bound facts to the final simplification kept the trace
at the same 2,179-line direct `EqualsInteger` residual. Adding
lowered-boundary `simp_all` was cheap and trimmed the trace to 2,172
lines, but the corresponding real solver
`CabolBlaster.TheoremsSignerRedeemerPayoutFactsSimpAll` timed out under a
180s direct Lean cap. Keep Bank-00 focused on the output/data-count CEK
equality itself, not more generic final simplification or payout-fact
plumbing.

2026-07-07 bank-00 current-project `:olean` audit: a fresh preserved
`/tmp/cabol-bank00-current-probe/bank-00-core-invariant.blaster`
workspace rebuilt the current 72,282-byte / 891-line / 111-builtin
nonrecursive profile. Direct theorem checkpoint modules show the prelude
is not the blocker: source extraction, output/address/datum splitting,
and the full pre-`blaster` prelude each build in seconds when the final
solver call is replaced by `admit`; unchanged
`CabolBlaster.Theorems:olean` still times out under a 300s direct shell
cap and leaves no `Theorems.olean`. Exact `.prop` unfolding leaves two
`cabolRunDataListOpResidual 9762` goals over the signatory mapper and
the concrete three-output data environment. A scratch-only local
`OptimizeApp.lean` continuation subset that added environment lookup plus
`Apply`/`Force`/`IfThenElse`/`NullList`/integer comparison handling
compiled and rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, but
`CabolBlaster.Theorems:olean` still hit a 600s cap
(`/tmp/cabol-bank00-cekscratch-theorems-600.log`). Do not promote that
small CEK subset or generic frame stepping as Bank-00 closure; the next
useful helper should target the exact three-output output/data/value
tail or bridge the generated count/value expression from the derived
data-level output facts.

2026-07-07 bank-00 signatory/null-list scratch follow-up: in the preserved
`/tmp/cabol-bank00-unique-lovelace/bank-00-core-invariant.blaster`
workspace, a branch-local generated proof split `txInfoSignatories` before
the final proof. The proof still timed out under 300s
(`/tmp/cabol-bank00-unique-lovelace-signers-proof-300.log`). A trace-only
variant built in 26s and showed the cons branch still carries
`cabolRunDataListOpResidual 9762 ... 2
(txInfoSignatoriesToListData.go✝ (signer :: signerRest))`
(`/tmp/cabol-bank00-unique-lovelace-signers-trace.log`). A narrower local
Blaster hook recognizing known mapped data-list `cons` for op-2 null-list
residuals compiled
(`/tmp/cabol-bank00-known-mapper-null-optapp.log`), but the matching
branch-local proof still hit the 300s cap after reaching the theorem
(`/tmp/cabol-bank00-known-mapper-null-proof-hot-300.log`). Treat
signatory splitting and known-mapper null-list recognition as ruled out for
Bank-00 closure by themselves; the remaining target is the exact
output/data/value continuation below that null-list branch.

2026-07-07 bank-00 fresh optimize/selector replay: a non-reused
prep-CEK optimize classification in
`/tmp/cabol-bank00-opt-current-turn/bank-00-core-invariant.blaster`
rebuilt `Spec`, specialized `Prepared`, `Obligations`, and
`CabolBlaster.Optimize`; the optimize diagnostic completed in 1.8s with
`Undetermined` (`/tmp/cabol-bank00-opt-current-turn.log`). A fresh trace
copy then built in 3.2s and leaves two residual branches at
`cabolRunDataListOpResidual 9762` over
`CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData.go✝
txInfoSignatories`, with the concrete three-output
`CardanoLedgerApi.V2.Contexts.txInfoOutputsToListData` environment
present as `dbi_12` (`/tmp/cabol-bank00-opt-current-trace.log`, 4,592
lines). Replaying the older signer/redeemer selector scratch against
the fresh workspace built in 6.5s and reached the lower post-signature
residual with `signerHead :: signerTail`, `hSource1 : ... = signerHead`,
and the projected output facts visible, but replacing the trace with the
real `blaster (timeout: 10)` proof produced no proof artifact before a
300s shell cap (`/tmp/cabol-bank00-opt-current-signer-selector-proof.log`).
Keep Bank-00 classified as a theorem/proof-shape bridge below the
signature null-list branch, not source Blasterization or optimizer
scale; the next useful helper should consume the concrete `dbi_12`
three-output output/data/value continuation.

2026-07-07 bank-00 output-continuation probe: a scratch
`CabolBlaster.TheoremsOutputContinuationProbe` copy in the same fresh
workspace added local `txInfoOutputsToListData` nil/cons simp lemmas and
built in 9.4s with only the intentional probe `sorry`
(`/tmp/cabol-bank00-output-continuation-probe-outputmap-rerun.log`, 2,218
lines). The trace advances past the signer equality/null-list split and
enters the concrete output scan over `dbi_12`, starting from
`NullList dbi_12` and nested `HeadList` / `UnConstrData` / `EqualsData
... dbi_8` checks. The mapper lemmas are useful trace support but do not
close Bank-00: the remaining bridge is still the CEK environment lookup
and list-builtin reduction for the known three-output value, or an
equivalent branch-local theorem over the projected output facts.

2026-07-07 bank-00 output-list mapper helper productization: the generated
`CabolBlaster.Spec` module now emits reusable
`cabolTxInfoOutputsToListData_nil` and
`cabolTxInfoOutputsToListData_cons` simp lemmas next to the existing
signatory-list mapper lemmas. The focused generator assertions for
`generated_spending_theorem_uses_v3_context` and
`generated_bank00_theorem_projects_indexed_output_slots` pass, preserving
Bank-00's no-broad-redeemer-split theorem shape. A fresh Bank-00 generated
workspace in `/tmp/cabol-bank00-output-list-spec` built `CabolBlaster.Spec`
and `CabolBlaster.Obligations` under `BLASTER_LAKE_PREP_CEK=1`; a direct
300s `CabolBlaster.Theorems` attempt then built `Prepared` but produced no
`Theorems.olean` (`/tmp/cabol-bank00-output-list-theorems-300.log`).
Treat the mapper lemmas as reusable proof support, not Bank-00 closure; the
remaining bridge is still the exact three-output output/data/value CEK tail.

2026-07-07 bank-00 known data-list head fastpath follow-up: the
`BLASTER_LAKE_PROOF_FASTPATH` / prep-CEK runner patch now teaches
`OptimizeApp.lean` to reduce known `TxOut` heads in TxInfo data-list
mappers to explicit `Data.Constr` values, and to do the same recursively
for V3 `TxInInfo` resolved outputs. The manifest-runner regression now
asserts the helper and its use at the known data-list cons site. Focused
tooling checks pass (`make test-blaster-manifest-runner`,
`make test-blaster-ctf-driver`, `make test-blaster-manifest-validator`,
`make audit-cardano-ctf`, `git diff --check`). A fresh
`/tmp/cabol-bank00-head-data-fastpath/bank-00-core-invariant.blaster`
replay built `CabolBlaster.Optimize` in 1.9s with `Undetermined`, while
a direct 300s `CabolBlaster.Theorems` attempt rebuilt `Prepared` but
still produced no `Theorems.olean`
(`/tmp/cabol-bank00-head-data-fastpath-theorems-300.log`). A scratch
pre-optimizer trace in that workspace still shows `dbi_12` as an
explicit three-element `ConstDataList [IsData.toData output0,
IsData.toData output1, IsData.toData output2]`, so this is proof-support
plumbing for the mapped output/input heads, not strict Bank-00 closure.
Keep the open work on the output/data/value CEK tail or a source-fact
bridge over that same residual.

2026-07-07 bank-00 branch-frame proof-fastpath follow-up: the
proof-fastpath runner now also reuses `cabolKnownTxInfoDataListHead?` for
generic known list-to-data conversion and V3 `TxInInfo` resolved-output
conversion, and adds a narrow `cabolContinueValueSuccess` reducer for the
CEK continuation shape seen in Bank-00: `RightApplicationOfValue` over
`BuiltinFun.IfThenElse`, delayed/constant branch terms, `ForceFrame`, and
terminal returns. The manifest-runner regression asserts the new helper
surface. A fresh non-reused replay in
`/tmp/cabol-bank00-branch-frame-fastpath2/bank-00-core-invariant.blaster`
compiled the real patched `Blaster.Optimize.Rewriting.OptimizeApp` stack
and built `CabolBlaster.Optimize` in 2.0s with `Undetermined`. The direct
300s `CabolBlaster.Theorems` build from the same workspace still timed
out after replaying `Prepared` and building `PlutusCore.Data.Lemmas`,
with no `Theorems.olean`
(`/tmp/cabol-bank00-branch-frame-theorems-300.log`). Focused checks pass:
`make test-blaster-manifest-runner`, `make test-blaster-ctf-driver`,
`make test-blaster-manifest-validator`, `make audit-cardano-ctf`, and
`git diff --check`. This is useful proof-support plumbing, not Bank-00
closure; the remaining work is still a deeper output/data/value CEK
bridge or a branch-local proof over the same residual.

2026-07-07 bank-00 guarded CEK-success fastpath follow-up: the same
runner-side `OptimizeApp.lean` proof-fastpath now extends the
success-state reducer beyond the narrow branch frame while keeping CEK
argument-kind discipline. It consumes only `ArgV` builtin applications,
leaves `ArgQ` to `ForceFrame`, and handles variable lookup, `Lam`/`VLam`,
`Apply`, `Force`, `Delay`, `Builtin expectedArgs`, and the Bank-00 tail
builtins `HeadList`, `TailList`, `NullList`, `FstPair`, `SndPair`,
`UnConstrData`, `EqualsData`, `EqualsInteger`, and
`LessThanEqualsInteger`. The manifest-runner regression now asserts the
`ArgV` guard plus the lambda/application helper surface. A fresh
non-reused replay in
`/tmp/cabol-bank00-cek-eval-argv-fastpath/bank-00-core-invariant.blaster`
compiled the real patched `OptimizeApp` module and rebuilt `Spec`,
prep-CEK `Prepared`, `Obligations`, and `CabolBlaster.Optimize` in 1.4s
with `Undetermined`. The direct 300s theorem build still timed out after
`Prepared` replay and `PlutusCore.Data.Lemmas`, with no
`Theorems.olean`
(`/tmp/cabol-bank00-cek-eval-argv-fastpath-theorems-300.log`). A
scratch `.prop` trace built quickly
(`/tmp/cabol-bank00-cek-eval-argv-fastpath-prop-trace.log`, 4,591
lines) and still leaves `cabolRunDataListOpResidual 9762 ... 2` over
`CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData.go✝
txInfoSignatories`; the environment already contains `dbi_12` as the
concrete three-output `ConstDataList`. Splitting `txInfoSignatories`
from the bounded one-signatory source hypothesis changes the trace to
`go✝ (head :: tail)` but does not close the proof: the trace builds
(`/tmp/cabol-bank00-cek-eval-argv-fastpath-signer-split-trace.log`,
4,539 lines), while the matching real proof times out under 300s with no
olean
(`/tmp/cabol-bank00-cek-eval-argv-fastpath-signer-split-proof-300b.log`).
Treat this as compile-checked reusable proof support plus a ruled-out
simple signatory split; Bank-00 remains open on a mapper/residual bridge
or a semantic bridge from the signed-owner fact into the concrete
output/data/value continuation.

2026-07-07 bank-00 current-stack confirmation: a fresh non-reused
strict replay in
`/tmp/cabol-bank00-current-codex/bank-00-core-invariant.blaster` rebuilt
`Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap for the
nonrecursive 72,282-byte / 891-line / 111-builtin profile. A scratch
signer-split trace in the same generated package built quickly with only
the intentional `sorry` and still leaves two
`cabolRunDataListOpResidual 9762 ... 2` branches over
`txInfoSignatoriesToListData.go (head :: tail)`. The matching
signer-split proof timed out under a 300s cap, so do not productize
signatory splitting as Bank-00 closure; the remaining work is still the
mapper residual or the concrete output/data/value continuation bridge.

2026-07-08 bank-00 signer-source simplification probe: the same current
workspace copied `CabolBlaster.TheoremsSignerSplitProbe` to
`CabolBlaster.TheoremsSignerSplitSimp` and, after the explicit
`txInfoSignatories` split, simplified `hSource1` and the goal with
`cabolTxSignedByBounded`, `cabolBoolHolds`,
`cabolDataListContainsBounded`, `txInfoSignatoriesToListData`,
`cabolRunDataListOpResidual`, `cabolContinueValue`, `isSuccessful`, and
`isHaltState` before the final `blaster`. The theorem copy replayed
prep-CEK `Prepared` but timed out under a 300s shell cap with no
`TheoremsSignerSplitSimp.olean`; only the setup JSON was produced
(`/tmp/cabol-bank00-current-signer-split-simp-300.log`). This rules out a
pure source-signer simplification layer as Bank-00 closure; target the
post-signatory output/data/value continuation or a smaller semantic helper.

2026-07-08 bank-00 signatory-mapper normalizer scratch: the preserved
current workspace patched generated Blaster
`OptimizeApp.lean` with a pure `cabolNormalizeKnownSignatoryDataList?`
helper that rewrites known
`txInfoSignatoriesToListData.go (head :: tail)` applications into
`Data.B head :: ...` before `cabolRunDataListOpResidualSuccess?` handles
op-2 list cases. The patched optimizer module built successfully
(`/tmp/cabol-bank00-signatory-normalizer-optapp.log`), and
`CabolBlaster.Optimize` still built in 4.3s with `Undetermined`
(`/tmp/cabol-bank00-signatory-normalizer-optimize-180.log`). The focused
`CabolBlaster.TheoremsSignerSplitSimp` proof replayed through `Spec`,
prep-CEK `Prepared`, and `Obligations` but timed out under a 300s shell
cap with no theorem `.olean`; only the setup JSON was produced
(`/tmp/cabol-bank00-signatory-normalizer-simp-300.log`). Treat shallow
optimizer-side signatory mapper normalization as compatible support but
not Bank-00 closure; the remaining useful target is the concrete
post-signatory output/data/value continuation.
A repo-runner follow-up productized that compatible support with the
guarded CEK `AddInteger`, `SubtractInteger`, and `UnIData` success-state
reducers needed by the same Bank-00 tail. A fresh non-reused
`CabolBlaster.Optimize` replay in
`/tmp/cabol-bank00-nonempty-unidata-codex/bank-00-core-invariant.blaster`
rebuilt `Spec`, prep-CEK `Prepared`, `Obligations`, and
`CabolBlaster.Optimize` successfully with `Undetermined`. The full strict
theorem replay using the same preserved workdir and a 1200s Lake cap then
timed out only in `CabolBlaster.Theorems`, with `Optimize.olean` present
and no `Theorems.olean`. An unfolded prop trace
(`/tmp/cabol-bank00-nonempty-unidata-proptrace.log`, 4,591 lines) still
leaves two `isSuccessful` goals and two
`cabolRunDataListOpResidual 9762` branches over the unsplit
`txInfoSignatoriesToListData.go` path, with the concrete `dbi_12`
output-list environment visible behind them. Copying the older
`TheoremsSignerSplitSimp` proof into this combined workdir still timed
out under 600s, so the combined runner support rules out shallow
signatory normalization even more clearly; the next Bank-00 helper must
consume the exact signatory/output continuation or the concrete
output/data/value builtin chain.
A fresh 2026-07-08 current-stack Bank-00 replay preserved
`/tmp/cabol-bank00-output-tail-next/bank-00-core-invariant.blaster`.
The focused `make test-blaster-bank-00-nix` gate rebuilt
`CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations` for the same nonrecursive 72,282-byte /
891-line / 111-builtin profile, then timed out only in
`CabolBlaster.Theorems` after the full 1200s cap (`exit=124`), with
`Prepared.olean` and `Obligations.olean` present but no
`Theorems.olean`. `CabolBlaster.TheoremsOutputTailTrace` built and
emitted `/tmp/cabol-bank00-output-tail-trace.log` (4,591 lines), again
showing two `isSuccessful` goals and two
`cabolRunDataListOpResidual 9762 ... op 2` branches over the unsplit
`CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData.go✝
txInfoSignatories`, with `dbi_12` already bound to the concrete
three-output `ConstDataList`. A current signatory-split trace
(`/tmp/cabol-bank00-signer-split-current-trace.log`, 4,525 lines)
changes only that boundary to
`txInfoSignatoriesToListData.go✝ (head✝ :: tail✝)`. A scratch generated
Blaster hook that tried `whnf` on op-2 data-list/pair-data-list residual
arguments compiled in `OptimizeApp`, but
`/tmp/cabol-bank00-signer-split-op2-whnf-trace.log` still has the same
106 residual-anchor count and the same worker application shape, and the
matching real proof
`CabolBlaster.TheoremsSignerSplitCurrentProof` timed out under a 600s
shell cap (`exit=124`, log:
`/tmp/cabol-bank00-signer-split-op2-whnf-proof-600.log`). Do not
productize the op-2 `whnf` hook or another plain signatory split; the
remaining Bank-00 proof work needs a semantic bridge from the
signed-owner source fact to the signatory mapper/null-list residual, or
direct consumption of the concrete `dbi_12` output/data/value
continuation.
A fresh 2026-07-15 replay in
`/private/tmp/cabol-bank00-current-20260715/bank-00-core-invariant.blaster`
reconfirmed the same boundary on the current dirty stack. Extending the
scratch Blaster optimizer to recognize the private
`txInfoSignatoriesToListData.go✝` worker, including generated worker
components whose names start with `go`, rebuilt `OptimizeApp`,
`Spec`, prep-CEK `Prepared`, and `Obligations`, but
`CabolBlaster.TheoremsSignerSplitCurrent` still timed out under a 360s
shell cap with no `.olean`
(`/tmp/cabol-bank00-private-signatory-worker-prefix-20260715.log`).
A second scratch theorem that also cleared unused Bank-00 validity facts
and the exploit-only datum-field fact before final `blaster` likewise
timed out under a 360s cap with no `.olean`
(`/tmp/cabol-bank00-signer-split-clear-20260715.log`). Do not promote
private-worker name-prefix recognition or local hypothesis clearing as
Bank-00 closure. A direct `NullList` known-mapped Data/PairData list
scratch in the same workspace also rebuilt `OptimizeApp`,
`CabolBlaster.Optimize`, `Spec`, prep-CEK `Prepared`, and
`Obligations`, but the signatory-split theorem again produced no
`.olean` under a 360s shell cap
(`/tmp/cabol-bank00-null-list-known-mapped-20260715.log`). Do not
promote that direct `NullList` bridge as closure either; the remaining
bridge is still below the signatory op-2 residual and into the concrete
output/data/value continuation.
A same-workspace theorem-local output-tail bridge scratch copied
`CabolBlaster.TheoremsSignerSplitCurrent` to
`CabolBlaster.TheoremsOutputTailBridgeScratch` and, after the signatory
split, explicitly simplified
`CardanoLedgerApi.V2.Contexts.txInfoOutputsToListData`,
`IsData.toData`, `cabolOutputInlineDatumFieldEquals`,
`cabolOutputAddressMatches`, `cabolHasScriptAddress`,
`cabolScriptCredentialMatches`, `lovelaceOf`, and `equalsData` before the
final `blaster`. The target replayed `Spec` and `Obligations`, then timed
out in `CabolBlaster.TheoremsOutputTailBridgeScratch` after a 300s Lake
cap with no theorem `.olean`. Do not productize this shallow output-tail
simp bridge as Bank-00 closure; the remaining bridge still needs to
consume the exact signatory/output continuation semantically or reduce the
prepared CEK tail more directly.
A follow-up trace-only copy,
`CabolBlaster.TheoremsSignerSplitTraceScratch`, confirmed that after the
signatory split `hSource1` simplifies to a direct equality from
`cabolPubKeyHash_account_owner_pkh_of_bank_redeemer ctx` to the first
signatory head. Rewriting the signer head from that equality in
`CabolBlaster.TheoremsSignerHeadBridgeScratch` before final `blaster`
also timed out after a 300s Lake cap with no theorem `.olean`. Do not
treat the direct signer-head rewrite as a standalone Bank-00 closure
either. A fresh 2026-07-17 replay in
`/private/tmp/cabol-bank00-next-20260717/bank-00-core-invariant.blaster`
copied the current theorem to
`CabolBlaster.TheoremsSignerSplitOptimizeTrace`, added the known
signatory split, and replaced the final solver with
`blaster (only-optimize: 1); trace_state; admit`. That target still
timed out under a 300s shell cap before producing an optimize trace; the
log stops after prep-CEK `Prepared`
(`/private/tmp/cabol-bank00-signer-split-opttrace-20260717.log`,
`exit=124`). Keep Bank-00 on a runner/prepared-CEK residual bridge or a
direct concrete output/data/value continuation helper, not another
theorem-level signer-split trace.

2026-07-19 bank-00 runSteps reducer-limit probe: continuing in
`/tmp/cabol-bank00-symbolic-ada-20260719/bank-00-core-invariant.blaster`,
a scratch Blaster patch raised `cabolRunStepsReducerLimit` from 24 to 96.
The trace copy `CabolBlaster.TheoremsBank00ContinueUnfoldTrace96_20260719`
rebuilt (`/tmp/cabol-bank00-continue-unfold-trace96-20260719.log`,
exit 0) and moved the boundary from four to two raw
`runSteps default` / `State.Return` goals, but expanded goal markers from
8 to 58 and exposed more `UnMapData` / arithmetic pressure. The matching
proof replay timed out under a 300s cap while replaying prep-CEK
`Prepared`, before theorem emission
(`/tmp/cabol-bank00-continue-unfold-limit96-blaster-300-20260719.log`,
exit 124). Do not productize a broader runSteps reducer limit; keep the
next Bank-00 slot on a precise branch-local output/value-map scanner.
A same-day exact `State.Return` success shortcut scratch in
`/tmp/cabol-bank00-fresh-20260719/bank-00-core-invariant.blaster` guarded
on fuel `9762`, the delayed `IfThenElse` stack, and a concrete `Data`
value. The patched `Blaster.Optimize.Rewriting.OptimizeApp` compiled, but
the trace-only theorem copy timed out under 240s after `Prepared` and
`Obligations`, before any residual trace was emitted
(`/tmp/cabol-bank00-return-success-trace-20260719.log`, exit 124). Do not
productize a generic runSteps-return success shortcut without a cheaper
pre-trace proof of movement.

2026-07-19 bank-00 current replay / scanner target: a fresh non-reused
`/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster` replay built
generated source, patched Blaster dependencies, `CabolBlaster.Spec`,
prep-CEK `Prepared`, and `CabolBlaster.Obligations`; it timed out only in
`CabolBlaster.Theorems` under a 300s cap. The manifest stayed
nonrecursive at 72,282 UPLC bytes, 891 lines, and 111 builtins. A clean
continue-unfold trace in
`/tmp/cabol-bank00-next-proof-continue-unfold-trace-20260719.log` reaches
the same theorem phase: direct `runSteps default (State.Return ...)`
goals, with unsplit redeemer/signatory cases producing four
`runSteps` / `State.Return` occurrences, sixteen `UnMapData`, twelve
`EqualsInteger`, four `LessThanEqualsInteger`, and sixteen each of
`HeadList` / `TailList` / `NullList`. The next implementation slot should
be a state-valued, fuel-accounting `State.Return`/value-map scanner that
returns smaller `runSteps` states and proves cheap trace movement before
landing. Do not re-open source Blasterization, signer splitting, direct
success shortcuts, or broad reducer-limit increases for Bank-00.
A follow-up 2026-07-19 generated-Blaster runner experiment added a
monadic WHNF fallback around the direct `runSteps` app reducer so
`runSteps default state fuel` could first WHNF a transparent
`State.Return` state and fuel, then retry the bounded reducer. The patch
compiled in the fresh Bank-00 workdir
`/tmp/cabol-bank00-whnf-runsteps/bank-00-core-invariant.blaster` and
`make test-blaster-manifest-runner` passed, but the strict replay still
timed out only in `CabolBlaster.Theorems` under a 300s cap. The scratch
trace `/tmp/cabol-bank00-whnf-runsteps-trace-20260719.log` is unchanged
from the current boundary: 7,861 lines, four `runSteps default` /
`State.Return` occurrences, sixteen `UnMapData`, sixty-eight
`EqualsData`, twelve `EqualsInteger`, four `LessThanEqualsInteger`, and
sixteen each of `HeadList` / `TailList` / `NullList`. The patch was not
landed. Do not retry a generic WHNF direct-`runSteps` fallback for
Bank-00 without a lower trace showing boundary movement.
A same-day return-like bounded reducer scratch in
`/tmp/cabol-bank00-return-scan-20260719/bank-00-core-invariant.blaster`
raised the local reduction limit only when the `runSteps` state was
already visibly `State.Return`-like, including transparent `IfThenElse`
branches. The patched `OptimizeApp` compiled. A plain trace copy without
optimizer execution rebuilt and matched the current boundary
(`/tmp/cabol-bank00-return-scan-trace-20260719.log`, exit 0): 7,918
lines, four `runSteps default` / `State.Return`, sixteen `UnMapData`,
sixty-eight `EqualsData`, twelve `EqualsInteger`, four
`LessThanEqualsInteger`, and sixteen each of `HeadList` / `TailList` /
`NullList`. The exercising copy with `blaster (only-optimize: 1);
trace_state; admit` timed out under a 420s cap after prep-CEK
`Prepared`, before trace emission, and produced no theorem artifact
(`/tmp/cabol-bank00-return-scan-onlyopt-20260719.log`). The patch was not
landed. Keep the next attempt narrower than limit selection: a
branch-local scanner that actually consumes selected `State.Return`
value-map frames into smaller `runSteps` states.
A narrower state-valued `IfThenElse` branch shortcut scratch in
`/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
recognized concrete Bool `State.Return` values under the delayed
`IfThenElse` frame stack, returned the selected branch as a smaller
`State.Eval`, and subtracted the skipped CEK steps from literal fuel. The
patched `OptimizeApp` compiled
(`/tmp/cabol-bank00-state-valuemap-optapp-20260719.log`, exit 0), but the
reduced Bank-00 harness
`CabolBlaster.TheoremsBank00StateValueMapTrace20260719` with
`blaster (only-optimize: 1); trace_state; admit` still timed out after
prep-CEK `Prepared`, before trace emission; the 60s pipefail rerun logged
`exit=124`
(`/tmp/cabol-bank00-state-valuemap-onlyopt-trace-60-20260719.log`,
`.exit`). No theorem artifact was produced, and the patch was not landed.
Do not retry the Bool-`IfThenElse` state shortcut alone; the remaining
Bank-00 hook needs to consume the value-map continuation below the branch
selection itself.
A follow-up warning-probe trace in the same workspace
(`/tmp/cabol-bank00-probe-warnings-20260719.log`) shows the selected false
branch starts with an `EqualsData` condition whose operands are both
`HeadList` applications; the available source fact has already simplified
to `hSource1 : accountOwnerPkh = head`, but theorem-local
`simp; try rw [hSource1]` did not change the probe counters
(`/tmp/cabol-bank00-hsource1-rw-trace-20260719.log`, exit 0). A scratch
ByteString/Data equality-map bridge was corrected to use the exported
`PlutusCore.ByteString.ByteString` type name and compiled
(`/tmp/cabol-bank00-bytes-eq-optapp-fixedname-20260719.log`, exit 0), but
`CabolBlaster.Optimize` still reported `Undetermined`
(`/tmp/cabol-bank00-bytes-eq-fixedname-optimize-20260719.log`), and the
reduced `only-optimize` theorem run timed out after 420s with no trace or
theorem artifact
(`/tmp/cabol-bank00-bytes-eq-fixedname-onlyopt-20260719.log`, `.exit`).
Do not productize ByteString/Data equality-map rewriting as a standalone
Bank-00 fix; the next useful hook must consume or materialize the selected
branch's value-map/list continuation.
A follow-up scratch in the same generated workspace threaded the equality
map into a conservative direct `runSteps` CEK reducer, using
`cabolEvalKnownTermValueWithEqualityMap?` only for `State.Eval` known-term
folding and falling back to the old CEK step otherwise. The patched
`OptimizeApp` compiled (`/tmp/cabol-bank00-eq-runsteps-optapp-20260719.log`,
exit 0), and the quick `CabolBlaster.Optimize` target still ended
`Undetermined` (`/tmp/cabol-bank00-eq-runsteps-optimize-20260719.log`).
The exact reduced Bank-00 harness then timed out after 420s after
prep-CEK `Prepared`, with no trace and no theorem artifact
(`/tmp/cabol-bank00-eq-runsteps-onlyopt-20260719.log`, `.exit` recorded
`exit=124`). Do not productize equality-aware direct `runSteps` stepping
alone; the next hook needs to consume the surrounding selected
value-map/list continuation or expose a much smaller continuation state
before invoking Blaster.
A follow-up same-workspace scratch tried that handoff as a direct success
expression instead of another `State.Eval` rewrite. A broad
`State.Return` delayed-`IfThenElse` success shortcut compiled, but the
reduced `CabolBlaster.TheoremsBank00StateValueMapTrace20260719` harness
timed out under a 180s direct cap after prep-CEK `Prepared`, with no trace
or theorem artifact (`/tmp/cabol-bank00-return-ite-success-trace-180b-20260719.log`,
exit 124). A narrower guarded hook that required the selected false
branch to be a forced `IfThenElse` whose condition was `EqualsData` over
two `HeadList` operands equal after the optimizer equality map also
compiled (`Blaster.Optimize.Rewriting.OptimizeApp`, exit 0), but the same
reduced harness timed out under a 240s cap after `Prepared` and
`Obligations`, again with no trace output
(`/tmp/cabol-bank00-head-eq-success-trace-240-20260719.log`, exit 124).
Do not productize direct success-expression branch handoff for Bank-00;
the next useful path needs an earlier split or a state/materializer helper
that reaches the value-map continuation before the optimizer timeout.
A follow-up current-workdir inspection showed the top visible
`State.Return` frame is not a selected Bool branch: the final
`IfThenElse` has `VCon (Const.Data x)` in the condition slot, with the
type quote already consumed, so the sound CEK result is `State.Error`
rather than either delayed branch. A scratch non-Bool `IfThenElse`
error hook compiled in
`/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster`, and
`CabolBlaster.Optimize` rebuilt quickly but stayed `Undetermined`
(`/tmp/cabol-bank00-nonbool-ite-optimize-20260719.log`). The exact
`CabolBlaster.TheoremsBank00NonBoolIteTrace20260719` reduced harness
then timed out under 300s after prep-CEK `Prepared`, before trace output
(`/tmp/cabol-bank00-nonbool-ite-trace-300-20260719.log`, `exit=124`).
Do not productize the non-Bool final-builtin error hook as Bank-00
closure without an earlier contradiction split or lower trace movement.
A same-workdir redeemer constructor/tag split follow-up also built
quickly but did not move the useful frontier. The narrowed
`CabolBlaster.TheoremsBank00RedeemerContradictionTrace20260719` and
corrected
`CabolBlaster.TheoremsBank00RedeemerTagCloseTrace20260719` copies both
left the reduced trace at two `isSuccessful` goals, four
`runSteps default` states, four `State.Return` states, sixteen
`UnMapData` sites, 124 `UnConstrData` sites, and fourteen each of
`HeadList`, `TailList`, and `NullList`
(`/tmp/cabol-bank00-redeemer-contradiction-trace-240-20260719.log`,
`/tmp/cabol-bank00-redeemer-tag-close-trace-240-20260719.log`). The
split only shaved small surface markers (`IfThenElse` 24 -> 22 and
`txInfoSignatoriesToListData` 17 -> 15, with `EqualsData` 68 -> 70).
Do not promote redeemer/tag contradiction splitting as Bank-00 closure;
continue at the selected value-map/list continuation or a deeper
field/materializer bridge.
A follow-up hSource1 rewrite probe in
`/private/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
split the redeemer fields and signatory list far enough to rewrite
`hSource1` into the concrete signatory-head equality. The trace copy
showed the lowered residual at four `runSteps default` states, three
`State.Return` states, twelve `UnMapData` sites, 31 `EqualsData` sites,
three `EqualsInteger` sites, three `LessThanEqualsInteger` sites, and
four each of `HeadList`, `TailList`, and `NullList`; the first stuck
condition is now
`EqualsData (HeadList dbi_13) (HeadList dbi_14)` over lists beginning
with the same `Data.B head`. Replacing the final trace with `blaster` in
`CabolBlaster.TheoremsBank00HSource1RewriteBlaster20260719` still timed
out after 600s immediately after prep-CEK `Prepared`
(`/tmp/cabol-bank00-hsource1-rw-blaster-600-20260719.log`, `exit=124`).
Do not productize the hSource1 theorem-prelude rewrite, previous
state-valuemap/head-equality runner hooks, or equality-map-only
normalization as Bank-00 closure; the remaining bridge is below the
selected value-map/list continuation or needs a strictly cheaper reducer
with proof-search movement before SMT.
A same-workspace deeper continuation probe rebuilt
`CabolBlaster.TheoremsBank00HSource1RewriteTrace20260719` with trace output
captured in `/tmp/cabol-bank00-hsource1-rw-trace-restshape-20260719.log`
(`lake_status=0`, 4,828 lines). The selected branch itself is now cheap:
`EqualsData (HeadList (Var dbi_13)) (HeadList (Var dbi_14))` chooses
`Delay (Const Bool true)` over `Delay (Const Bool false)`. All value-map
pressure is in the remaining continuation, not that selected term:
`falseTerm` has zero `UnMapData` / `LessThanEqualsInteger`, while `rest`
has twelve `UnMapData`, three `LessThanEqualsInteger`, and two each of
`HeadList` / `TailList`. The rest stack starts with a fresh
`IfThenElse` builtin (`values=List.nil`), then a delayed forced branch and
an error branch before `ForceFrame`; its first value-map anchors are
`UnMapData (SndPair (Var dbi_18))` and
`LessThanEqualsInteger (Var dbi_16)
  (Force (IfThenElse (NullList (Var dbi_18)) ... (HeadList (Var dbi_18))))`.
The false-branch environment contains concrete `dbi_14`/`dbi_13` data-list
values but no `dbi_16` or `dbi_18`; those are local binders introduced by
the continuation list/value fold. This rules out another source-level
`SndPair (UnConstrData source)` materializer as the immediate Bank-00 fix.
The next useful reducer needs to be binder-aware inside the continuation
value-of-asset/list branch, or split earlier so that branch is exposed
before the optimizer/SMT timeout.
A scratch-only direct Bool-`IfThenElse` continuation compression tested the
next shallow layer in the same generated workspace. The patch inserted an
early `cabolContinueValueSuccess?` branch that used
`cabolIfThenElseDelayStateStack?` to jump directly from a concrete Bool
value to the selected delayed branch. The generated dependency compiled
(`/tmp/cabol-bank00-bool-ite-cont-optapp-20260719.log`, exit 0), and
`CabolBlaster.Optimize` rebuilt but stayed `Undetermined`
(`/tmp/cabol-bank00-bool-ite-cont-optimize-20260719.log`, exit 0). The
reduced proof copy `CabolBlaster.TheoremsBank00HSource1RewriteBlaster20260719`
still timed out under 420s with no theorem artifact
(`/tmp/cabol-bank00-bool-ite-cont-hsource1-blaster-420-20260719.log`,
`blaster_status=124`, no `.olean`). The scratch dependency edit was backed
out. Do not promote direct Bool continuation compression alone; the missing
bridge is deeper than selecting the next `IfThenElse` branch.
A follow-up current-scratch retry in
`/private/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster`
narrowed the hook to the sound false branch only. `OptimizeApp` still compiled
(`/tmp/cabol-bank00-nextproof-false-ite-cont-optapp-20260719.log`, exit 0),
but the real exercising target
`CabolBlaster.TheoremsBank00NonBoolIteTrace20260719` timed out under 360s
before trace emission
(`/tmp/cabol-bank00-nextproof-false-ite-cont-onlyopt-trace-20260719.log`,
exit 124). That scratch edit was also backed out. Keep Bank-00 on a
state/value-map fold reducer, not another `cabolContinueValueSuccess?`
branch-selection shortcut.
A lower state-level retry in the same current scratch moved the false-branch
shortcut into `cabolKnownCekStep?` for `State.Return`. It compiled
(`/tmp/cabol-bank00-nextproof-state-false-ite-optapp-20260719.log`, exit 0)
and kept `CabolBlaster.Optimize` fast but `Undetermined`
(`/tmp/cabol-bank00-nextproof-state-false-ite-optimize-20260719.log`,
exit 0). The same exercising `CabolBlaster.TheoremsBank00NonBoolIteTrace20260719`
target still timed out under 420s before trace emission
(`/tmp/cabol-bank00-nextproof-state-false-ite-onlyopt-trace-20260719.log`,
exit 124). The scratch edit was backed out. Do not retry false-branch
`State.Return` shortcuts without a lower trace that exposes the value-map
fold first.
To verify that this was not target-specific, a scratch hSource1-only
`only-optimize` trace copy was created at
`/private/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster/CabolBlaster/TheoremsBank00HSource1RewriteOnlyOptTrace20260719.lean`
by inserting `blaster (only-optimize: 1)` immediately before the existing
`cabol_bank00_probe_target`. The unmodified current optimizer also timed out
under 420s before trace emission
(`/tmp/cabol-bank00-nextproof-hsource1-onlyopt-baseline-20260719.log`,
exit 124). For this frontier, use raw theorem-shape traces plus narrow
generated-helper compile/target tests; a full hSource1 `only-optimize` trace
is too expensive to classify reducer movement.

2026-07-05 bank-02 indexed-projection recheck: a fresh
`/tmp/cabol-bank02-current-projection-proof/bank-02-mutual-exclusion.blaster`
run used the current singular indexed-output theorem prelude, including
output-record/address/datum splitting plus local projections for the
output 0 account continuation, output 1 bank lovelace, and output 2
attacker payout source facts. `Spec`, `Prepared`, and `Obligations` all
built for the same nonrecursive 83,895-byte / 1,030-line / 159-builtin
profile, but strict `CabolBlaster.Theorems` still timed out after the
full 1200s Lake cap. At that checkpoint, Bank-02 remained theorem/SMT
proof-search after fast optimization, not missing indexed-output
source-fact projection.
Scratch theorem modules in the preserved workspace then showed the
generated prelude leaves exactly four residual spending goals before the
final solver. Adding `try simp_all; try omega` before the final solver
did not build under a 300s shell cap, and replacing the final solver with
`blaster (timeout: 1)` still timed out under a 180s shell cap. A later
transparent-datum contradiction split cases the valid-context fact tying
`inputData1.txInInfoResolved.txOutDatum` to the spending input datum
after the generated own/input datum split; a scratch trace reduced the
residual Bank-02 spending goals from four to two. A fresh strict
`/tmp/cabol-bank02-transparent-proof/bank-02-mutual-exclusion.blaster`
run with `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s
Lake timeout still built `Spec`, `Prepared`, and `Obligations`, but
strict `CabolBlaster.Theorems` timed out after the full cap. The next
Bank-02 pass should target a smaller residual theorem or deeper prepared
residual bridge, not source count witnesses, generic pre-solver
simplification, solver-timeout tuning, or transparent-datum contradiction
splitting. A later bounded-context-tail theorem generator pass now
splits input/output list spines through the declared `FIELD-INDEX ...
OCCURS` bounds instead of stopping at the highest indexed source
predicate. A fresh
`/tmp/cabol-bank02-bound-tail/bank-02-mutual-exclusion.blaster` run
generated the expected finite `outputRest3` tail contradiction split and
rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
`CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
Treat the symbolic output-tail issue as closed; at that checkpoint,
Bank-02 was still final theorem/SMT proof-search work.
A later redeemer/tag theorem generator pass splits the current redeemer
payload after the structural context split, unfolds the
`cabolCurrentRedeemerConstrTagIs` source fact once, and then splits the
declared top-level redeemer fields used by Bank-02. A fresh
`/tmp/cabol-bank02-redeemer-tag-proof/bank-02-mutual-exclusion.blaster`
run rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
`CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
At that checkpoint, Bank-02 stayed open as theorem/SMT proof-search
work. A scratch spending datum payload split is explicitly ruled out as
a standalone fix: the fresh generated theorem failed earlier with a
deterministic `whnf` heartbeat and stack overflow at
`CabolBlaster/Theorems.lean:14`.

2026-07-06 bank-02 opaque-output-tail closure: the theorem generator now
keeps later outputs opaque for the Bank-02 indexed-output shape, omits
source-fact projections for those opaque tail outputs, skips redundant
tail spine splitting when only output 0 is exposed, imports
`PlutusCore.Data.Lemmas`, and simplifies projected `equalsData` facts
before the final solver. A fresh non-reused prep-CEK proof gate at
`/tmp/cabol-bank02-final-proof/bank-02-mutual-exclusion.blaster` built
`Spec`, `Prepared`, `Obligations`, and `CabolBlaster.Theorems`; the
theorem target built in 270s and reported `Valid`. Bank-02 is now strict
focused/Nix Blaster `Valid`, not remaining theorem/SMT proof-search.

2026-07-02 bank-09/bank-10/cheque witness follow-up: the remaining
unclosed source theorems now mirror more of their validator runtime
guards. Bank-09 carries the non-negative account-output balance check;
bank-10 carries the bank input lovelace equality witness matching its
bank-funds conservation check; bank-11 through bank-13 carry the cheque
account-balance transition equation, and bank-12/bank-13 also carry the
`BLAKE2B-224(CHEQUE-KEY) = OWNER-PKH` witness required by their owner
binding checks. A focused bank-12 `CabolBlaster.Spec`/`Obligations`
build verifies the new hash/equality witness shape, but a scratch
post-witness `CabolBlaster.Prepared` probe still timed out after 600s;
the strict bank proof matrix is therefore unchanged.

2026-07-02 bank-09 pruning follow-up: the Bank-09 source theorem now
drops proof-only config/reference-UTxO, current-spending-UTxO,
owner-datum, bank-lovelace-output, and zero-mint assumptions, and removes
the unused config/UTxO selections, owner and bank-lovelace redeemer
fields, reference-input bound, and mint value-map bounds from the
fixture metadata. The theorem still states the twin-bank exploit shape:
two bank inputs, one bank output, one account input/output transition,
account token witnesses, lower-bound input/output account datum-field
witnesses, non-negative account output balance, and an attacker lovelace
payment with `COUNT AT LEAST 1`. A fresh
`/tmp/cabol-bank09-lower-bound-fields` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 176,912-byte /
2,134-line / 305-builtin profile; the generated theorem has 10 source
hypotheses and 229 lines. Warmed `CabolBlaster.Theorems` still times out
after 300s, so Bank-09 remains theorem-side proof-search work.

2026-07-03 bank-09 optimizer/source-shape probe: a fresh current-HEAD
`/tmp/cabol-bank09-next-proof` regeneration rebuilds `Spec`,
`Prepared`, and `Obligations` quickly for the same nonrecursive profile,
but warmed `CabolBlaster.Optimize` times out under a 180s shell cap. A
scratch generated theorem that split and destructured all three bounded
input/output slots elaborated and reached Blaster, but warmed
`CabolBlaster.Theorems` still timed out under 180s. A source variant
that changed the twin-bank premise from exact `INPUTS ... COUNT 2` to
`COUNT AT LEAST 2` preserved the two-or-more bank-input witness and
generated the same profile, but warmed `CabolBlaster.Optimize` also
timed out under 180s, so the variant was not promoted. Keep Bank-09 on
optimizer/proof-shape work, not exact third-bank exclusion or shallow
bounded-slot destructuring. A later
`/private/tmp/cabol-bank09-lower-bound-fields` scratch theorem added
bank/account script-hash disjointness and split the input tail far
enough to close the impossible exactly-two-input branch. A trace-only
checkpoint after that input contradiction split prints
`after input contradiction split` and exits with `exit=0`, but the full
scratch theorem still times out under a 300s cap (`exit=124`), so this
branch shortcut is not Bank-09 closure.

2026-07-04 bank-09 output contradiction probe: reusing the preserved
`/private/tmp/cabol-bank09-lower-bound-fields/bank-09-twin-bank.blaster`
workspace, a trace-only scratch theorem confirmed the one-output branch
has both `hSource2 : cabolHasScriptAddress bank outputData1 = true` and
`hSource6 : cabolHasScriptAddress account outputData1 = true`.
Adding the same bank/account script-hash disjointness bridge over
`outputData1` closes that same-slot branch; a trace checkpoint after the
new output contradiction split prints `after output contradiction split`
and exits with `exit=0`. The full scratch theorem still times out under
a 180s cap (`exit=124`), so output same-slot contradiction is useful
branch cleanup but not Bank-09 proof closure.

2026-07-04 bank-09 role-dispatch probe: a scratch
`TheoremsRoleDispatch.lean` variant in the same preserved workspace keeps
the cheap input and output script-hash contradiction splits, then splits
bounded input/output tails to concrete role cases and destructures the
bank/account input/output count witnesses before final simplification.
The module replayed `Prepared` and entered
`CabolBlaster.TheoremsRoleDispatch`, but still timed out under a 600s
wall cap (`exit=124`). Do not promote role dispatch alone; Bank-09 still
needs a deeper optimizer/proof-shape or residual theorem bridge.

2026-07-06 bank-09 indexed-role source scratch: a fresh
`/tmp/cabol-bank09-indexed-role-proof/bank-09-twin-bank.blaster`
generation added indexed witnesses for bank inputs 0/1, account input 2,
bank output 0, account output 1, and attacker payout output 2 while
keeping the exact bank/account count witnesses required by the validator.
The generated manifest stayed nonrecursive at 176,912 bytes / 2,134
lines / 305 builtins. Warmed `Spec`, `Prepared`, and `Obligations` built,
but strict `CabolBlaster.Theorems` timed out under a 420s cap and left
no `Theorems.olean`. A trace-only module built in 6.9s but still had six
residual `isSuccessful` goals and 6,924 log lines, larger than the
current six-goal trace. Do not promote indexed role witnesses as Bank-09
closure.

2026-07-06 bank-09 indexed-role plus redeemer split scratch: the
preserved indexed-role workspace was patched locally to split the
redeemer constructor/field spine before the final theorem search and to
simplify the Bank-09 redeemer accessors against `hValidContext1..4` and
the source facts. A direct Nix-backed
`lake env lean CabolBlaster/Theorems.lean` run timed out under a 420s
cap (`/tmp/cabol-bank09-redeemer-split-strict.log`) with no Lean type
error and no `Theorems.olean`. Keep the generator's broad redeemer-split
guard in place; the combined indexed-role/redeemer split is residual
evidence, not Bank-09 closure.

2026-07-06 bank-09 redeemer-tag premise probe: a fresh
`/tmp/cabol-bank09-tag-premise-probe/bank-09-twin-bank.blaster`
generation added `CURRENT-REDEEMER CONSTR-TAG IS 0` to the source
theorem premise. The generator emitted the expected source hypothesis and
valid-context bridge, and the nonrecursive 176,912-byte / 2,134-line /
305-builtin profile built `Prepared` and `Obligations` under the
prep-CEK profile. Strict `CabolBlaster.Theorems` still timed out after
the full 1200s Lake cap, so the source variant was reverted. Do not
promote the redeemer-tag premise alone; Bank-09 remains theorem
proof-shape work, not missing current-redeemer tag Blasterization.

2026-07-06 bank-09 combined residual-shape probe: reusing
`/private/tmp/cabol-bank09-lower-bound-fields/bank-09-twin-bank.blaster`,
a scratch theorem combined the earlier bounded input/output-tail record
split with the branch-local bank/account script-hash disjointness
bridges and final `dsimp`. The trace-only
`CabolBlaster.TheoremsPatchedOutputContradictionDsimpTrace` built and
shrunk Bank-09 to two direct `isSuccessful` residuals in 2,292 lines,
down from both the six-residual patched trace and the four-residual
disjointness/`dsimp` trace. Adding `simp_all` after `dsimp` trimmed the
trace to 2,236 lines but kept the same two residuals. Both matching
strict modules timed out under 300s direct Lean caps, so the combined
shape is residual-layout progress only, not Bank-09 strict closure or a
generator-promotion candidate.

2026-07-06 bank-09 attacker-count bridge probe: in the same preserved
workspace, a standalone `CabolBlaster.TestAttackerCount` scratch proves
two-output and three-output bridge lemmas from the surviving `hSource9`
attacker-payout disjunction into
`cabolIntegerAtLeast (cabolOutputsAtAddressLovelaceAtLeastCount ...) 1`.
That scratch builds directly. Feeding the derived `hAttackerCount` into
`CabolBlaster.TheoremsPatchedOutputAttackerCountTrace` keeps the two
direct `isSuccessful` residuals, now with the count bridge visible in
context, and grows the trace to 2,418 lines. The matching strict theorem
still times out under a 300s direct Lean cap. A `#print` probe confirms
the prepared `prop` is a generated `cabolRunDataListOpResidual` term;
plain `unfold applied_bank_09_twin_bank_double_satisfaction_defect`
fails at the field projection, and `simp [applied_bank_09...]` leaves
the same two residuals. Treat attacker-count bridging and shallow
prepared-constant exposure as ruled out standalone Bank-09 closures.

2026-07-06 bank-09 prepared-prop CEK exposure probe: exact unfolding of
`applied_bank_09_twin_bank_double_satisfaction_defect.prop`, rather than
the generated wrapper, exposes the prepared
`cabolRunDataListOpResidual 9776` term. The standalone
`CabolBlaster.TestPreparedPropDsimp` scratch builds, and
`CabolBlaster.TheoremsPatchedOutputPropDsimpTrace` carries the same
projection into the narrowed Bank-09 theorem tail, producing a 5,765-line
trace over the compiled CEK frame/environment residual. The matching
strict `CabolBlaster.TheoremsPatchedOutputPropDsimp` theorem still timed
out under a 300s direct Lean cap with no type or import error. Bank-09 is
therefore not missing source Blasterization or a shallow prepared-wrapper
unfold; the remaining blocker is a branch-local prepared CEK residual
bridge below `.prop`.

2026-07-06 bank-09 txInfo-list NullList residual probe: a scratch
runner-side Blaster proof-fastpath patch recognized `cabolRunDataListOpResidual`
operation `2` over known `txInfo...ToListData` applications whose source
list is visibly empty or nonempty. A fresh non-reused prep-CEK run in
`/tmp/cabol-bank09-known-list-null-probe/bank-09-twin-bank.blaster`
rebuilt the patched `OptimizeApp` module plus Bank-09 `Prepared` and
`Obligations`, proving the helper elaborates in the generated checkout.
However `CabolBlaster.Optimize` still timed out after the full 600s cap,
and a warmed direct `CabolBlaster.Theorems` build in the same workdir also
timed out after 600s with no `Theorems.olean`. The scratch patch was not
promoted. Do not retry the shallow known-list/null-list residual bridge as
standalone Bank-09 closure; the later residual-error probe below
supersedes the earlier “deeper CEK success bridge” classification. A
same-workdir
`CabolBlaster.TheoremsResidualUnfold` scratch that added final
`dsimp [applied_bank_09_twin_bank_double_satisfaction_defect.prop]`,
unfolded `cabolRunDataListOpResidual`, and simplified
`CardanoLedgerApi.V3.Contexts.txInfoInputsToListData` also timed out under
a 300s direct Lean cap, so direct residual unfolding is likewise ruled out
as a shallow closure.

2026-07-06 bank-09 residual-error probe: the preserved
`/private/tmp/cabol-bank09-lower-bound-fields/bank-09-twin-bank.blaster`
workspace now contains `CabolBlaster.Bank09ResidualErrorProbe`. It proves
by definitional reduction that the exact post-`.prop` trace stack
`[RightApplicationOfValue (VBuiltin IfThenElse [] (ArgV ⊙ ArgV ⊙ One ArgV)),
  LeftApplicationToTerm (Delay (Const (Integer 0))) ρ, ForceFrame]`
turns `cabolRunDataListOpResidual 9776 ... 2
(txInfoInputsToListData [i1, i2, i3])` into `State.Error`, and therefore
is not `isSuccessful`. A Bool bridge from `cabolBoolHolds` /
`cabolIntegerAtLeast` into `= true` also typechecks in
`CabolBlaster.TheoremsPatchedOutputPropDsimpTrace`, but the residual still
ends at the same private `txInfoInputsToListData.go✝` CEK state. Treat the
next Bank-09 pass as resolving an apparent theorem/source/compiled-branch
alignment issue, not as a final-SMT timeout or another source-level
Blasterization gap.

2026-07-06 bank-09 full-stack / normalization follow-up: a fresh
non-reused run at
`/tmp/cabol-bank09-normalized-residual/bank-09-twin-bank.blaster` built
`Spec`, prep-CEK `Prepared`, and `Obligations`, but strict
`CabolBlaster.Theorems` timed out after the full 1200s cap. The same
workspace's only-optimize diagnostic also timed out under a 300s direct
cap. A scratch `CabolBlaster.TheoremsTrace` with the final `blaster`
replaced by `trace_state; admit` rebuilt quickly and exposed six
branch-local `isSuccessful (applied_bank_09...prop ctx)` goals. Printing
the prepared prop showed the earlier three-frame residual-error proof is
a useful negative control over a hand-isolated stack, not the whole
prepared continuation: the generated prop contains the larger lazy
`IfThenElse` continuation, including later branch/application frames. A
tiny scratch `TinyIfNullPrepRepro` proved the isolated
`ifThenElse (nullList xs) (delay 0) (delay 1)` shape prepares and reduces
correctly for empty and nonempty lists. An experimental runner-side
normalization of residual list arguments compiled and passed the manifest
runner, but did not close Bank-09 or make `CabolBlaster.Optimize` cheap,
so it was reverted. Keep Bank-09 classified as full prepared CEK
continuation / optimizer proof-shape work over the mapped
`txInfoInputsToListData` branch, not source Blasterization or a generic
lazy-`IfThenElse` prep bug.

2026-07-07 bank-09 current-normalized residual repro: copying the best
branch-cleanup and `.prop`/attacker-count traces into the fresh
`/tmp/cabol-bank09-normalized-residual/bank-09-twin-bank.blaster`
workspace reproduces the earlier boundary. The branch cleanup leaves two
direct `isSuccessful` residuals in
`/tmp/cabol-bank09-current-branch-trace.log` (2,292 lines), and the
`.prop`/attacker-count trace leaves two residuals in
`/tmp/cabol-bank09-current-prop-dsimp-trace.log` (5,657 lines) at the
private `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.go✝` CEK
state, with attacker-count and non-negative balance booleans already
simplified to `True`. Keep Bank-09 on the private mapped-input CEK
continuation / theorem-source alignment path.

2026-07-07 bank-09 indexed-slot replay: a current scratch rewrite made
the source theorem concrete over `INPUT 0`/`INPUT 2` bank witnesses,
`INPUT 1` account asset/datum witnesses, `OUTPUT 0` bank, `OUTPUT 1`
account asset/datum, and `OUTPUT 2` attacker-lovelace witnesses while
retaining the exact bank/account count guards. A fresh non-reused
prep-CEK run in `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster`
built `Spec`, `Prepared`, and `Obligations` for the same nonrecursive
187,522-byte / 2,263-line / 317-builtin UPLC profile; the generated
theorem became byte-smaller but line-larger (36,145 bytes / 407 lines
versus 38,916 bytes / 277 lines for the aggregate baseline). Direct
`CabolBlaster.Theorems` still timed out under a 600s cap, and a
trace-only copy with the final solver replaced by `trace_state; admit`
also timed out before reaching the trace under a 300s cap
(`/tmp/cabol-bank09-indexed-trace.log`). The source rewrite was reverted.
Do not promote the current indexed-slot rewrite as Bank-09 closure; it
does not yet attack the private mapped-input CEK continuation.

2026-07-07 bank-09 mapped-input boundary probe: in the preserved indexed
workspace at `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster`,
an isolated `txInfoInputsToListData [i1, i2, i3]` proof reproduced the
private `go✝` boundary from the `Recursor.map`-based V3 helper. A
scratch-only edit of the generated CardanoLedgerApi dependency to make
`txInfoInputsToListData` structurally recursive let
`CabolBlaster.Bank09MapperProbe` build directly
(`/tmp/cabol-bank09-direct-workdir-mapper-probe.log`). That mapper
rewrite was not promoted: a direct full indexed theorem replay was
manually interrupted after no quick closure, and a trace-only replay with
the same scratch dependency patch still leaves two
`cabolRunDataListOpResidual 9776` goals over
`Contexts.txInfoInputsToListData`
(`/tmp/cabol-bank09-direct-mapper-trace.log`). The private `go✝` no
longer appears in that trace scan, but the theorem remains open below
the full mapped-input CEK continuation.

2026-07-07 bank-09 op-2 residual continuation follow-up: the local
proof-fastpath patch now reduces the nonempty branch of
`cabolRunDataListOpResidual` operation 2 through
`cabolContinueValueSuccess`, matching the existing nil-branch treatment
instead of re-wrapping a raw `cabolContinueValue` state. The generated
patch shape is covered by `make test-blaster-manifest-runner`, and the
patched `Blaster.Optimize.Rewriting.OptimizeApp` module built in the
preserved `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster`
workspace. This is support progress, not Bank-09 closure: after deleting
the stale `TheoremsIndexedTrace` artifacts, a clean direct
`CabolBlaster.TheoremsIndexedTrace` rebuild still timed out under a
420s shell cap with no fresh `.olean`, and a direct
`CabolBlaster.Optimize` replay in the same workspace timed out under
180s. Keep the remaining Bank-09 work on a deeper mapped-input CEK
continuation bridge or a smaller branch-local proof.

2026-07-08 bank-09 fresh current-stack trace: a non-reused
`BLASTER_LAKE_PREP_CEK=1` run in `/tmp/cabol-bank09-next-bridge`
rebuilt generated source, prep-CEK `Prepared`, and `Obligations` for the
same nonrecursive 187,522-byte / 2,263-line / 317-builtin profile, then
timed out only in `CabolBlaster.Theorems` after the full 1200s Lake
wrapper. The generated `Theorems.lean` is 277 lines, `Spec.lean` is
1,559 lines, `Prepared.lean` is 22 lines, and `Obligations.lean` is 342
lines. A trace-only `CabolBlaster.TheoremsPropTrace` scratch copy builds
in the preserved package and emits six `isSuccessful` branches, six
`cabolRunDataListOpResidual 9776` goals over the V3
`txInfoInputsToListData.go` mapper, zero `txInfoOutputsToListData.go`
anchors, twelve `UnMapData` occurrences, and the concrete output-list
environment at `dbi_13`. This confirms Bank-09 is not missing source
Blasterization; it remains a mapped-input CEK continuation/proof bridge.

2026-07-08 bank-09 list-normalized continuation probe: reusing the
current-stack workspace at
`/tmp/cabol-bank09-current-run/bank-09-twin-bank.blaster`, a scratch
`CabolBlaster.TheoremsListNormTrace` guardedly unfolded the V3 input and
V2 output list mappers plus `cabolRunDataListOpResidual` after the same
`.prop`/`dsimp` boundary. It builds successfully and moves Bank-09 to
the same continuation class as Bank-07/08: six `isSuccessful` branches,
zero direct `cabolRunDataListOpResidual` terms, twelve
`cabolContinueValue 9776` anchors, thirty `txInfo*ToListData` anchors,
and twelve `UnMapData` occurrences in 23,094 log lines. The matching
`CabolBlaster.TheoremsListNormBlaster` theorem still timed out under a
300s shell cap after replaying prep-CEK `Prepared`, with no
`TheoremsListNormBlaster.olean`. Do not spend the next Bank-09 pass on
mapper/list normalization; target the prepared CEK/value continuation
tail or a smaller branch-local proof.

2026-07-15 bank-09 CEK environment compaction replay: after the narrow
CEK environment constructor guard was productized for the manifest
runner, a fresh non-reused Bank-09 run with `BLASTER_LAKE_OPT_TRACE=1` in
`/private/tmp/cabol-bank09-env-runner-20260715/bank-09-twin-bank.blaster`
rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp`,
`Blaster.Optimize.Basic`, `CabolBlaster.Spec`, prep-CEK `Prepared`, and
`CabolBlaster.Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 300s Lake cap. No `Theorems.olean` or
`Optimize.olean` was produced; `Spec`, `Prepared`, and `Obligations`
artifacts exist. The nonrecursive proof-preparation profile is unchanged
at 187,522 bytes / 2,263 lines / 317 builtins. The last complete traced
profile reached `progress@40984000`; app traversal samples were led by
`CekMachine.step.match_3` (897), `List.cons` (291),
`ifBoundOtherwiseError` (281), `evaluateBuiltinFunction.match_1` (268),
`runSteps` (214), and `runSteps.match_1` (181). The reduce-match log has
946 `runSteps.match_1` samples, 10 `dbi_13` samples, and 7 `UnMapData`
samples. This keeps Bank-09 classified as mapped-input CEK/value
continuation work; do not rerun plain env-compaction as the next bridge.

2026-07-02 bank-10 focused follow-up: a fresh generated-project run
after the bank-input lovelace witness rebuilds `CabolBlaster.Prepared`,
`Obligations`, and `Diagnostics` for the nonrecursive 116,917-byte /
1,424-line / 197-builtin profile. A warmed `CabolBlaster.Theorems` run
still times out after 300s. Scratch generated-theorem probes that split
bounded input/output lists more deeply and added a broad `simp_all`
before the final proof still timed out after 240s; a residual-inspection
probe with `simp_all` before a forced failure timed out after 60s. Keep
bank-10 classified as theorem/simplification scale over the finite
profile, not missing source Blasterization.

2026-07-07 bank-10 current-stack confirmation: a fresh non-reused
strict replay in
`/tmp/cabol-bank10-current-codex/bank-10-transfer.blaster` rebuilt
`Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap for the
nonrecursive 121,957-byte / 1,487-line / 203-builtin profile. A
trace-only theorem copy built in the same package and reduced the final
shape to one `isSuccessful` goal with one
`cabolRunDataListOpResidual 9790 ... 2` over the V3
`txInfoInputsToListData.go` worker, no `txInfoOutputsToListData` worker,
four `UnMapData` occurrences, and the value-total source equalities
`hSource7Eq` / `hSource9Eq` still in scope. Keep Bank-10 on the
native-asset/value-map continuation bridge path, not source
Blasterization or a plain mapper-normalization rewrite.

2026-07-05 bank-10 indexed-slot follow-up: the theorem now uses concrete
slot witnesses for the bank output lovelace (`OUTPUT 0`), bank input
lovelace (`INPUT 0`), and negative second account output datum
(`OUTPUT 2`), while keeping the non-ADA account token totals aggregate.
Fresh
`/tmp/cabol-bank10-indexed-slot-proof/bank-10-transfer.blaster` rebuilt
`Prepared`, `Obligations`, and `Diagnostics`; the generated theorem
projects indexed lovelace and datum-field source facts. Warmed direct
`CabolBlaster.Optimize` from the same workdir timed out after the full
1200s cap (`exit=124`) with no `Optimize.olean`, so Bank-10 remains
generic optimizer/proof-shape scale, not missing indexed-slot source
Blasterization.

2026-07-03 bank-10 optimizer check: a fresh current-HEAD
`/tmp/cabol-bank10-next-proof` regeneration records the same
nonrecursive 116,917-byte / 1,424-line / 197-builtin profile and a
236-line theorem. The cold run reached `CabolBlaster.Optimize` after
building `Spec`, `Prepared`, and `Obligations`; the warmed rerun replayed
`Prepared` quickly but `CabolBlaster.Optimize` timed out under a 180s
shell cap. Keep Bank-10 grouped with optimizer/proof-shape work, not
just final theorem SMT search.

2026-07-03 bank-10 traced optimizer follow-up: a preserved fresh
`/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster` workspace
rebuilt `Prepared` in 18s and `Obligations` in 24s, then timed out in a
direct 600s `CabolBlaster.Optimize` run with `BLASTER_LAKE_OPT_TRACE=1`.
The final `cabol-opt-profile.log` point was `progress@21640000`
(`funProp.calls=4006485`, `funProp.miss=3627322`,
`opaqueFallback=1997755`, `matchReduce.miss=27114`). The trace wrote
1,686 app-traversal samples and 399 opaque-fallback samples; the hot
heads are generic CEK/list shapes (`List.cons`,
`PlutusCore.UPLC.CekValue.Environment.NonEmptyEnvironment`,
`PlutusCore.Data.PlutusCore.DataInternal.Data.Constr`,
`PlutusCore.UPLC.CekMachine.Frame.LeftApplicationToTerm`) plus Cardano
API repr matchers, not a missing bank-specific source witness. No
`cabol-reduce-match-current.log` was emitted. Keep Bank-10 classified as
generic CEK/app optimizer scale over the current finite Blaster profile,
not missing source Blasterization.

2026-07-04 bank-10 inert-app optimizer probe: the same preserved
`/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster` workspace was
used for a scratch-only Blaster `Basic.lean` fast path that keeps deep
inert constructor apps compact before normal app traversal. The patched
local Blaster checkout compiled, but a direct `CabolBlaster.Optimize`
replay still timed out after 600s. The run emitted an empty
`cabol-opt-profile.log`, 2,634 app-traversal samples ending at
`event=24340000`, 235 opaque-fallback samples ending at `event=350000`,
and reduce-match diagnostics dominated by
`PlutusCore.UPLC.CekMachine.runSteps.match_1`. This rejects broad
constructor-app compaction as a sufficient Bank-10 fix and keeps the case
on generic CEK/app optimizer work.

2026-07-04 bank-10 Nat-literal match probe: the same preserved
`/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster` workspace was
patched scratch-only in `OptimizeMatch.lean` so direct constructor-pattern
matching treats Lean Nat literals as matching `Nat.zero` / `Nat.succ`
patterns. `lake build Blaster.Optimize.Rewriting.OptimizeMatch` completed,
and a direct `timeout 600s ... lake build CabolBlaster.Optimize` replay
rebuilt the patched optimizer stack but still timed out (`exit=124`).
The final fresh optimizer profile reached about `progress@22382000`; the
last complete profile point (`progress@22381000`) had
`reduceMatch.hit=70882`, `reduceMatch.miss=0`,
`reduceMatch.cacheHit=443125`, `appImplicit=13722562`, and
`opaqueFallback=268976`. The run emitted 412 reduce-match samples, 2,023
app-traversal samples, and 226 opaque-fallback samples; reduce-match
sampling remained dominated by `CekMachine.runSteps.match_1` with
`step.match_3` as the next CEK app-traversal head. This confirms the
Nat-literal direct matcher as a real local improvement, but not Bank-10
closure; the remaining blocker is CEK state/step residual traversal, not
the old Nat-pattern direct-match miss alone. A later runner follow-up
productized this narrow Nat-literal branch inside
`patch_match_fastpath()`: direct constructor-pattern matching now treats
Lean Nat literals as `Nat.zero` / `Nat.succ` patterns when the
`BLASTER_LAKE_PREP_CEK=1` match fast path is enabled. A fresh
`/tmp/cabol-bank02-natmatch` Bank-02 generated-project run rebuilt
`Spec` and `Obligations` from a clean dependency checkout, and warmed
`CabolBlaster.Optimize` still completed quickly in 3.9s with
`Undetermined`. This validates the runner patch shape without changing
the Bank-10 classification.

2026-07-04 bank-10 CEK-step reducer probe: the same scratch workspace
then patched `OptimizeApp.lean` with a small syntactic reducer for
`CekMachine.step` over obvious `State.Eval` / `State.Return` cases and
for `ifBoundOtherwiseError` over a concrete environment spine.
`lake build Blaster.Optimize.Rewriting.OptimizeApp` completed, and a
direct `timeout 300s ... lake build CabolBlaster.Optimize` replay still
timed out (`exit=124`). The final fresh optimizer profile reached
`progress@16417000` with `reduceMatch.hit=70888`,
`reduceMatch.miss=0`, `appImplicit=11070029`, and
`opaqueFallback=269628`. The trace emitted 412 reduce-match samples,
1,601 app-traversal samples, and 226 opaque-fallback samples; the top
app-traversal head shifted to `CekMachine.step.match_3` (571 samples),
with `ifBoundOtherwiseError` no longer in the top heads. Treat this as
evidence that direct CEK-step reduction helps one subshape but does not
close Bank-10; the next Bank-10 pass needs a more principled
`step.match_3` / builtin-return residual strategy, not a broader ad hoc
state reducer.

2026-07-04 bank-10 early direct-match probe: the preserved
`/private/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster`
workspace then exposed a scratch-only direct constructor-match wrapper in
`OptimizeMatch.lean` and called it from `Basic.lean` in
`AppOptimizeImplicitArgs` at the first safe alternative position, before
walking large matcher branch lambdas. The touched Blaster modules compiled
(`lake build Blaster.Optimize.Rewriting.OptimizeMatch
Blaster.Optimize.Basic`), but direct
`timeout 900s ... lake build CabolBlaster.Optimize` still timed out
(`status=124`) after `Prepared` and `Obligations` rebuilt. The final
optimizer profile reached `progress@38878000` with
`reduceMatch.hit=274971`, `reduceMatch.miss=0`,
`reduceMatch.cacheHit=76927`, `appImplicit=15204229`, and
`opaqueFallback=1188218`. The run emitted 1,024 reduce-match samples,
3,024 app-traversal samples, and 318 opaque-fallback samples. The old
`step.match_3` dominance dropped to 265 app samples (200 implicit), behind
`runSteps` (566), `runSteps.match_1` (434), and CEK state traversal
(`State.Eval` 292 / `State.Return` 241). Treat the early direct-match hook
as useful local evidence, but not closure; Bank-10 now needs a broader
`runSteps` / CEK state residual strategy rather than only a
`step.match_3` branch-walk shortcut.

2026-07-04 bank-10 runSteps / builtin-frame reducer probe: the same
scratch workspace then patched `OptimizeApp.lean` with a direct
`CekMachine.runSteps` reducer for literal fuel and syntactically reducible
`step` states, plus a narrow `Basic.lean` init-app hook so the reducer fires
before argument traversal. The touched modules compiled, but direct
`timeout 300s ... lake build CabolBlaster.Optimize` still timed out
(`status=124`). The runSteps-only profile reached `progress@11981000`; app
traversal dropped to `runSteps` 142, `runSteps.match_1` 72, and
`step.match_3` 36, but residual builtin argument frames remained. A second
scratch patch added CEK `State.Return` builtin-frame handling for
`RightApplicationOfValue`, `LeftApplicationToValue`, `ForceFrame`, and
known `ifArgV/Q`; those modules also compiled and a fresh 300s direct
optimizer replay still timed out. Its final profile reached
`progress@12016000` with `reduceMatch.hit=39419`,
`reduceMatch.miss=0`, `appImplicit=4125937`, and
`opaqueFallback=450348`, emitting 318 reduce-match samples, 1,059
app-traversal samples, and 245 opaque-fallback samples. The remaining top
heads were `runSteps` 129, `runSteps.match_1` 54, `State.Return` 43,
`evalBuiltin.match_1` 31, `step.match_3` 28, and
`ifArgVOtherwiseError.match_1` 13. This is a useful narrowing: generic
`ifArg` traversal is no longer the main blocker, but Bank-10 still needs a
direct `evalBuiltin` / builtin-result residual strategy before strict proof
closure.

2026-07-04 bank-10 evalBuiltin / early-hook probes: the same scratch
workspace then added a direct `evalBuiltin` reducer for concrete CEK
builtin results (integer arithmetic/comparisons, concrete `IfThenElse`,
data/list/pair wrappers and unwrappers) and kept the generated workdir for
inspection. The touched modules compiled, but a warm 300s
`CabolBlaster.Optimize` replay still timed out at `progress@13035000`
with `reduceMatch.miss=0`, `appImplicit=4411087`, and
`opaqueFallback=475804`; app traversal still sampled
`evalBuiltin.match_1` 47, `evaluateBuiltinFunction.match_1` 29,
`tryCatchSome` 61, `Option.some` 36, and 46 `runSteps` apps whose state
head was still `evalBuiltin`. A follow-up `Basic.lean` init-app
known-case hook compiled and improved the 300s optimizer profile to
`progress@14975000` with `reduceMatch.miss=0`, but still timed out with
`runSteps` 147, `runSteps.match_1` 64, `evalBuiltin.match_1` 48,
`tryCatchSome` 67, and `step.match_3` 24 in app traversal. A bounded
16-step `runSteps` chunking experiment also compiled, but the warm 300s
profile still timed out at `progress@13706000`; it lowered sampled
`runSteps` to 81, but left `evalBuiltin.match_1` 41,
`evaluateBuiltinFunction.match_1` 26, `tryCatchSome` 63, and
`step.match_3` 32. Do not promote the direct `evalBuiltin` or chunking
patches as closure yet. The next Bank-10 blocker is direct handling of the
remaining `runSteps.match_1` / `step.match_3` residuals around CEK
`State.Return` builtin frames and list/data builtin wrappers, not missing
source Blasterization.

2026-07-04 bank-10 return-frame fastpath probe: a fresh
`/tmp/cabol-bank10-return-frame-next/bank-10-transfer.blaster` workspace
tested an `OptimizeApp.lean` recognizer for `runSteps` / CEK
`State.Return` with a `RightApplicationOfValue (VBuiltin UnConstrData [])`
frame over `VCon (Const.Data ...)`. The patched Blaster dependencies
compiled through `OptimizeApp`, `Optimize.Basic`, SMT translation, and the
generated `Prepared` / `Obligations`, but warm direct
`timeout 900s ... lake build CabolBlaster.Optimize` still timed out in the
final optimizer step. The trace did not show the new path firing: sampled
logs contained no `UnConstrData`, `State.Return`, `CekMachine.runSteps`,
`cabolReturnFrameSuccess`, or `cabolRunStepsReturnFrameSuccess`; the lone
`RightApplicationOfValue` sample was inside a 5,000-node `List.cons`
CEK stack argument, not a top-level reducible return state. The final
profile reached `progress@12042000` with `funProp.miss=2004546`,
`opaqueFallback=1115454`, and `structCache.miss=943838`. Do not promote
that fastpath as Bank-10 closure; the next target is avoiding or
summarizing repeated traversal of full `ScriptContext` / ledger
serialization paths and large CEK stack `LeftApplicationToTerm` frames.

2026-07-06 bank-10 mapper follow-up: the runner-level
`BLASTER_LAKE_PROOF_FASTPATH` patch now recognizes V2/V3 TxInfo
`...ToListPairData` mapper families and reduces known concrete source
list spines to `List (Data × Data)` through the existing `IsData.toData`
synthesis path. The hook is tried wherever the prior TxInfo
`...ToListData` reducer was tried: projection normalization, case
discriminator simplification, known-case sweeps, and the app optimizer
prelude. The change passed `make test-blaster-manifest-runner`, a fresh
real generated CTF-01 obligations smoke with `BLASTER_LAKE_PREP_CEK=1`,
`make test-blaster-manifest-validator`, `make test-blaster-ctf-driver`,
`make audit-cardano-ctf`, and `git diff --check`. Treat this as a safe
generic proof-fastpath productization, not as Bank-10 closure; the
focused replay evidence below keeps the optimizer-scale classification
unchanged.

2026-07-06 bank-10 pair-data replay: a fresh focused Nix run under the
current runner patch stack preserved
`/tmp/cabol-bank10-pairdata-opt/bank-10-transfer.blaster` and rebuilt
`CabolBlaster.Spec`, `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations`. `CabolBlaster.Optimize` then timed out after
the full 1200s Lake cap with no `Optimize.olean` or `Theorems.olean`.
The final profile reached `progress@48291000` with
`funProp.miss=8150825`, `opaqueFallback=4447295`, and
`structCache.miss=3830381`. The hot samples are still large CEK
environment / stack frames plus symbolic ledger serialization:
`Environment.NonEmptyEnvironment`, `LeftApplicationToTerm`,
`ScriptContext.1`, `TxInfo.2`, and V2/V3 `...ToListData` /
`...ToListPairData` workers over TxInfo projections such as redeemers,
withdrawals, data, inputs, outputs, signatories, and voters. The new
pair-data reducer only discharges known concrete list spines; Bank-10
still presents projection-backed symbolic mappers. Keep Bank-10
classified as optimizer/proof-shape scale, not missing source
Blasterization or a solved pair-data mapper issue.

2026-07-07 bank-10 exact-one/unique-lovelace replay: a fresh focused Nix
run with the current lowering stack preserved
`/tmp/cabol-bank10-after-unique-lovelace/bank-10-transfer.blaster` and
rebuilt `CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations`. `CabolBlaster.Theorems` then timed out after
the full 1200s Lake cap with no `Theorems.olean`. The generated UPLC is
nonrecursive at preparation level (`uplcTextBytes=121957`,
`uplcTextLines=1487`, `uplcBuiltinCount=203`) and contains the current
`cto_one2_*` exact-output-count and `sov_lov_one_*` unique-output
lovelace paths, with no `cto_eq_*` or `sov_lov_bound_*` names. Treat
this as proof-shape progress over Bank-10's source-level Blasterization,
not strict closure.

2026-07-07 bank-10 indexed-script theorem normalization: generated
spending theorems now use projected `hSource*IndexedScript` facts to
rewrite broad input/output `AT SCRIPT-HASH` aggregate hypotheses before
the final `blaster` call, then simplify selected script-hash constants.
In the preserved
`/tmp/cabol-bank10-after-unique-lovelace/bank-10-transfer.blaster`
workspace, the measured trace shrank from eight residual
`isSuccessful` branches to the single real exploit branch. A stronger
source-equality rewrite probe still timed out under a 600s shell cap, so
this is theorem-shape progress, not Bank-10 strict closure; the next
Bank-10 pass should target the remaining native-asset/value-map residual
or a branch-local proof bridge.

2026-07-07 bank-10 fresh indexed-script-normalized replay: a fresh
focused Nix run preserved
`/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster` and
rebuilt `CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations`; `CabolBlaster.Theorems` still timed out
after the full 1200s Lake cap. `CabolBlaster.Theorems.lean` is 348
lines and contains the new indexed-script rewrite block before the final
solver. A trace-only variant built in seconds and confirmed one residual
spending branch with surviving `hSource7Eq` and `hSource9Eq` native-token
aggregate equalities over `inputValue2/inputValue3` and
`outputValue2/outputValue3`. A post-unfold rewrite probe simplified the
source equalities but did not rewrite the compiled `isSuccessful
(applied_...prop ...)` goal; the real post-unfold rewrite probe timed
out under 300s. A later theorem-local aggregate bridge probe added
`hSourceAssetTotalEq1 := Eq.trans hSource7Eq hSource9Eq.symm` after the
indexed-script rewrites in
`CabolBlaster.TheoremsAggBridgeProbe`; that scratch module also timed
out under a 300s Nix/Lake cap
(`/tmp/cabol-bank10-agg-bridge-probe.log`). Keep the next Bank-10 work
on a compiled CEK/native-asset value-map bridge, not on more source
aggregate rewrites.

2026-07-07 bank-10 Value/Data.Map fast-path probe: a scratch
runner-side `OptimizeApp.lean` patch added `cabolKnownValueToData?`,
recognizing whnf `List (Data × Data)` values and reducing
`IsData.toData value` to `Data.Map value`. The patched optimizer module
compiled under Nix/Lake
(`/tmp/cabol-bank10-value-to-data-optapp.log`), and the helper has been
productized in `scripts/run_blaster_manifest.sh` with manifest-runner
coverage. The focused Bank-10 theorem still timed out under a 300s
scratch cap (`/tmp/cabol-bank10-value-to-data-theorems.log`), so this is
a local Blaster normalizer improvement, not Bank-10 strict closure. The
remaining Bank-10 blocker is continuation/value-map CEK replay below the
prepared residual.

2026-07-07 bank-10 Codex pre-SMT probe: direct replay of
`CabolBlaster.TheoremsRewriteTrace` in the preserved
`/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster`
workspace rebuilt successfully and saved
`/tmp/cabol-bank10-rewrite-trace-codex.log`. The residual is still one
spending branch with `hSource7Eq` / `hSource9Eq` over the two account
input and output native-token sums plus the compiled
`isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop
...)` goal. A scratch prop-shape module saved
`/tmp/cabol-bank10-prop-shape-probe.log` and showed the prepared prop
starts at `cabolRunDataListOpResidual 9790 ... 2
(txInfoInputsToListData.go ... txInfoInputs)`. A verbose final-theorem
probe with `blaster (timeout: 1) (verbose: 2)` reached only `Prepared`
replay and mapped-list debug output before the 360s shell cap
(`/tmp/cabol-bank10-verbose-probe-codex.log`), with no solver
`Valid` / `Undetermined` result. Keep Bank-10 classified as pre-SMT
theorem optimizer/elaboration work below the compiled CEK/native-asset
value-map continuation, not missing source Blasterization.

2026-07-07 bank-10 direct CEK bridge scratch: in the same preserved
`/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster`
workspace, `CabolBlaster.TheoremsCekBridgeProbe` copied the traced theorem
and unfolded `isSuccessful`, the prepared `.prop`, and the data-list /
pair-list / unConstr / unMap / continue-value CEK residual helpers after
the branch-local source rewrites. The module timed out before
`trace_state` under a 300s Nix/Lake cap
(`/tmp/cabol-bank10-cek-bridge-trace.log`). A scratch-only local Blaster
projection-spine normalizer then compiled
`Blaster.Optimize.Rewriting.OptimizeApp`
(`/tmp/cabol-bank10-projection-spine-optimizeapp.log`), but
`CabolBlaster.Optimize` still timed out under a 600s cap
(`/tmp/cabol-bank10-projection-spine-optimize.log`). This rules out both
direct theorem-side compiled-prop unfolding and projection-only mapped-list
normalization as Bank-10 closure paths; the next useful work remains a
deeper compiled CEK/native-asset value-map continuation bridge or a smaller
semantic helper.

2026-07-07 bank-10 UnMapData residual fast-path follow-up: the
runner-level proof-fastpath now reduces concrete `UnMapData` applications
and `cabolRunUnMapDataResidual` states over `Data.Map xs` to
`ConstPairDataList xs`, with manifest-runner coverage. A fresh focused
Nix optimize run preserved
`/tmp/cabol-bank10-unmap-fastpath/bank-10-transfer.blaster`; the patched
`Blaster.Optimize.Rewriting.OptimizeApp` compiled, and the generated
project rebuilt `CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`,
and `CabolBlaster.Obligations`; an earlier direct optimize replay still
timed out after the full 1200s Lake cap with no `Optimize.olean`. A fresh
current-stack strict replay in
`/tmp/cabol-bank10-current-run/bank-10-transfer.blaster` now gets past
preparation and obligations, then times out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap with no
`Theorems.olean` (`/tmp/cabol-bank10-current-run.log`). Treat this as
reusable compiled CEK proof support and theorem/proof-shape progress, not
Bank-10 closure; the next Bank-10 work must target the whole
mapped-input/value-map continuation or a smaller branch-local proof
bridge.

2026-07-08 bank-10 current-run list-normalized continuation probe: in the
fresh current-stack workspace
`/tmp/cabol-bank10-current-run/bank-10-transfer.blaster`,
`CabolBlaster.TheoremsListNormTrace` explicitly unfolds the final branch
through `cabolRunDataListOpResidual` and builds. The saved trace
(`/tmp/cabol-bank10-current-listnorm-trace.log`) has one `isSuccessful`
goal, zero direct `cabolRunDataListOpResidual` terms, two
`cabolContinueValue 9790` anchors, five TxInfo input/output list
normalization references, four `UnMapData` occurrences, and surviving
`hSource7Eq` / `hSource9Eq` value-total equalities. The matching
`CabolBlaster.TheoremsListNormBlaster` copy with `blaster (timeout: 10)`
times out under a 300s shell cap after replaying prep-CEK `Prepared`, with
no `TheoremsListNormBlaster.olean`
(`/tmp/cabol-bank10-current-listnorm-blaster.log`). Do not spend the next
Bank-10 pass on mapper/list normalization; target the prepared
CEK/native-asset value-map continuation or a smaller semantic bridge.
A follow-up theorem-side equality-simp copy in
`/tmp/cabol-bank10-valuemap-bridge-codex` added
`simp [hSource7Eq, hSource9Eq, PlutusCore.Data.equalsData]` before the
final `blaster` call. It still replayed `Prepared` and timed out with no
`TheoremsListNormBlaster.olean`; the first 300s run is captured at
`/tmp/cabol-bank10-valuemap-bridge-simp-300.log`, and a warmed
pipefail-checked 60s replay records `EXIT:124` in
`/tmp/cabol-bank10-valuemap-bridge-simp-60.log`. Do not retry a shallow
value-total equality simplification as Bank-10 closure.
A later value-map spine split proof check in
`/private/tmp/cabol-bank10-valuemap-split-codex` copied the trace-only
splits for `inputValue2`, `inputValue3`, `outputValue2`, and
`outputValue3` into `CabolBlaster.TheoremsListNormBlaster`. The first
300s build hit the module's existing 2M heartbeat cap before the final
solver (`/private/tmp/cabol-bank10-valuemap-split-blaster-300.log`);
raising only the scratch module cap to 8M got past that elaboration
boundary, but the proof still timed out after prep-CEK `Prepared` with no
`TheoremsListNormBlaster.olean`
(`/private/tmp/cabol-bank10-valuemap-split-blaster-300b.log`). Treat the
value-map split as trace/debug support, not a standalone Bank-10 closure.

2026-07-08 bank-10 indexed asset fact probe: the Bank-10 theorem now
adds per-slot account-token witnesses for input 1, input 2, output 1,
and output 2, each requiring the account policy/token quantity to be 1.
A fresh non-theorem run in
`/tmp/cabol-bank10-indexed-assets-codex/bank-10-transfer.blaster`
rebuilt `CabolBlaster.Spec` and `CabolBlaster.Obligations` under
prep-CEK. The generated theorem extracts
`hSource8IndexedAsset`, `hSource9IndexedAsset`,
`hSource12IndexedAsset`, and `hSource13IndexedAsset`, then rewrites the
matching indexed script facts through the branch. A direct strict theorem
build in the same patched workdir still timed out after 1200s with no
`Theorems.olean`. The trace module
`CabolBlaster.TheoremsIndexedAssetsTrace` builds, and
`/tmp/cabol-bank10-indexed-assets-trace.log` leaves one `isSuccessful`
goal below two `cabolContinueValue 9790` anchors, four `UnMapData`
occurrences, and the same V3 input mapper boundary. The useful new
evidence is that the indexed facts survive as high-level
`cabolAssetQuantityInValue policy token value = 1`, while the compiled
tail is still a bounded first-policy/first-token native-asset map scan.
Do not retry plain indexed fact addition as closure; this pre-bounded
trace is now baseline evidence for the bounded indexed-fact generator
follow-up below.

2026-07-08 bank-10 bounded indexed asset theorem facts: the Blaster
theorem generator now emits bounded, typed first-policy/first-token
native-asset scans for indexed input/output asset-total predicates when
linkage declares input/output value-map policy/token bounds. The fallback
without value-map bounds still uses `cabolAssetQuantityInValue`. The
generator regression suite passes with a new bounded indexed-asset
fixture, and regenerated Bank-10 theorem sources in
`/tmp/cabol-bank10-bounded-indexed2-codex/bank-10-transfer.blaster`
show the bounded scans in the aggregate and per-slot account-token facts
around `CabolBlaster/Theorems.lean:61`, `:63`, `:66`, `:69`, `:71`, and
`:74`, with projected facts `hSource8IndexedAsset`,
`hSource9IndexedAsset`, `hSource12IndexedAsset`, and
`hSource13IndexedAsset` still extracted later in the theorem prelude.
`CabolBlaster.Obligations` now builds in that workdir, but direct strict
`CabolBlaster.Theorems` still timed out under the full 1200s cap
(`exit=124`) with no `Theorems.olean`. This removes the
recursive-vs-bounded theorem-fact mismatch from the Bank-10 blocker list;
Bank-10 remains open as theorem/proof-search over the bounded
native-asset/value-map CEK continuation.

2026-07-08 bank-10 constant data CEK reducer follow-up: the manifest
runner now recognizes constant-argument `MapData`, `ListData`, `IData`,
`BData`, `UnListData`, and `UnBData` builtin applications in
`cabolEvalBuiltinSuccess?`, mirroring the upstream specialized CEK
preprocessor for already-concrete values. A fresh non-reused Bank-10 run
in `/tmp/cabol-bank10-bdata-codex/bank-10-transfer.blaster` compiled the
patched `Blaster.Optimize.Rewriting.OptimizeApp` module and rebuilt
`CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations` for the same nonrecursive 121,957-byte /
1,487-line / 203-builtin profile. Direct strict
`CabolBlaster.Theorems` still timed out under the full 1200s cap
(`exit=124`), with `Prepared.olean` and `Obligations.olean` present but
no `Theorems.olean`. Keep the constant data reducers as reusable CEK
proof support; they do not close the bounded Bank-10 native-asset/value
continuation.

2026-07-08 bank-10 constant-data opt-trace follow-up: a fresh
`BLASTER_LAKE_OPT_TRACE=1` replay preserved
`/tmp/cabol-bank10-opttrace-bdata-codex/bank-10-transfer.blaster`. The
first generated-project run timed out while compiling the traced
dependency stack just after `Blaster.Optimize.Rewriting.OptimizeApp`;
a direct warmed rerun built `CabolBlaster.Spec`, prep-CEK
`CabolBlaster.Prepared`, and `CabolBlaster.Obligations`, then timed out
in generated `CabolBlaster.Optimize` after 300s with no
`Optimize.olean`. The final profile reached `progress@5789000`
(`init=1822091`, `appImplicit=1719172`, `appExplicit=1699742`,
`funProp.calls=1076525`, `funProp.miss=956328`,
`opaqueFallback=536192`, `structCache.store=452050`). App traversal
samples are dominated by `List.cons`, CEK
`Environment.NonEmptyEnvironment`, `Data.Constr`, Nat arithmetic,
`Blaster.dite'`, `Data.List` / `Data.Map` / `Data.B` / `Data.I`,
`VCon`, and V3 `txInfoInputsToListData.go`; opaque-fallback samples are
led by `<fvar>`, `List.cons`, Nat arithmetic, propositions, options,
and Data constructors. Tail samples repeatedly traverse full
`ScriptContext` / TxInfo serialization and CEK environment/frame
payloads, including `Frame.LeftApplicationToTerm` at depth 110 and
Data wrappers around TxInfo mapper workers. Classify this as reusable
diagnostic evidence: constant data reducers plus bounded indexed asset
facts do not close Bank-10, and the next plausible implementation work
is a guarded CEK/value-map continuation bridge below `cabolContinueValue`
rather than broad constructor compaction, mapper/list normalization,
source Blasterization, or another single data-builtin reducer.

2026-07-08 bank-10 current op-2 / CaseScrutinee follow-up: a fresh
non-reused focused run with the current runner's op-2
`cabolResidualListCasesProp` path preserved
`/tmp/cabol-bank10-current-prop-run/bank-10-transfer.blaster`. It
rebuilt the patched Blaster stack, `Spec`, prep-CEK `Prepared`, and
`Obligations`, then timed out only in `CabolBlaster.Theorems` after the
full 1200s Lake cap with the same nonrecursive 121,957-byte /
1,487-line / 203-builtin profile (`/tmp/cabol-bank10-current-prop-run.log`).
A scratch runner-side `Frame.CaseScrutinee` continuation step in the
copied workspace `/tmp/cabol-bank10-case-scrutinee-codex` added concrete
branch selection for known boolean scrutinees (`false` branch 0, `true`
branch 1) to `cabolContinueValueSuccess`. The patched
`Blaster.Optimize.Rewriting.OptimizeApp` compiled
(`/tmp/cabol-bank10-case-scrutinee-optapp.log`), but the generated
Bank-10 theorem still timed out with no `Theorems.olean`; the first 300s
run and warmed 1200s replay are preserved at
`/tmp/cabol-bank10-case-scrutinee-theorems-300.log` and
`/tmp/cabol-bank10-case-scrutinee-theorems-1200.log`. Do not promote the
CaseScrutinee frame step as Bank-10 closure; the remaining bridge is
deeper in the native-asset/value-map continuation.
A same-shape CEK arithmetic scratch in
`/tmp/cabol-bank10-addinteger-codex` added `AddInteger` and
`SubtractInteger` handling to `cabolEvalBuiltinSuccess?`. It compiled
`Blaster.Optimize.Rewriting.OptimizeApp`
(`/tmp/cabol-bank10-addinteger-optapp.log`), but the first 300s theorem
run and a warmed 1200s replay still timed out with no `Theorems.olean`
(`/tmp/cabol-bank10-addinteger-theorems-300.log`,
`/tmp/cabol-bank10-addinteger-theorems-1200.log`). A combined scratch in
`/tmp/cabol-bank10-case-add-codex` applied both the boolean
CaseScrutinee step and Add/Subtract CEK builtin step; it also compiled
(`/tmp/cabol-bank10-case-add-optapp.log`) and then timed out under the
full theorem cap (`/tmp/cabol-bank10-case-add-theorems-1200.log`). Do not
promote either arithmetic stepping alone or the combined helper as
Bank-10 closure.

2026-07-08 bank-10 mapped-list emptiness fastpath: the manifest runner
now productizes a pure known-mapped-list emptiness shortcut for op-2
`NullList` data-list and pair-data-list residuals. The helper recognizes
known TxInfo/signatory serializers over concrete `List.nil` / `List.cons`
spines and, when `remaining` and `stack` have no loose bound variables,
returns the direct false continuation for nonempty lists instead of
constructing a residual `List.casesOn` proposition. A fresh non-reused
Bank-10 replay in
`/tmp/cabol-bank10-mapped-empty-codex/bank-10-transfer.blaster` compiled
the patched `Blaster.Optimize.Rewriting.OptimizeApp` and rebuilt
`CabolBlaster.Spec` plus `CabolBlaster.Obligations`. The strict theorem
target in the same workdir still timed out under the full 1200s cap
(`exit=124`) after prep-CEK `Prepared`, with no `Theorems.olean`. Keep
the mapped-list emptiness shortcut as reusable proof support; it does
not close Bank-10 or change the remaining classification away from
bounded native-asset/value-map continuation proof search.

2026-07-09 bank-10 current-stack replay and trace: a fresh focused Nix
gate in `/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster` rebuilt
`Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap with the same
nonrecursive 121,957-byte / 1,487-line / 203-builtin profile. A scratch
trace copy, `CabolBlaster.TheoremsBank10Trace`, built successfully and
emitted `/tmp/cabol-bank10-next-bridge-trace.log`; the raw post-prelude
goal still has one `isSuccessful`, one `cabolRunDataListOpResidual 9790`
over `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.go`, and four
`UnMapData` occurrences. The current aggregate equality names are
`hSource7Eq` for inputs and `hSource11Eq` for outputs; older notes naming
`hSource9Eq` are stale for current HEAD. A scratch theorem-side
per-slot asset rewrite trace,
`CabolBlaster.TheoremsBank10AssetRwTrace`
(`/tmp/cabol-bank10-asset-rw-trace.log`), compiled but left the same raw
anchor counts, so do not promote that generator prelude as closure. A
follow-up scratch in the same workdir threaded the Blaster equality map
through the local CEK success helpers and rewrote extracted integer
payloads before `AddInteger`, `SubtractInteger`, `EqualsInteger`,
`LessThanInteger`, and `LessThanEqualsInteger` CEK folding. The patched
`Blaster.Optimize.Rewriting.OptimizeApp` compiled
(`/tmp/cabol-bank10-cekeq-optapp.log`), and the trace rebuilt
(`/tmp/cabol-bank10-cekeq-trace.log`), but the raw anchor counts stayed
at one `cabolRunDataListOpResidual 9790`, one `isSuccessful`, and four
`UnMapData` occurrences; generated `CabolBlaster.Optimize` still timed
out under a 300s cap (`/tmp/cabol-bank10-cekeq-optimize.log`). A
contained follow-up is now productized in the manifest runner: the
equality map accepts `PlutusCore.Integer.Integer`, top-level Plutus
integer builtin operands are rewritten through the map, CEK integer
builtin payloads first try the bounded first-policy/first-token
native-asset amount shape before equality-map rewriting for `AddInteger`,
`SubtractInteger`, `EqualsInteger`, `LessThanInteger`, and
`LessThanEqualsInteger`, and closed CEK success-state arguments are
normalized once before the local success model. `make
test-blaster-manifest-runner` covers those injected lines. A direct
replay of the preserved Bank-10 workspace with that productized helper
rebuilt the patched `Blaster.Optimize.Rewriting.OptimizeApp`, Blaster/SMT
dependencies, `CabolBlaster.Spec`, prep-CEK `Prepared`, and
`CabolBlaster.Obligations`, then timed out in generated
`CabolBlaster.Optimize` under a 300s cap with no `Optimize.olean`
(`/tmp/cabol-bank10-native-eq-optimize-300.log`).
Do not promote this as Bank-10 closure; the next useful Bank-10 patch
remains a guarded bounded native-asset/value-map continuation bridge or a
demonstrably stronger use of those aggregate facts inside the optimized
CEK tail. A later
scratch stack-prefix scaffold for the op-2 false continuation was also
left uncompiled/unpromoted because the useful branch is a per-slot
`= 1` asset check, not the aggregate `= 2` equality; a sound version must
reify the anonymous `dbi_*` bounded scanner body back to the exact
per-slot asset expression before consulting equality facts.

2026-07-15 Bank-10 CEK environment compact support: after the Bank-01
frame-list guard was productized, a fresh Bank-10 scratch showed that an
equally narrow CEK environment guard is reusable support rather than a
closure. The runner now injects `cabolKeepCekEnvironmentAppCompact?`,
which only preserves `PlutusCore.UPLC.CekValue.Environment.EmptyEnvironment`
with arity 0 and `NonEmptyEnvironment` with arity 3 across the generic
`Basic.lean` app traversal, using the same `stackContinuity` path as the
frame-list guard. `make test-blaster-manifest-runner` covers the injected
helper and Basic hooks. A fresh Nix replay with
`BLASTER_LAKE_OPT_TRACE=1` in
`/private/tmp/cabol-bank10-env-runner-20260715b/bank-10-transfer.blaster`
compiled patched `Blaster.Optimize.Rewriting.OptimizeApp`,
`Blaster.Optimize.Basic`, `CabolBlaster.Spec`, prep-CEK `Prepared`, and
`CabolBlaster.Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 180s Lake cap. No `Theorems.olean` or
`Optimize.olean` was produced, while `Obligations.olean` exists. The last
complete optimizer profile line is `progress@36324000` with 4.52M
function-property calls, 2.13M opaque fallbacks, and 1.99M
structural-cache stores. App traversal samples are still led by
`List.cons` (945), `Data.Constr` (385), `CekMachine.step.match_3` (373),
`ifBoundOtherwiseError` (119), `evaluateBuiltinFunction.match_1` (91),
`runSteps` (83), and `runSteps.match_1` (78). The reduce-match trace has
338 `runSteps.match_1` samples over literal fuel and concrete
`State.Eval` / `State.Return` tails, including builtin frames for
`IfThenElse`, `NullList`, `UnConstrData`, `EqualsData`, and `AddInteger`.
This support should stay, but the next Bank-10 proof patch needs to live
under the existing `isSuccessful` / `isHaltState` success-state model for
exact `runSteps` / `step` shapes; broad standalone
`ifBoundOtherwiseError` or generic app reducers remain too risky. A
scratch implementation of the shallow version of that idea in the same
workspace added exact `runSteps` / `cabolRunStepsDefault` recognition and
delegated concrete `State.Eval` / `State.Return` tails to
`cabolEvalTermSuccess` / `cabolContinueValueSuccess`. It compiled
`OptimizeApp` and `Basic`, but a warmed 180s `CabolBlaster.Theorems`
rebuild still timed out with no `Theorems.olean` or `Optimize.olean`
(`/tmp/cabol-bank10-runstates-scratch-theorems-180-20260715.log`). The
last complete profile reached only `progress@37079000`, and the trace
still had 343 `runSteps.match_1` samples. Do not promote that shallow
success-state recognizer as-is; the next version must reduce or summarize
the remaining builtin-frame/list-data CEK tail more deeply. A later
same-workspace exact `runSteps.match_1` reducer exposed the generated
matcher's `Halt`, `Error`, zero-fuel, and successor-fuel
`State.Eval` / `State.Return` cases and hooked it into the early
`Basic.lean` app/match decision points. It rebuilt
`Blaster.Optimize.Rewriting.OptimizeApp` and `Blaster.Optimize.Basic`,
but a 240s `CabolBlaster.Theorems` replay still timed out with no
`Theorems.olean` or `Optimize.olean`; `Obligations.olean` remains present
and no fresh trace log was produced by that non-traced replay. Do not
promote the direct matcher reducer either; Bank-10 still needs a deeper
success-state/builtin-frame bridge rather than another standalone
`runSteps.match_1` app shortcut.
A 2026-07-18 Step78 scratch in
`/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` narrowed
that bridge again. The baseline trace stopped at an option-wrapped
`BuiltinFunctions.List.headList` over the concrete three-input
`ConstDataList`, followed by the fixed `State.Return` prefix
`UnConstrData`, `SndPair`, `TailList`, `HeadList`, `UnConstrData`,
`SndPair`, `HeadList`, `UnConstrData`, `SndPair`, `HeadList`,
`EqualsData`, and `LeftApplicationToTerm (Var "dbi_8")`
(`/tmp/cabol-bank10-step78-trace-240-20260718.log`). Theorem-local
`simp` over `BuiltinFunctions.List.headList`, `tryCatchSome`,
`PlutusCore.List.headList`, `Pure.pure`, `Except.instMonad`, and
`Except.pure` collapsed that wrapper to
`match 9733, State.Return ... with ...`
(`/tmp/cabol-bank10-step78-except-pure-full-simp-trace-240-20260718.log`;
one `isSuccessful`, zero `runSteps.match_1` / `evalBuiltin.match_1` /
`Except.ok`, 40 `State.Return`, 35 `UnConstrData`, 14 `EqualsData`, and
three `UnMapData` occurrences). Extra CEK unfolds plus a post-collapse
`simp [step, evalBuiltin, evaluateBuiltinFunction]` still left the same
`State.Return` prefix
(`/tmp/cabol-bank10-step78-after-option-postsimp-trace-240-20260718.log`).
Do not spend another Bank-10 slot on theorem-local list/option
simplification alone, raising run-step limits, or a one-off exact-prefix
theorem. The guarded partial-builtin option normalizer is now
productized in the generated Blaster optimizer as
`cabolReduceListBuiltinFunctionApp?` and compile-smoked with a fresh
CTF-01 `CabolBlaster.Optimize` build. A fresh current-stack Bank-10
`CabolBlaster.Optimize` replay also builds, but warmed
`CabolBlaster.Theorems` still times out after 1200s with no
`Theorems.olean`; the next useful proof patch must pair that normalized
head/tail wrapper with a branch-local CEK/value-map scanner that
demonstrably crosses the `EqualsData` / `dbi_8` continuation before any
full proof replay.

2026-07-02 bank-10 pruning follow-up: the Bank-10 source theorem now
drops proof-only config reference-input, inflated/owner datum-field, and
zero-mint assumptions, keeps the exploit's negative-balance output plus
explicit `LT-INTEGER(NEGATIVE-BALANCE, 0)`, and removes the unused
config reference input, dead owner/inflated redeemer fields, reference
input bound, and mint value-map bounds from the fixture metadata. A fresh
`/tmp/cabol-bank10-pruned` run still rebuilds `Prepared`,
`Obligations`, and `Diagnostics`; the UPLC profile remains 116,917 bytes
/ 1,424 lines / 197 builtins because the removed fields were not runtime
reads. The generated theorem shrinks from 239 to 235 lines and from 27
to 26 valid-context hypotheses. A later source pass lowered the
negative-balance output datum witness to `COUNT AT LEAST 1`; the fresh
`/tmp/cabol-bank10-lower-bound-field` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for the same nonrecursive profile with
an 11-hypothesis, 235-line theorem. Warmed `CabolBlaster.Theorems` still
times out after 300s. Bank-10 therefore remains strict proof-search work,
not missing Blasterization or an over-broad source theorem.

2026-07-01 bank-04/bank-10 follow-up: the local prep-CEK patch now
residualizes symbolic `DataList` and `PairDataList` head/tail/null
operations instead of recursively splitting their unknown constructors
during preparation. Fresh generated-project runs then rebuild
`CabolBlaster.Spec`, `Prepared`, `Obligations`, and `Diagnostics` for
both bank-04 and bank-10; `CabolBlaster.Theorems` times out after 1200s
for each case. Both are therefore now classified as theorem-side
proof-search scale, not `Prepared` recursion failures or missing source
Blasterization.

2026-07-02 bank-04/bank-05 follow-up: both theorem witnesses now carry
the runtime account-balance transition equation by adding bank input
lovelace and the expected zero account continuation balance relation.
Fresh generated-project non-theorem targets still build with
nonrecursive profiles (`bank-04`: 116,159 UPLC text bytes / 1,417 lines /
208 builtins; `bank-05`: 131,429 bytes / 1,596 lines / 234 builtins).
Warmed `CabolBlaster.Theorems` runs still time out after 300s for both,
so the strict proof matrix is unchanged.

2026-07-02 bank-04 pruning follow-up: the forged-account lifecycle
theorem now drops proof-only config-reference, attacker-signature, and
owner-datum assumptions plus the matching unused config, signatory,
reference-input, and owner metadata. It keeps the forged account
input/output transition, bank-account lovelace relation, and attacker
payout that define the exploit shape. A fresh `/tmp/cabol-bank04-pruned`
run rebuilds `Prepared`, `Obligations`, and `Diagnostics` for a
nonrecursive 116,159-byte / 1,417-line / 208-builtin profile; the
generated theorem has 10 source hypotheses and 28 valid-context
hypotheses. A later source pass kept the exact account input/output
counts, then a 2026-07-05 indexed-slot pass replaced the lower-bound
datum/payout witnesses with concrete slot predicates: `INPUT 1` account
datum, `OUTPUT 0`/`INPUT 0` bank lovelace, `OUTPUT 1` zero account
continuation, and `OUTPUT 2` attacker payout. Fresh
`/tmp/cabol-bank04-05-indexed-slot-proof/bank-04-lifecycle.blaster`
rebuilt `Prepared`, `Obligations`, and `Diagnostics`; the generated
theorem projects indexed script, datum-field, lovelace, and output
facts. Warmed direct `CabolBlaster.Optimize` from the same workdir timed
out after the full 1200s cap (`exit=124`) with no `Optimize.olean`, so
Bank-04 remains optimizer/proof-shape work, not missing source
Blasterization.

2026-07-06 bank-04 current strict proof follow-up: a fresh
`/tmp/cabol-bank04-current-proof-20260706` run rebuilt generated source,
prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
116,159-byte / 1,417-line / 208-builtin profile, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
theorem copy in that preserved workspace built quickly and leaves six
residual `isSuccessful` branches with exact input/output count facts
(`hSource1`, `hSource2`, `hSource4`, `hSource7`), indexed
datum/lovelace/output projections, redeemer-field matcher facts, and the
prepared tail. Keep Bank-04 on prepared-residual/proof-shape work after
source-witness repair.

2026-07-17 bank-04 final-goal simplification probe: in the current
`/tmp/cabol-bank04-e28fff39/bank-04-lifecycle.blaster` workspace,
`CabolBlaster.TheoremsCurrentTrace` built in 3.9s and
`CabolBlaster.TheoremsCurrentTraceSimp` built in 2.7s. The unsimplified
trace is 6,437 lines; the `simp` trace is 6,059 lines and leaves six
direct `isSuccessful` goals at lines 943, 1927, 2911, 3896, 4882, and
5868. The matching real `CabolBlaster.TheoremsCurrentSimpProof` copy
replaced the trace/admit tail with `simp; blaster (timeout: 10)`, but
`/tmp/cabol-bank04-current-simp-proof-20260717.log` exited 124 under the
300s shell cap after replaying prep-CEK `Prepared`; no proof `.olean` was
produced. Treat this as trace-shape cleanup only, not Bank-04 strict
proof closure.

2026-07-08 Bank-04 structural-mapper / redeemer-prelude scratches:
two scratch-only proof-shape probes narrowed but did not close the
current Bank-04 strict gate. In
`/tmp/cabol-bank04-struct-mapper-codex`, changing the generated
CardanoLedgerApi V3 input and V2 output list-data mappers from
`Recursor.map` to structural recursion rebuilt
`CabolBlaster.TheoremsTrace` and removed the private
`txInfoInputsToListData.go` boundary from the trace, shortening it from
24,536 to 18,479 lines and reducing `cabolContinueValue` anchors from
12 to 6. The matching strict `CabolBlaster.Theorems` build still timed
out under a 300s cap after prep-CEK `Prepared`, with no
`Theorems.olean` (`/tmp/cabol-bank04-struct-mapper-theorems-300.log`).
A separate redeemer-prelude scratch in
`/tmp/cabol-bank04-redeemer-prelude-codex` destructured the redeemer
integer fields before the prepared tail and simplified `hSource10Eq` to
the concrete source equality `0 = a + (b - c)`, but it left the same six
`isSuccessful`, twelve `cabolContinueValue`, thirty
`txInfoInputsToListData.go`, six `UnMapData`, and arithmetic-builtin
trace counts as the baseline; the copied strict module
`CabolBlaster.TheoremsRedeemerPrelude` also timed out under 300s with no
`.olean` (`/tmp/cabol-bank04-redeemer-prelude-theorem-300.log`). Treat
both as residual-shape evidence only, not Bank-04 closure.
A combined scratch in `/tmp/cabol-bank04-combined-codex` applied the
structural mapper patch and the redeemer prelude together. Its
`CabolBlaster.TheoremsTrace` kept both improvements: no private
`txInfoInputsToListData.go` boundary, `hSource10Eq` simplified to
`0 = a + (b - c)`, six `isSuccessful` branches, six
`cabolContinueValue` anchors, twelve `UnMapData` occurrences, and a
16,195-line trace. The matching copied strict module
`CabolBlaster.TheoremsCombined` still timed out under a 300s cap after
prep-CEK `Prepared`, with no `.olean`
(`/tmp/cabol-bank04-combined-theorem-300.log`). Keep the next Bank-04
work below this smaller residual, not on repeating mapper/list
normalization or redeemer arithmetic prelude alone.
Layering the earlier Add/Subtract/UnIData CEK arithmetic fastpath on the
same combined scratch in `/tmp/cabol-bank04-combined-arith-codex`
compiled `Blaster.Optimize.Rewriting.OptimizeApp` in 23s, but
`CabolBlaster.TheoremsCombined` still timed out under a 300s cap after
rebuilding the patched optimizer stack, `Spec`, prep-CEK `Prepared`, and
`Obligations`, with no `.olean`
(`/tmp/cabol-bank04-combined-arith-theorem-300.log`). Do not retry the
arithmetic fastpath as a standalone Bank-04 closure; the remaining useful
Bank-04 work needs a deeper bridge over the smaller continuation/value
tail left by the combined trace.

2026-07-15 Bank-04 current optimizer trace: a fresh non-reused
`/private/tmp/cabol-bank04-current-trace-20260715/bank-04-lifecycle.blaster`
run with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 300s target cap rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations` for the current nonrecursive
126,806-byte / 1,547-line / 220-builtin Bank-04 profile. Generated
`CabolBlaster.Optimize` timed out after 300s with no `Optimize.olean`.
The final profile reached `progress@27427000`, with `init` 8.50M,
implicit app traversal 8.30M, explicit app traversal 8.24M,
`funProp` 4.73M calls / 4.71M misses, 2.36M opaque fallbacks, and
2.47M structural-cache stores. The trace logs contain 1,794 matching
structural app-traversal samples and 241 matching opaque-fallback
samples led by `List.cons`, `Data.Constr`, `Data.Map`, `Data.List`,
`CekValue.VCon`, `Environment.NonEmptyEnvironment`, CEK frames, and
TxInfo serializer workers (`txInfoInputsToListData`,
`txInfoOutputsToListData`, `txInfoProposalProcsToListData`, and
`voterMapToListPairData`). The generated Lean grep shows no new narrow
`cabolRunDataListOpResidual` bridge; this keeps Bank-04 in the same
structural optimizer/proof-shape class as Bank-01/05/10 under the
current runner, not source-level Blasterization or a malformed theorem.

2026-07-15 Bank-04 current-run CEK profile: a fresh non-reused replay in
`/private/tmp/cabol-bank04-current-run-20260715b/bank-04-lifecycle.blaster`
with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 300s target cap rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations`, then timed out in generated
`CabolBlaster.Optimize` with no `Optimize.olean`. The fresh profile
reached `progress@25204000`, with `init` 6.64M, implicit app traversal
14.52M, explicit app traversal 3.43M, `funProp` 1.47M calls / 1.25M
misses, 552k opaque fallbacks, and 243k structural-cache stores. Hot app
traversal is now led by CEK execution heads: `CekMachine.step.match_3`
(627), `ifBoundOtherwiseError` (182), `evaluateBuiltinFunction.match_1`
(165), `runSteps.match_1` (143), `ifBoundOtherwiseError.match_1` (129),
`List.cons` (128), and `runSteps` (127). Treat the older broad
Data/List structural lead as superseded for the current runner; Bank-04
needs a broader exact CEK `step`/builtin/`runSteps` residual strategy,
not another source-Blasterization or shallow Data-list compaction retry.

2026-07-03 bank-04 optimizer check: a fresh
`/tmp/cabol-bank04-proof-scratch` run rebuilt Bank-04 `Spec`,
`Prepared`, `Obligations`, and `Diagnostics`; warmed `Prepared` replay
completed in 1.1s for the nonrecursive 116,159-byte / 1,417-line /
208-builtin profile. Warmed raw `CabolBlaster.Optimize` timed out under
a 120s shell cap. Keep Bank-04 on the optimizer/proof-shape track under
the current reducer, not just as an unprofiled final-theorem timeout and
not as missing source Blasterization.

2026-07-03 bank-04 bounded-tail split probe: the same scratch workspace
tested a continuation-preserving theorem split that grouped
`try (rename_i ...; cases ... <;> simp ...)` around the second input
tail and second/third output tails, avoiding the invalid optional-name
shape from an earlier linear split. The modified theorem entered
Blaster instead of failing in Lean elaboration, but warmed
`CabolBlaster.Theorems` still timed out under a 180s shell cap. An
adjacent scratch variant also destructured the second input and
second/third output records and credentials with guarded `try` blocks;
it likewise reached Blaster and timed out under the same cap. Do not
promote bounded input/output tail splitting or extra bounded
record/address destructuring as standalone Bank-04 fixes; the remaining
blocker is still broader optimizer/proof-shape search over the finite
profile, not merely over-bound list tails.

2026-07-03 bank-04 optimizer trace: a fresh
`/tmp/cabol-bank04-opt-trace-next` run with `BLASTER_LAKE_OPT_TRACE=1`,
`BLASTER_LAKE_PREP_CEK=1`, and a 600s target cap rebuilt the preserved
116,159-byte / 1,417-line / 208-builtin profile. `Spec` replay included
the cold dependency build; warmed `Prepared` and `Obligations` replayed
quickly, then raw `CabolBlaster.Optimize` timed out after 600s. The
trace reached about 35.0M optimizer steps (`init`/implicit/explicit app
walks each around 10M, `funProp` about 6.45M calls / 5.88M misses, and
`opaqueFallback` about 3.22M), with fallback samples led by `List.cons`,
`Environment.NonEmptyEnvironment`, `Data.Constr`, and TxInfo/Data
serializers. A scratch `OptimizeReduced.lean` probe that optimized the
projected theorem shape rather than the raw named obligation still timed
out under a 240s cap after about 12.24M steps and the same
List/Data/CEK-environment traversal family. Treat Bank-04 with
Bank-01/05-style optimizer traversal scale work; there is no current
evidence of missing source Blasterization, a malformed generated
theorem, or a standalone bounded-tail proof gap.

2026-07-03 bank-04 projected-optimizer follow-up: a fresh current-HEAD
`/tmp/cabol-bank04-reduced-opt` run rebuilt `Spec`, `Prepared`, and
`Obligations` for the same nonrecursive 116,159-byte / 1,417-line /
208-builtin profile. A scratch `CabolBlaster.OptimizeReduced` module
copied the generated theorem proof prelude and replaced the final solver
call with `blaster (only-optimize: 1)` plus a diagnostic
`Blaster.Tactic.blasterProven` close; it replayed `Prepared` and then
timed out under a 600s shell cap. A narrower
`CabolBlaster.OptimizeProjected` module kept only the projected/cleared
hypotheses and skipped the theorem's structural `cases`/`simp` block;
it timed out under 300s, and a traced 180s rerun emitted no
`cabol-*` optimizer logs. Do not promote the simple Optimize/Theorems
projection-sharing refactor as a Bank-04 closure; the blocker is deeper
than raw bundled hypotheses or the standard theorem structural splits.

2026-07-04 bank-04 structural-constructor compaction retry: a fresh
`/tmp/cabol-bank04-structural-ctor-compact` workspace regenerated
Bank-04, rebuilt `Spec`, `Prepared`, and `Obligations` under the current
`BLASTER_LAKE_PREP_CEK=1` patch stack, then tested a scratch-only
Blaster optimizer patch that returns `mkAppN f args` directly for known
`List`/`Data`/CEK constructor heads after implicit arguments and before
explicit-argument traversal. The touched Blaster modules
`OptimizeApp`/`Basic` compiled, but generated `CabolBlaster.Optimize`
failed in 117.512s with the same `mkCstLet: unexpected pattern
expression` on `OfNat.ofNat Int 2`. Do not promote structural-only
constructor compaction without a literal/constant normalization fix in
the match normalizer; it still does not close Bank-04.
In the same workspace, a narrow `NormalizeMatch.mkCstLet` scratch patch
that recognizes `OfNat.ofNat` literal wrappers for `Nat`/`Int` compiled
and got past the immediate normalizer crash, but `CabolBlaster.Optimize`
then timed out under the 300s cap. Treat the literal-form support as a
prerequisite for any future constructor-compaction route, not as a
Bank-04 closure by itself.
2026-07-04 runner follow-up: the `BLASTER_LAKE_PROOF_FASTPATH` patch
now productizes that narrow `NormalizeMatch.mkCstLet` literal-wrapper
support, and `BLASTER_LAKE_PREP_CEK=1` inherits it. A preserved
Bank-04 scratch build of `Blaster.Optimize.Rewriting.NormalizeMatch`
compiled with the helper, and a fresh
`/tmp/cabol-ctf01-ofnat-normalize/ctf-01-sell-nft.blaster` generated
project built the real patched `NormalizeMatch`, `OptimizeMatch`,
`OptimizeApp`, `Optimize.Basic`, SMT translation stack, and generated
`CabolBlaster.Spec`/`Obligations` after warm direct Lake replay. This is
runner/tooling proof-shape hygiene only; the open Bank matrix is
unchanged.

2026-07-02 bank-05 pruning follow-up: the fake-config misconfiguration
theorem now drops proof-only attacker-signature and owner-datum
assumptions plus the matching unused signatory and owner metadata. It
keeps the fake-config reference input, fake-account input/output
transition, bank-account lovelace relation, and attacker payout that
define the exploit shape. A fresh `/tmp/cabol-bank05-pruned` run rebuilds
`Prepared`, `Obligations`, and `Diagnostics` for a nonrecursive
131,429-byte / 1,596-line / 234-builtin profile; the generated theorem
has 12 source hypotheses and 29 valid-context hypotheses. A later source
pass kept the exact fake-account input/output counts, then a 2026-07-05
indexed-slot pass replaced the fake-account datum, bank lovelace, and
attacker-payout witnesses with concrete `INPUT 1`, `OUTPUT 0`,
`INPUT 0`, `OUTPUT 1`, and `OUTPUT 2` predicates while leaving the
non-ADA fake-account token total aggregate intact. Fresh
`/tmp/cabol-bank04-05-indexed-slot-proof/bank-05-misconfiguration.blaster`
rebuilt `Prepared`, `Obligations`, and `Diagnostics`; the generated
theorem projects indexed script, datum-field, lovelace, and output
facts. Bank-05 remains optimizer/proof-shape work under the prior strict
proof evidence, not missing source Blasterization.

2026-07-03 bank-05 optimizer RCA: a fresh
`/tmp/cabol-bank05-proof-scratch` run rebuilt Bank-05 `Spec`,
`Prepared`, `Obligations`, and `Diagnostics`; warmed `Prepared` replay
completed in 990ms for the nonrecursive 131,429-byte / 1,596-line /
234-builtin profile. Warmed `CabolBlaster.Optimize` timed out under a
120s shell cap. A separate fresh `/tmp/cabol-bank05-opt-trace` run with
`BLASTER_LAKE_OPT_TRACE=1` targeted `CabolBlaster.Optimize` and hit a
360s shell cap after the actual optimizer phase started; its
`cabol-opaque-fallback.log` recorded 359 samples through event
1,590,000, dominated by `List.cons` (84), `<fvar>` (42), `Data.Constr`
(19), `Environment.NonEmptyEnvironment` (18), and the internal V2
`txInfoOutputsToListData.go` mapper. A trace-instrumented theorem
scratch in `/tmp/cabol-bank05-proof-scratch` also timed out under a 300s
cap after reaching about 16.95M optimizer steps, mostly broad
Init/implicit/explicit application traversal with `opaqueFallback=0`.
Keep Bank-05 classified as optimizer/proof-shape scale over full
TxInfo/data/CEK-environment traversal, not source Blasterization or
another plain theorem replay.

2026-07-03 bank-05 V3 mapper bridge follow-up: the local Blaster
proof-fastpath patch now recognizes V3 `txInfoReferenceInputsToListData`
and `txInfoOutputsToListData` mapper families in addition to the earlier
V2 output / V3 input mapper names. A fresh
`/tmp/cabol-bank05-v3-output-mapper` run confirmed the patch applies and
rebuilds the generated project; after dependency warm-up,
`CabolBlaster.Spec`, `Prepared`, and `Obligations` built, but generated
`CabolBlaster.Optimize` still timed out after 1200s. Do not promote the
V3 mapper-name bridge as a standalone Bank-05 closure.

2026-07-03 bank-05 reference-input split probe: a fresh
`/tmp/cabol-bank05-ref-split` scratch regenerated Bank-05 and tested a
linear structural split for `txInfoReferenceInputs` that unfolds
`cabolReferenceInputUtxoCount`/`utxoConsumed`, closes the empty branch by
contradiction, introduces the single reference input, and uses the
bounded-reference-input valid-context fact to close the too-long branch
before the existing input/output continuation. Earlier branch-syntax
variants either left empty-reference goals open or forced the singleton
branch to finish before the shared continuation. The final linear shape
elaborated, replayed `CabolBlaster.Prepared` in 1.9s, and reached the
final theorem/Blaster phase, but warmed `CabolBlaster.Theorems` still
timed out under a 180s shell cap. Do not promote reference-input
structural splitting as a standalone Bank-05 fix; Bank-05 remains
optimizer/proof-shape search over the finite profile.

2026-07-06 bank-05 current strict proof follow-up: a fresh
`/tmp/cabol-bank05-current-proof-20260706` run rebuilt generated source,
prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
131,429-byte / 1,596-line / 234-builtin profile, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
theorem copy in that preserved workspace built quickly and leaves 12
residual `isSuccessful` branches in `/tmp/cabol-bank05-current-trace.log`
with exact reference-input/token count facts (`hSource1Eq`,
`hSource4Eq`), indexed script/datum/lovelace/output projections
(`hSource5IndexedScript`, `hSource7IndexedLovelace`,
`hSource8IndexedLovelace`, `hSource10IndexedDatumField`,
`hSource11IndexedOutput`), the redeemer arithmetic equality
(`hSource12Eq`), and the prepared tail. Keep Bank-05 on
prepared-residual/proof-shape work after source-witness repair.
A 2026-07-08 reducer-placement scratch in
`/tmp/cabol-bank05-prenorm-residual` normalized `isSuccessful` state
arguments before dispatching to `cabolRunDataListOpResidualSuccess?` in
the local generated Blaster optimizer. `CabolBlaster.TheoremsTrace`
still had the same counts as the baseline (six `isSuccessful`, twelve
`cabolContinueValue 9789`, thirty `txInfoInputsToListData.go`, and
twenty-four `UnMapData` occurrences), and the real
`CabolBlaster.Theorems` target timed out under a 300s cap after
prep-CEK `Prepared` with no `.olean`
(`/tmp/cabol-bank05-prenorm-residual-theorems-300.log`). Do not promote
generic success-state argument pre-normalization as a standalone Bank-05
closure.

2026-07-15 Bank-05 current optimizer trace: a fresh non-reused
`/private/tmp/cabol-bank05-current-trace-20260715/bank-05-misconfiguration.blaster`
run with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 300s target cap rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations` for the current nonrecursive
142,163-byte / 1,726-line / 246-builtin Bank-05 profile. Generated
`CabolBlaster.Optimize` timed out after 300s with no `Optimize.olean`.
The final complete profile line reached `progress@41288000`, with
`init` 12.78M, implicit app traversal 12.50M, explicit app traversal
12.41M, `funProp` 7.12M calls / 7.09M misses, 3.55M opaque fallbacks,
and 3.68M structural-cache stores. The trace logs contain 2,697 matching
structural app-traversal samples and 359 matching opaque-fallback
samples led by `List.cons`, `Data.Constr`, `Data.Map`, `Data.List`,
`CekValue.VCon`, `Environment.NonEmptyEnvironment`, CEK
`LeftApplicationToTerm` / `RightApplicationOfValue` / `ForceFrame`
frames, and TxInfo projection / serializer payloads. The generated Lean
grep shows only the theorem/diagnostic `isSuccessful` anchors and no new
narrow residual bridge, so Bank-05 remains structural optimizer /
proof-shape scale alongside Bank-04 and Bank-10 under the current
runner, not source-level Blasterization or a malformed theorem.

2026-07-16 Bank-05 current-stack optimize/theorem replay: a fresh
non-reused trace run in
`/tmp/cabol-bank05-current-20260716/bank-05-misconfiguration.blaster`
with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and `BLASTER_CTF_TARGETS=CabolBlaster.Optimize`
rebuilt patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`,
and `Obligations`, then built `CabolBlaster.Optimize` in 2.3s with
`Undetermined`. `Optimize.olean` is present. The current nonrecursive
profile is 142,163 UPLC text bytes / 1,725 lines with a 391-line theorem.
The final optimizer profile is `total=148505`, `init=49150`,
`appImplicit=44628`, `appExplicit=41555`, `funProp.calls=21244`,
`opaqueFallback=10651`, and `structCache.store=7980`. A warmed
`timeout 1200 lake build CabolBlaster.Theorems` replay in the same
workspace replayed `Prepared` and built `PlutusCore.Data.Lemmas`, then
timed out in `CabolBlaster.Theorems` with no `Theorems.olean`. This
supersedes the 2026-07-15 Bank-05 optimizer-timeout classification:
Bank-05 is now current-stack final theorem/proof-search work, not a
generated `Optimize` build blocker or missing source Blasterization.

2026-07-17 Bank-05 final-simp proof probe: the existing admitted
`CabolBlaster.TheoremsBank05SimpTrace` and
`CabolBlaster.TheoremsBank05SimpAllTrace` modules in the same generated
workspace both built and produced 6,915-line traces. They leave the same
six residual goals, each targeting `match
applied_bank_05_misconfiguration_fake_config_defect.prop ...` after the
final `simp [applied_bank_05_misconfiguration_fake_config_defect,
PlutusCore.UPLC.Utils.isSuccessful, PlutusCore.UPLC.Utils.isHaltState]`;
`try simp_all` does not reduce that shape further. A scratch
`CabolBlaster.TheoremsBank05SimpAllProof` copy kept the same prelude and
replaced `trace_state; admit` with `blaster (timeout: 10)`, but
`/tmp/cabol-bank05-simp-all-proof-20260717.log` exited 124 under the 300s
shell cap after replaying `Prepared`, with no
`TheoremsBank05SimpAllProof.olean`. Keep Bank-05 on deeper final
theorem/proof-search work, not final `simp`/`simp_all` pre-normalization.

2026-07-17 Bank-05 redeemer-field split proof probe: a follow-up scratch
`CabolBlaster.TheoremsBank05RedeemerTrace` copy in
`/tmp/cabol-bank05-current-20260716/bank-05-misconfiguration.blaster`
split `BANK-REDEEMER` fields `[0..4]` and built quickly, producing
`TheoremsBank05RedeemerTrace.olean`; the trace log has 4,665 lines and
shows materialized attacker address, fake-account balance,
bank-lovelace-after, bank-lovelace-before, withdrawn-lovelace, and
normalized indexed datum/lovelace facts. The matching
`CabolBlaster.TheoremsBank05RedeemerProof` copy replaced
`trace_state; admit` with `blaster (timeout: 10)`, but
`/tmp/cabol-bank05-redeemer-proof-20260717.log` exited 124 under a 420s
shell cap after replaying `Prepared`, with no
`TheoremsBank05RedeemerProof.olean`. The redeemer split is useful trace
evidence only; do not promote it as a standalone Bank-05 proof fix.

2026-07-01 bank-00/bank-01/bank-05/bank-07/bank-08/bank-09 follow-up:
reusing the same residualized prep profile, bank-00, bank-01, bank-05,
bank-07, bank-08, and bank-09 now build `Prepared`, `Obligations`, and
`Diagnostics`; `CabolBlaster.Theorems` times out after 1200s for each
case. Bank-00 is no longer a
`Prepared`-phase timeout.

2026-07-02 bank-00 pruning follow-up: the overdraw theorem now drops the
proof-only account-owner datum assumption and matching unused redeemer
field while keeping the runtime owner signature, bank continuation
lovelace, account negative-balance output, and attacker payout shape. A
fresh `/tmp/cabol-bank00-lower-bound-field` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 61,848-byte /
763-line / 99-builtin profile after the negative-balance datum witness
was lowered to `COUNT AT LEAST 1`; the generated theorem has 6 source
hypotheses and 179 lines. Warmed `CabolBlaster.Theorems` still times out
after 300s. A later current-HEAD probe also showed that output-only
structural splitting, reduced-hypothesis clearing, and optimize-only
inspection all still time out after 300s, so Bank-00 remains
theorem-optimizer/proof-search work.

2026-07-02 bank-01 follow-up: the source theorem now carries the
validator's actual balance-transition witnesses: account input balance,
bank input/output lovelace, updated-account equality, and non-negative
updated balance. A later source pass kept the exact account input/output
counts but changed the four account datum-field witnesses to
`COUNT AT LEAST 1`, matching the witness facts needed by the exploit
without adding redundant non-match cardinality obligations. A fresh
`/tmp/cabol-bank01-lower-bound-fields` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 83,567-byte /
1,027-line / 151-builtin profile; the generated theorem has 12 source
hypotheses and 29 valid-context hypotheses. Warmed
`CabolBlaster.Theorems` still times out after 300s. Scratch
generated-theorem probes that simplified the arithmetic facts and
cleared the owner-change witness facts before final `blaster` also timed
out after 300s. A later current-HEAD residual-list reducer rerun at
`/tmp/cabol-bank01-current-residual-list` rebuilt `Prepared`,
`Obligations`, and `Diagnostics` for the same nonrecursive profile, but
`CabolBlaster.Optimize` timed out after 1200s before theorem replay.
A fresh `/tmp/cabol-bank01-opt-trace` run with `BLASTER_LAKE_OPT_TRACE=1`
rebuilt the traced local Blaster checkout; the warmed direct pinned-Lake
`CabolBlaster.Optimize` replay still timed out after 600s. The last
complete profile snapshot reached `progress@32349000`, with about 9.65M
implicit-argument app visits, 9.58M explicit-argument app visits, 5.96M
function-propagation calls / 5.43M misses, and 2.97M opaque-recursive
fallback visits. Keep bank-01 on the strict proof-closure list; the next
step is optimizer cache/opaque-fallback work for the bounded datum/value
reads under the current reducer, not missing source Blasterization. A
scratch global Expr-key `funPropagation?` result cache in the generated
Blaster checkout compiled but slowed Bank-01: after 128s of Lean time it
had reached only `progress@1636000`, so the run was terminated and the
cache should not be promoted. A follow-up head-sampler patch to
`BLASTER_LAKE_OPT_TRACE` now writes `cabol-opaque-fallback.log`; a 240s
Bank-01 scratch run reached `progress@14722000` with 1.35M
opaque-fallback visits. The 335 sampled fallback events were mixed rather
than dominated by a single CABOL helper: `List.cons` (53), `<fvar>` (41),
`Data.Constr` (19), `Nat.add` / `Environment.NonEmptyEnvironment` /
`Not` (16 each), `Data.List` (14), and `Eq` / `Nat.sub` (13 each). The
next Bank-01 proof-speed pass should target structural CEK/data
constructor traversal, not a one-head CABOL-helper fast path. A later
scratch theorem module that inserted `try simp_all` before final
`blaster` still timed out after 300s. Inspecting the prepared constant
showed the Bank-01 proof starts as a `cabolRunDataListOpResidual ... 2`
over `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.go*`, with
full `ctx` / `txInfo` data captured in the CEK environment. A public
mapper-list split scratch was not a viable theorem-generator tactic: the
internal `go*` worker is not a stable source-level name, and splitting
the public mapper before the generated input/output destructors made the
later generated names unavailable. A scratch positive-result cache for
CABOL `toData` reductions in the generated Blaster checkout compiled and
improved throughput, but did not close the diagnostic target:
`CabolBlaster.Optimize` still timed out after 240s at about
`progress@26715000`, and after a fresh 600s run at about
`progress@49794000` with 4.56M opaque-fallback visits. The final samples
were still dominated by CEK environment frames, `Data.Constr` /
`Data.List`, and unrelated full-`TxInfo` field mappers such as
signatories, withdrawals, proposals, and input/output list mappers. Do
not promote the `toData` cache alone; the next Bank-01 pass needs a
structural CEK-environment/data-constructor compaction or a mapper
residual bridge that prevents full `TxInfo` serialization from being
revisited.

2026-07-03 Bank-01 public TxInfo mapper bridge probe: the local Blaster
proof-fastpath mapper bridge now recognizes the public V1/V2/V3 TxInfo
list-data mapper families for inputs, outputs, certificates,
withdrawals, datum maps, signatories, and proposal procedures. A fresh
`/tmp/cabol-bank01-txinfo-mapper-bridge` run confirmed the expanded
patch compiles in `OptimizeApp` and reaches generated Bank-01 modules;
`CabolBlaster.Spec`, `Prepared`, and `Obligations` built, but generated
`CabolBlaster.Optimize` still timed out after 1200s. Keep the next
Bank-01 pass focused on expression-size / CEK-environment compaction,
not another public mapper-name expansion.

2026-07-03 Bank-01 continuation-reducer probe: a scratch local-Blaster
patch in `/tmp/cabol-bank01-continuation-scratch` taught
`CabolBlaster.Optimize` to recognize direct `cabolContinueValue` states
whose top stack is the concrete lazy `IfThenElse` pattern and whose
selected branch is a delayed constant. The patch compiled and kept the
fresh Bank-01 `Spec`, `Prepared`, `Obligations`, and `Diagnostics`
workspace available, but it did not close the optimizer target. A 300s
direct `CabolBlaster.Optimize` run timed out after reaching
`progress@29034000`; a warmed 600s direct run also timed out after the
profile log rolled across multiple optimizer phases, with the final saved
phase ending near `progress@17841000`. Preserved profile samples show
`opaqueFallback=0`; the remaining cost is broad application traversal
(`InitOptimizeExpr`, implicit app, and explicit app counters). Do not
promote this shallow lazy-`IfThenElse` continuation reducer alone. The
next Bank-01 pass needs a representation-level compaction of repeated
CEK environment/data/TxInfo structures or a mapper residual bridge that
shrinks the traversed expression, not just one more return-stack shortcut.

2026-07-03 Bank-01 app-traversal trace follow-up: `BLASTER_LAKE_OPT_TRACE=1`
now writes `cabol-app-traversal.log`, sampling `InitOptimizeExpr`,
implicit-argument app, and explicit-argument app traversal heads. A
fresh `/tmp/cabol-bank01-app-trace` run rebuilt the patched dependency
closure, then a warmed direct `CabolBlaster.Optimize` run reached the
generated optimizer phase and timed out after 600s at
`progress@28825000` with 9.00M `InitOptimizeExpr`, 8.60M implicit app,
8.53M explicit app, 5.32M function-propagation calls / 4.84M misses,
and 2.65M opaque fallback visits. The app sampler recorded 2,181
events; top heads were `List.cons` (905),
`PlutusCore.UPLC.CekValue.Environment.NonEmptyEnvironment` (355),
`Data.Constr` (213), `Data.List` (69), `Data.Map` (56), `VCon` (49),
`Term.Const.Data` (48), `Data.I` (47), and `Data.B` (45), with V1/V2/V3
TxInfo mapper workers present but much lower. Keep the next Bank-01 pass
on structural CEK environment / concrete Data constructor compaction, not
another public mapper-name bridge.

2026-07-03 Bank-01 compact-app probes: a scratch local-Blaster patch
kept exact `IsData.toData` applications over unused V3 `TxInfo` tail
projections (`txCerts`, withdrawals, redeemers, datum map, votes, and
proposal procedures) compact before explicit-argument traversal. The
patch compiled and fresh Bank-01 `Spec`, `Prepared`, and `Obligations`
built, but a 2400s `CabolBlaster.Optimize` run in
`/tmp/cabol-bank01-todata-prearg-2400` still timed out at
`progress@73989000`. Final samples remained led by `List.cons` (2,338),
CEK `Environment.NonEmptyEnvironment` (1,056), and `Data.Constr` (599),
with `toData` no longer the dominant sampled head. A second scratch
CEK-frame/environment compact experiment was reverted after it pushed the
optimizer into generic `runSteps` / `step.match_3` fuel reduction and
was still around CEK fuel 7600 after several minutes. Do not promote
either scratch patch as a Bank-01 fix; the next attempt should reduce
structural Data/list/CEK environment traversal without re-entering
generic CEK execution.

2026-07-04 Bank-01 mapper-residual bridge probe: scratch work in
`/tmp/cabol-bank01-mapper-residual`, copied from the preserved app-trace
workspace, extended the local Blaster monadic residual hook for
`cabolRunDataListOpResidual` op 0/1 over known TxInfo data-list mapper
applications. The bridge preserved the original mapper for tail
reconstruction, synthesized `IsData.toData` from the explicit source
element type, and compiled `Blaster.Optimize.Rewriting.OptimizeApp`.
A warmed generated `CabolBlaster.Optimize` replay rebuilt `Spec` and
`Obligations` but still timed out after 600s. The run was not
opt-traced, so copied `cabol-*.log` files in the workspace are stale
and should not be used as current evidence. Do not promote the op 0/1
mapper residual bridge alone; Bank-01 remains structural
CEK/data-constructor/app-traversal scale work rather than missing source
Blasterization.

2026-07-04 Bank-01 fresh strict/optimizer recheck: a fresh
`/tmp/cabol-bank01-current-proof/bank-01-deposit.blaster` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt the current nonrecursive 83,567-byte / 1,027-line /
151-builtin profile. `Spec`, `Prepared`, and `Obligations` all built
quickly under the current generated-project patch stack, but strict
`CabolBlaster.Theorems` timed out after 1200s. A direct warmed
`CabolBlaster.Optimize` split then timed out under a 900s shell cap and
left no `Optimize.olean`, so Bank-01 remains structural optimizer /
proof-shape scale after preparation, not generated source, preparation,
or final-SMT-only work.

2026-07-08 Bank-01 current-stack strict/optimizer split: a fresh
non-reused focused run preserved
`/tmp/cabol-bank01-current-20260708/bank-01-deposit.blaster` and rebuilt
the current nonrecursive 86,899-byte / 1,069-line / 157-builtin profile.
`CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
`CabolBlaster.Obligations` built; strict `CabolBlaster.Theorems` then
timed out after the full 1200s Lake cap with no `Theorems.olean`
(`/tmp/cabol-bank01-current-20260708.log`). A warmed direct
`CabolBlaster.Optimize` split in the same workspace also timed out under a
300s shell cap after replaying `Prepared`, with no `Optimize.olean`
(`/tmp/cabol-bank01-current-optimize-300.log`). Keep Bank-01 classified as
structural optimizer/proof-shape scale under the current patch stack, not
generated source, preparation, obligations, source Blasterization, or
final-SMT-only work.

2026-07-08 Bank-01 broad structural compaction retry: a scratch-only patch in
the same preserved workspace added a `cabolKeepStructuralAppCompact?` helper for
inert constructor heads (`List.cons`, Data constructors, CEK values,
environments, frames, and UPLC constants) and wired it before normal
application-argument traversal. The patched `Blaster.Optimize.Rewriting.OptimizeApp`
and `Blaster.Optimize.Basic` modules compiled
(`/tmp/cabol-bank01-struct-compact-build.log`), but a direct
`CabolBlaster.Optimize` replay still timed out under a 300s shell cap after
rebuilding the generated project through `Spec`, prep-CEK `Prepared`, and
`Obligations`; no `CabolBlaster.Optimize` artifact was produced
(`/tmp/cabol-bank01-struct-compact-optimize-300.log`). The current `OfNat`
literal support avoids the old immediate `mkCstLet` rejection, but broad early
structural compaction still does not close Bank-01. Do not promote that shape;
the next pass needs narrower payload normalization or a representation-level
structural sharing strategy.

2026-07-15 Bank-01 current optimizer trace: a fresh non-reused
`/private/tmp/cabol-bank01-current-trace-20260715/bank-01-deposit.blaster`
run with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 300s target cap rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations` for the current nonrecursive
86,899-byte / 1,069-line / 157-builtin Bank-01 profile. Generated
`CabolBlaster.Optimize` timed out after 300s with no `Optimize.olean`.
The final complete profile line reached `progress@29971000`, with
`init` 9.28M, implicit app traversal 9.07M, explicit app traversal
9.00M, `funProp` 5.16M calls / 5.14M misses, 2.58M opaque fallbacks,
and 2.69M structural-cache stores. The trace logs contain 2,505 matching
structural app-traversal samples and 329 matching opaque-fallback
samples led by `List.cons`, `Data.Constr`, `Data.Map`, `Data.List`,
`CekValue.VCon`, `Environment.NonEmptyEnvironment`, CEK
`LeftApplicationToTerm` / `RightApplicationOfValue` / `ForceFrame`
frames, and TxInfo projection payloads. The generated Lean grep shows
only theorem/diagnostic `isSuccessful` anchors and no new narrow
residual bridge, so Bank-01 remains structural optimizer/proof-shape
scale alongside Bank-04/05/10 under the current runner, not generated
source, prep-CEK, obligations, source-level Blasterization, or a malformed
theorem.

2026-07-15 Bank-01 frame-list / TxInfo pre-recursion scratches: in the
same preserved
`/private/tmp/cabol-bank01-current-trace-20260715/bank-01-deposit.blaster`
workspace, a scratch-only Blaster patch added a
`cabolKeepCekFrameListAppCompact?` helper that preserves only
`List.cons`/`List.nil` applications whose element type is exactly
`PlutusCore.UPLC.CekMachine.Frame`, then wired it through the generic
`Basic.lean` app traversal sites. The patched `OptimizeApp` and `Basic`
modules compiled, but a direct 300s `CabolBlaster.Optimize` replay still
timed out with no `Optimize.olean`. The last complete profile improved
throughput to `progress@45118000`, but still had 7.78M
function-property calls, 3.88M opaque fallbacks, 4.02M
structural-cache stores, 2,957 matching structural app-traversal samples,
and 381 matching opaque-fallback samples. A runner follow-up productized
only this frame-list compact helper as reusable optimizer support and
replaced the manifest runner's Bash-4-only `readarray` target loading
with Bash-3-compatible `while read` loops. The manifest runner test
passes, and a fresh real generated Bank-01 optimize replay in
`/private/tmp/cabol-bank01-framelist-runner-20260715/bank-01-deposit.blaster`
compiled the patched `OptimizeApp`, `Basic`, `Spec`, prep-CEK
`Prepared`, and `Obligations`, but still timed out in
`CabolBlaster.Optimize` under a 180s cap with no `Optimize.olean`
(`/tmp/cabol-bank01-framelist-runner-optimize-20260715.log`). Treat the
frame-list helper as support, not Bank-01 closure. A follow-up scratch added
`cabolKeepTxInfoSerializerAppPreRecursion?` to preserve only symbolic
TxInfo serializer apps/wrappers before `cabolNormalizeProjectionSpine`
and `cabolSimplifyKnownCases` recurse into their payloads; concrete
`List.nil`/`List.cons` mapper inputs still flowed to the existing
reducers. That combined scratch also compiled, but another direct 300s
`CabolBlaster.Optimize` replay timed out with no `Optimize.olean` and
landed at `progress@41582000`, below the frame-list-only scratch. Do not
promote the TxInfo pre-recursion guard as Bank-01 closure; the remaining
problem is broader representation-level structural sharing over
Data/list/CEK/TxInfo payloads, not a single frame-list or
serializer-recursion hook.
A fresh non-reused follow-up in
`/private/tmp/cabol-bank01-next-20260715/bank-01-deposit.blaster` with the
current committed runner patch stack and `BLASTER_LAKE_OPT_TRACE=1`
compiled patched Blaster dependencies but timed out in
`CabolBlaster.Prepared` under a 180s Lake cap. Replaying only
`CabolBlaster.Prepared` in the preserved workspace with a 300s cap also
timed out and produced no `Prepared.olean`. Treat this as additional
evidence that Bank-01 remains on prep/optimizer structural scale for the
full 86,899-byte profile; do not chase a final theorem or source
Blasterization path before reducing that structural payload.

2026-07-15 Bank-01 current-run CEK profile and environment-lookup
negative probe: a fresh non-reused replay in
`/private/tmp/cabol-bank01-current-run-20260715b/bank-01-deposit.blaster`
with `BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 300s target cap rebuilt `Spec`,
prep-CEK `Prepared`, and `Obligations`, then timed out in generated
`CabolBlaster.Optimize` with no `Optimize.olean`. The current runner
profile reached `progress@35159000` with `init` 9.32M, implicit app
traversal 20.27M, explicit app traversal 4.74M, `funProp` 1.99M calls /
1.70M misses, 736k opaque fallbacks, and 311k structural-cache stores.
The hot app-traversal heads are now CEK-centric:
`CekMachine.step.match_3` (825), `evaluateBuiltinFunction.match_1` (242),
`ifBoundOtherwiseError` (234), `Blaster.dite'` (217), `List.cons` (190),
`runSteps` (187), and `runSteps.match_1` (167). A scratch-only exact
`ifBoundOtherwiseError.match_1` / direct `ifBoundOtherwiseError` reducer
compiled in the same generated Blaster package, including a lower-level
`optimizeAppAux` hook, but direct traced `CabolBlaster.Optimize` still
timed out after 300s with no `Optimize.olean`; the final scratch profile
reached only `progress@30688000` after dependency replay and remained led
by `step.match_3` (736), `evaluateBuiltinFunction.match_1` (233), direct
`ifBoundOtherwiseError` (213), `runSteps.match_1` (183), and `runSteps`
(157), while the exact `ifBoundOtherwiseError.match_1` samples fell to
15. Do not promote that environment-lookup reducer alone; the next
Bank-01 work should target the broader CEK `step`/builtin/`runSteps`
residual strategy, not a typed Data-list or single env-lookup shortcut.

2026-07-15 Bank-01 Nat-literal match-gate follow-up: the generated
Blaster match fast path now lets literal `Nat` discriminants satisfy the
`allMatchDiscrsAreCtor` gate that protects `directCtorMatchReduction?`.
A fresh non-reused Bank-01 optimize replay without tracing in
`/private/tmp/cabol-bank01-natmatch-20260715/bank-01-deposit.blaster`
built `CabolBlaster.Optimize` in 34s under the 300s cap, and the matching
trace-mode replay in
`/private/tmp/cabol-bank01-natmatch-trace-20260715/bank-01-deposit.blaster`
built `CabolBlaster.Optimize` in 163s with `Optimize.olean` present. The
finish profile stayed in the same CEK builtin/runSteps family
(`total=22240992`, `funProp.calls=1571354`,
`opaqueFallback=630573`, `structCache.store=346142`). The same-stack
strict Bank-01 run still timed out in `CabolBlaster.Theorems` after the
1200s cap with only `Spec`, prep-CEK `Prepared`, `Obligations`, and
`Optimize` oleans present. A fresh Bank-04 optimize replay in
`/private/tmp/cabol-bank04-natmatch-20260715/bank-04-lifecycle.blaster`
still timed out in generated `CabolBlaster.Optimize` after 300s with no
`Optimize.olean`. Treat the Nat-literal gate as Bank-01 trace/optimizer
support, not strict Bank-01 closure or Bank-04 reclassification.

2026-07-15 Bank-04 `runSteps.match_1` and Bank-01 final-branch probes:
a generated-workspace Bank-04 reducer for `runSteps.match_1` compiled
through patched `OptimizeApp` and `Basic`, but direct
`CabolBlaster.Optimize` still timed out under 300s with no
`Optimize.olean`, so the matcher bridge is not a standalone Bank-04 fix.
For Bank-01, `CabolBlaster.TheoremsBank01CurrentTrace` built in the
preserved `/private/tmp/cabol-bank01-natmatch-20260715` workspace and
showed three final residual `isSuccessful` branches differing only by
the bank input datum constructor. A scratch theorem copy that skipped
that datum split reduced the trace to one residual branch, but its real
`blaster (timeout: 10)` proof still timed out under 300s with no
theorem `.olean`. Keep Bank-01 on final residual-proof bridge work rather
than simple theorem branch pruning.

2026-07-05 Bank-01 indexed spent-input follow-up: Blaster theorem syntax
now accepts `INPUT N AT SCRIPT-HASH ...` slot predicates for script-hash,
datum-field equality, and lovelace total quantity. Bank-01 uses concrete
input-slot witnesses for the account datum fields and bank input lovelace
instead of aggregate scans; the generated theorem projects those facts,
destructures `inputData2`, and splits `inputDatum2` fields. Fresh
`/tmp/cabol-bank01-indexed-input-proof/bank-01-deposit.blaster` builds
`Spec`, prep-CEK `Prepared`, `Obligations`, and `Diagnostics` for the
same nonrecursive profile. Direct warmed `CabolBlaster.Optimize` still
timed out after the full 1200s cap with no `Optimize.olean`, so Bank-01
remains structural optimizer/proof-shape scale, not missing indexed
spent-input Blasterization.

2026-07-02 bank-07 follow-up: the token-escape theorem now carries the
deposit-flow and account-balance runtime guards: bank input/output
lovelace, non-negative bank delta, updated-account equality, and
non-negative account balance. Fresh generated-project non-theorem targets
still build with a nonrecursive profile, but warmed
`CabolBlaster.Theorems` times out after 300s. Keep bank-07 on the strict
proof-closure list.

2026-07-02 bank-07 pruning follow-up: the Bank-07 source theorem now
drops proof-only config reference-input, owner-datum, and zero-mint
assumptions and removes the unused config selection, owner redeemer
field, reference-input bound, and mint value-map bounds. It keeps the
account-token escape signal: one account token enters the account script,
zero account tokens remain at the account script, and one account token
is paid to the attacker address, plus the bank/account lovelace and
balance-transition witnesses used by the validator guards. A fresh
`/tmp/cabol-bank07-lower-bound-fields` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for a nonrecursive 132,205-byte /
1,606-line / 235-builtin profile after the account input/output datum
witnesses were lowered to `COUNT AT LEAST 1`; the generated theorem has
14 source hypotheses and 261 lines. Warmed `CabolBlaster.Theorems` still
times out after 300s. A fresh `/tmp/cabol-bank07-opt-current`
current-HEAD run rebuilt `Spec`, `Prepared`, and `Obligations` for the
same profile, but `CabolBlaster.Optimize` timed out after 600s before
theorem replay. Keep Bank-07 on the strict proof-closure list as
optimizer/proof-shape scale work under the current reducer, not source
Blasterization.

2026-07-03 bank-07 bounded split probe: the preserved current
`/tmp/cabol-bank07-datum-current` theorem already emits the current
input/output datum splits, but still only destructures the first
input/output records before final proof search. A scratch generated
theorem edit that split the second input, second/third outputs, their
addresses, and their inline datums was not promotable: the first
branch-wide `rename_i` variant failed with "too many variable names
provided", the `rcases` variant hit Lean's 200k-heartbeat `whnf` limit,
and a scratch `set_option maxHeartbeats 0` rerun still timed out under a
300s shell cap. Keep Bank-07 classified as optimizer/proof-shape work;
do not retry broad bounded-spine splitting without a lighter
branch-local lemma or a materially different residual shape.

2026-07-04 bank-07 optimizer trace: a fresh
`/private/tmp/cabol-bank07-opt-trace-next` run with
`BLASTER_LAKE_PREP_CEK=1`, `BLASTER_LAKE_OPT_TRACE=1`, and a 600s Lake
timeout rebuilt `Spec`, `Prepared`, and `Obligations` for the
nonrecursive 132,205-byte / 1,606-line / 235-builtin profile, then timed
out in `CabolBlaster.Optimize`. The last complete profile line reached
`progress@15004000` with 4.70M init visits, 4.47M implicit app visits,
4.43M explicit app visits, 2.78M function-propagation calls / 2.50M
misses, and 1.38M opaque fallbacks. The 1,230 app-traversal samples are
led by `List.cons` (486), CEK `Environment.NonEmptyEnvironment` (159),
`Data.Constr` (102), `Nat.sub` (42), `Data.List` / `Data.B` (38 each),
and `Nat.add` (37). Keep Bank-07 grouped with structural
CEK/data-constructor optimizer scale, not missing source
Blasterization.

2026-07-06 bank-07 indexed-asset follow-up: CABOL now accepts indexed
`INPUT n AT SCRIPT-HASH ... CONTAINING ASSET ... TOTAL-QUANTITY ...`,
indexed `OUTPUT n AT SCRIPT-HASH ... CONTAINING ASSET ...`, and indexed
`OUTPUT n AT ADDRESS ... CONTAINING ASSET ...` Blaster predicates. The
Bank-07 theorem now uses only indexed account-token, bank-lovelace,
account-datum, and attacker-output witnesses instead of aggregate
script-count, asset-total, or datum-count scans. A fresh non-reused run
in `/tmp/cabol-bank07-fully-indexed-20260706` with
`BLASTER_LAKE_PREP_CEK=1` and a 1200s Lake timeout built `Spec`, prep-CEK
`Prepared`, and `Obligations` for the same nonrecursive 132,205-byte /
1,606-line / 235-builtin profile, then timed out only in
`CabolBlaster.Theorems`. Keep Bank-07 on final theorem/proof-search
work after source Blasterization, not on missing indexed witness
coverage.

2026-07-06 bank-07 output-count witness follow-up: the theorem source
now restores the exact `OUTPUTS AT SCRIPT-HASH BANK-SCRIPT COUNT 1` and
`OUTPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT COUNT 1` side conditions while
keeping the indexed asset, datum, and lovelace witnesses. These count
witnesses are semantically required because the validator still enforces
one bank continuation and one account continuation, and an unconstrained
attacker address could otherwise be another script output. A fresh
non-reused run in `/tmp/cabol-bank07-indexed-counts-20260706` built
`Spec`, prep-CEK `Prepared`, and `Obligations` for the same
nonrecursive 132,205-byte / 1,606-line / 235-builtin profile, then
timed out only in `CabolBlaster.Theorems` after the full 1200s cap. A
scratch residual trace at `/tmp/cabol-bank07-counts-trace.log` leaves
six final branches with large redeemer-field matcher facts plus the
prepared `isSuccessful` tail; a manual redeemer-field split scratch also
timed out under a 240s cap. Keep Bank-07 classified as theorem/proof
shape after source-witness repair.

2026-07-06 bank-07 count-projection scratch follow-up: after the
output-count witness repair, scratch theorem copies in
`/tmp/cabol-bank07-indexed-counts-20260706` tried three smaller
branch-local prelude reductions before the final solver. A count
projection destructured the bank/account output-count disjunctions
around the indexed output facts and reduced the residual back to six
branches without the original broad count witnesses, but the real final
`blaster` step still timed out under a 300s shell cap. Adding targeted
redeemer accessor simplification over the existing source facts also
timed out under 300s, as did rewriting the indexed script equalities
through the goal and hypotheses. Do not promote these theorem-prelude
variants as the Bank-07 fix; the next useful pass needs a smaller
prepared-residual/acceptance bridge for the remaining `isSuccessful`
tail.

2026-07-08 bank-07 continuation bridge probe: reusing the preserved
current-stack workspace at
`/tmp/cabol-bank07-codex-20260707/bank-07-no-mint-no-problem.blaster`,
`CabolBlaster.TheoremsBank07ListNormTrace` rebuilds successfully. The
list-normalized trace leaves six `isSuccessful` branches, no direct
`cabolRunDataListOpResidual` terms, twelve `cabolContinueValue 9789`
anchors, and forty-two `UnMapData` occurrences. The first branch is the
known nonempty V3 input-list null test feeding `Bool false` into an
`ifThenElse` continuation with the concrete V2 output-list environment
still present. An otherwise identical short Blaster theorem still timed
out under a 300s shell cap with no
`CabolBlaster.TheoremsBank07ListNormBlasterShort.olean`. Two scratch
generated-package `OptimizeApp` bridges also compiled: first a one-step
`cabolContinueValue` success rewrite for `RightApplicationOfValue` with
an `ArgV` builtin frame, then a deeper delayed-`ifThenElse` bridge over
`LeftApplicationToTerm (Delay ...)` and concrete final `Bool` selection.
Both rebuilt the theorem stack through `Spec`, prep-CEK `Prepared`, and
`Obligations`, then still timed out under the 300s cap with no theorem
artifact. Do not promote either bridge as closure; the next Bank-07 work
needs a broader prepared CEK/value-output continuation proof strategy.

2026-07-08 bank-07 current-stack replay: a fresh focused Nix gate in
`/tmp/cabol-bank07-current-next/bank-07-no-mint-no-problem.blaster`
rebuilt generated `Spec`, prep-CEK `Prepared`, and `Obligations`, then
timed out only in `CabolBlaster.Theorems` after the full 1200s Lake cap.
The preserved generated project contains `Theorems.lean`, but no
successful theorem artifact, and the reported profile is still
nonrecursive at 142,939 bytes / 1,736 lines / 247 builtins. This confirms
the current runner support, including mapped-list emptiness handling, does
not close Bank-07; keep it classified as final theorem/proof-search over
the prepared CEK/value-output continuation tail.

2026-07-15 bank-07 CEK environment compaction replay: a fresh non-reused
Bank-07 run with `BLASTER_LAKE_OPT_TRACE=1` in
`/private/tmp/cabol-bank07-env-runner-20260715/bank-07-no-mint-no-problem.blaster`
rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp`,
`Blaster.Optimize.Basic`, `CabolBlaster.Spec`, prep-CEK `Prepared`, and
`CabolBlaster.Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 300s Lake cap. No `Theorems.olean` or
`Optimize.olean` was produced; `Spec`, `Prepared`, and `Obligations`
artifacts exist. The nonrecursive proof-preparation profile is unchanged
at 142,939 bytes / 1,736 lines / 247 builtins. The last complete traced
profile reached `progress@38848000`; app traversal samples were led by
`CekMachine.step.match_3` (673), `List.cons` (504),
`ifBoundOtherwiseError` (257), `Data.Constr` (193), `Blaster.dite'`
(187), `evaluateBuiltinFunction.match_1` (186), `runSteps.match_1`
(151), and `runSteps` (142). The reduce-match log has 1254
`runSteps.match_1` samples, 104 `dbi_13` samples, 35 `dbi_12` samples,
and 3 `UnMapData` samples. This keeps Bank-07 classified as prepared
CEK/value-output continuation work; do not rerun plain env-compaction as
the next bridge.

2026-07-16 bank-07 current-stack strict replay: a fresh non-reused
focused run in
`/tmp/cabol-bank07-current-20260716/bank-07-no-mint-no-problem.blaster`
used the current productized frame-list, environment, `runSteps`, and
Nat-literal match support. It rebuilt generated `Spec`, prep-CEK
`Prepared`, and `Obligations`, then timed out only in
`CabolBlaster.Theorems` after the full 1200s Lake cap. No
`Theorems.olean` or generated `Optimize.olean` was produced. The
manifest profile remains nonrecursive at 142,939 bytes / 1,736 lines /
247 builtins. A trace-only copy
`CabolBlaster.TheoremsCurrentTrace` built in 4.0s and leaves six final
residual `isSuccessful` branches after the theorem prelude. Keep Bank-07
classified as final prepared CEK/value-output acceptance work after
source Blasterization, not as missing predicate generation. A follow-up
same-day optimizer-trace replay in
`/tmp/cabol-bank07-current-trace-20260716/bank-07-no-mint-no-problem.blaster`
confirmed the prepared prop is headed by
`cabolRunDataListOpResidual 9789 ... op=2` over the private
`txInfoInputsToListData.go✝` worker. Scratch-only `OptimizeApp` patches
for private mapper-worker recognition, recursive known Data/list/pair
term destructuring, and direct known-term CEK value evaluation compiled
and reduced the trace volume, but still missed the fast theorem window
and were not promoted. The remaining blocker is the deeper prepared
CEK/value-output acceptance tail around `IfThenElse`, `UnConstrData`,
pair/list projections, and integer builtin continuations.

2026-07-16 bank-07 HEAD-stack confirmation: a later fresh non-reused
focused run in
`/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
used the current HEAD manifest-runner patch stack, rebuilt patched
Blaster dependencies plus generated `Spec`, prep-CEK `Prepared`, and
`Obligations`, and timed out only in `CabolBlaster.Theorems` after the
configured 1200s Lake cap. The preserved manifest is still
nonrecursive at 142,939 bytes / 1,736 lines / 247 builtins, and no
`Theorems.olean` was produced. Keep Bank-07 on final
theorem/proof-search work; no source-level Blasterization is missing.

2026-07-19 bank-07 indexed-asset theorem-prelude retest: continuing in
`/tmp/cabol-bank07-false-if-return-20260718/bank-07-no-mint-no-problem.blaster`,
a trace copy rewrote indexed native-asset source facts into the target
before the CEK tail. `CabolBlaster.TheoremsBank07AssetRwTrace20260719`
rebuilt (`/tmp/cabol-bank07-assetrw-trace-20260719.log`, exit 0), but
the shape stayed unchanged from the prior op-2 trace: six
`runSteps default`, six `State.Return`, 36 `IfThenElse`, 150
`EqualsData`, 30 `EqualsInteger`, 42 `UnMapData`, 390 `UnConstrData`,
24 each of `HeadList` / `TailList` / `NullList`, and the same 3/3
`hSource3` / `hSource6` split. Do not spend the next Bank-07 pass on
theorem-prelude indexed-asset rewrites; the missing bridge is still the
branch-local `State.Return` CEK frame scanner.

2026-07-02 bank-08 follow-up: the self-collision token-escape theorem
now carries the same account-balance transition witnesses: bank input
lovelace, updated-account equality, and non-negative account balance.
Fresh generated-project non-theorem targets build with a nonrecursive
profile (194,591 UPLC text bytes / 2,348 lines / 335 builtins), but
warmed `CabolBlaster.Theorems` still times out after 300s.

2026-07-02 bank-08 pruning follow-up: the Bank-08 source theorem now
drops proof-only config reference-input, owner-datum, and zero-mint
assumptions and removes the unused config selection, owner redeemer
field, reference-input bound, and mint value-map bounds. It keeps the
self-collision exploit signal that an account token escapes to the
attacker address, plus the bank/account token, lovelace, balance
transition, and non-negative balance witnesses used by the validator
guards. The two-account-input datum-field witness remains exact, but
the single account-output datum-field witness now uses
`COUNT AT LEAST 1`. A fresh `/tmp/cabol-bank08-lower-bound-field` run
rebuilds `Prepared`, `Obligations`, and `Diagnostics` for the same
nonrecursive 194,591-byte / 2,348-line / 335-builtin profile; the
generated theorem has 13 source hypotheses, 28 valid-context
hypotheses, and 257 lines. Warmed `CabolBlaster.Theorems` still times
out after 300s, so Bank-08 remains theorem-side proof-search work.

2026-07-03 bank-08 optimizer/source-shape probe: a fresh current-HEAD
`/tmp/cabol-bank08-next-proof` regeneration records the same
nonrecursive 194,591-byte / 2,348-line / 335-builtin profile and a
258-line theorem. The cold run reached `CabolBlaster.Optimize` after
building `Spec`, `Prepared`, and `Obligations`; the warmed rerun replayed
`Prepared` quickly but `CabolBlaster.Optimize` timed out under a 180s
shell cap. A source variant that lowered the exact
account-input datum-field witness from `COUNT 1` to `COUNT AT LEAST 1`
generated the same profile and rebuilt `Obligations`, but warm
`CabolBlaster.Optimize` still timed out under 180s, so the variant was
not promoted. Keep Bank-08 on optimizer/proof-shape work rather than
exact input-datum witness pruning.

2026-07-04 bank-08 optimizer/theorem-tail probe: a fresh
`/tmp/cabol-bank08-opt-trace-next` run with `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_OPT_TRACE=1`, and a 600s Lake timeout rebuilt `Spec`,
`Prepared`, and `Obligations`, then timed out in
`CabolBlaster.Optimize`. The last complete optimizer profile reached
`progress@23978000` with 7.50M init visits, 7.15M implicit app visits,
7.10M explicit app visits, 4.42M function-propagation calls, and
structural app samples led by `List.cons`, CEK
`Environment.NonEmptyEnvironment`, `Data.Constr`, `Data.Map`,
`Data.List`, and `Data.B`. A theorem-tail scratch removed the unused
attacker-address token equality from the final proof tail; warmed
`CabolBlaster.Theorems` still timed out under 600s. Keep Bank-08 grouped
with structural CEK/data-constructor optimizer and proof-shape scale,
not missing source Blasterization or a trivial unused-source-fact prune.

2026-07-06 bank-08 indexed-asset source follow-up: the Bank-08 theorem
source was normalized to the same indexed predicate family as Bank-07:
two indexed account-token inputs, indexed bank input/output lovelace,
indexed account output token/datum witnesses, and an indexed attacker
address asset output. This removes the remaining aggregate asset-total
and datum-count source witnesses from the exploit theorem. Lightweight
parser/generator coverage exercises the new indexed asset-total
predicates. A fresh non-reused run in
`/tmp/cabol-bank08-fully-indexed-20260706` built `Spec`, prep-CEK
`Prepared`, and `Obligations` for the nonrecursive 194,591-byte /
2,348-line / 335-builtin profile, then timed out only in
`CabolBlaster.Theorems` after the full 1200s cap. The source now also
restores the exact bank/account output script-count witnesses for the
same reason as Bank-07. A fresh post-count-restoration strict run in
`/tmp/cabol-bank08-counts-proof-20260706` rebuilt generated source,
prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
194,591-byte / 2,348-line / 335-builtin profile, then timed out only in
`CabolBlaster.Theorems` after the full 1200s cap. A trace-only theorem
copy in that preserved workspace built quickly and leaves six residual
branches with the exact bank/account output-count facts still visible as
`hSource4`/`hSource7`, indexed output facts such as
`hSource5IndexedScript`/`hSource8IndexedScript`, redeemer-field matcher
facts, and the prepared `isSuccessful` tail. A scratch count-projection
variant destructured those exact output-count disjunctions around the
indexed output facts, but the real final theorem still timed out under a
300s shell cap. Keep Bank-08 grouped with Bank-07 as
prepared-residual/acceptance-bridge work after source-witness repair, not
missing Blasterization or theorem-prelude count projection.

2026-07-07 bank-08 LessThanInteger CEK fast-path follow-up: the
runner-level proof-fastpath now reduces concrete `LessThanInteger`
builtin applications through the same CEK continuation path as
`EqualsInteger` and `LessThanEqualsInteger`, with manifest-runner
coverage. A fresh non-reused Bank-08 run preserved
`/tmp/cabol-bank08-less-than-fastpath/bank-08-self-collision.blaster`;
the patched `Blaster.Optimize.Rewriting.OptimizeApp` compiled and the
generated project rebuilt `CabolBlaster.Spec`, prep-CEK
`CabolBlaster.Prepared`, and `CabolBlaster.Obligations`, but
`CabolBlaster.Theorems` still timed out after the full 1200s cap with no
`Theorems.olean`. Treat this as reusable CEK proof support, not Bank-08
closure; Bank-08 still needs a prepared-tail / branch-local acceptance
bridge for the indexed token-escape residual.

2026-07-08 bank-08 list-normalized continuation probe: reusing the
preserved current-stack workspace at
`/tmp/cabol-bank08-current-run/bank-08-self-collision.blaster`, a
scratch `CabolBlaster.TheoremsListNormTrace` copied the exact `.prop`
trace and guardedly unfolded the V3 input and V2 output list mappers
plus `cabolRunDataListOpResidual` before `trace_state`. The trace builds
successfully and confirms the V2 output list is already concrete: it
leaves six `isSuccessful` branches, zero direct
`cabolRunDataListOpResidual` terms, twelve `cabolContinueValue 9785`
anchors, thirty `txInfo*ToListData` anchors, and twelve `UnMapData`
occurrences in 26,821 log lines. An otherwise identical
`CabolBlaster.TheoremsListNormBlaster` theorem still timed out under a
300s shell cap after replaying prep-CEK `Prepared`, with no
`TheoremsListNormBlaster.olean`. Do not promote explicit mapper/list
normalization as Bank-08 closure; the remaining work is the broader
prepared CEK/value-output continuation tail shared with Bank-07.

2026-07-15 bank-08 CEK environment compaction replay: a fresh non-reused
Bank-08 run with `BLASTER_LAKE_OPT_TRACE=1` in
`/private/tmp/cabol-bank08-env-runner-20260715/bank-08-self-collision.blaster`
rebuilt patched `Blaster.Optimize.Rewriting.OptimizeApp`,
`Blaster.Optimize.Basic`, `CabolBlaster.Spec`, prep-CEK `Prepared`, and
`CabolBlaster.Obligations`, then timed out only in
`CabolBlaster.Theorems` after the 300s Lake cap. No `Theorems.olean` or
`Optimize.olean` was produced; `Spec`, `Prepared`, and `Obligations`
artifacts exist. The nonrecursive proof-preparation profile is unchanged
at 199,928 bytes / 2,413 lines / 341 builtins. The last complete traced
profile reached `progress@41364000`; app traversal samples were led by
`CekMachine.step.match_3` (721), `List.cons` (595),
`ifBoundOtherwiseError` (222), `evaluateBuiltinFunction.match_1` (222),
`Blaster.dite'` (209), `Data.Constr` (196), `runSteps` (144), and
`runSteps.match_1` (139). The reduce-match log has 1167
`runSteps.match_1` samples, 78 `dbi_13` samples, 13 `UnMapData` samples,
and 9 `dbi_12` samples. This keeps Bank-08 in the same
prepared-CEK/value-output continuation class as Bank-07; do not rerun
plain env-compaction as the next bridge.

2026-07-08 bank-08 op-2 residual success-proposition scratch: in the same
preserved current-stack workspace, a generated-dependency scratch added
`cabolResidualListCasesProp` to
`Blaster.Optimize.Rewriting.OptimizeApp` and changed op-2 nonempty
data-list / pair-data-list / const-list residual branches to call
`cabolContinueValueSuccess` directly instead of returning a raw
`cabolContinueValue` state. The patched optimizer module compiled
(`/tmp/cabol-bank08-op2-success-optapp.log`), and a fresh copied theorem
target `CabolBlaster.TheoremsOp2Success` rebuilt the patched Blaster
stack plus `Spec`, `Obligations`, and prep-CEK `Prepared`. It still timed
out under a 300s shell cap after `Prepared`, with no
`TheoremsOp2Success.olean`
(`/tmp/cabol-bank08-op2-success-theorem.log`). Do not promote the op-2
nonempty residual success-proposition helper as Bank-08 closure; target
the broader prepared CEK/value-output continuation tail or a smaller
branch-local semantic bridge.

2026-07-17 bank-08 theorem-local op-2 unfold tail probe: a scratch copy
in `/tmp/cabol-bank08-op2-unfold-tail-20260717/bank-08-self-collision.blaster`
changed only copied theorem modules. `CabolBlaster.TheoremsOp2UnfoldTailTrace20260717`
unfolded `applied_bank_08_self_collision_token_escape_defect.prop` plus
`PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual`; it built and
logged `/tmp/cabol-bank08-op2-unfold-tail-trace-20260717.log` with six
`isSuccessful (cabolContinueValue 9785 ... Bool false)` goals, zero
direct `cabolRunDataListOpResidual` terms, twelve `UnMapData` sites, and
22,667 lines. The matching theorem-local `blaster (timeout: 10)` copy,
`CabolBlaster.TheoremsOp2UnfoldTailBlaster20260717`, warmed through
`Prepared` but timed out under a 180s shell cap (`exit=124`) with no
`.olean` (`/tmp/cabol-bank08-op2-unfold-tail-blaster-180-20260717.log`).
This rules out another shallow op-2/null-list normalization pass as the
Bank-08 closure; the next useful hook must consume the Bool-false
`cabolContinueValue` tail and reify the selected value-map/`UnMapData`
scanner back to the indexed native-asset source facts.

2026-07-17 bank-08 Bool-false CEK continuation probe: continuing in the
same scratch workspace, `CabolBlaster.TheoremsOp2ContinueTrace20260717`
unfolded `cabolContinueValue` and built
(`/tmp/cabol-bank08-op2-continue-trace-20260717.log`, `exit=0`), moving
the six goals to direct `runSteps` states over `VCon Bool false` with no
remaining `cabolContinueValue` terms and the same twelve `UnMapData`
sites. A deterministic four-step CEK unfold trace,
`CabolBlaster.TheoremsOp2RunStepsTrace20260717`, also built
(`/tmp/cabol-bank08-op2-runsteps-trace-20260717.log`, `exit=0`) and
exposed six `runSteps ... 9781` goals headed by `VBuiltin IfThenElse`
with delayed branch arguments under the remaining application/force
stack. The matching deterministic proof copy,
`CabolBlaster.TheoremsOp2RunStepsBlaster20260717`, timed out under 240s
after prep-CEK `Prepared` (`/tmp/cabol-bank08-op2-runsteps-blaster-240-20260717.log`,
`exit=124`) with no `.olean`. Keep Bank-08 open below the Bool-false
`IfThenElse` branch-continuation/value-map scanner; do not re-open
source Blasterization, op-2 residual normalization, or shallow
`cabolContinueValue` handling.

2026-07-17 bank-08 deeper CEK/list-continuation probe: the same scratch
workspace built `CabolBlaster.TheoremsOp2RunSteps32Trace20260717`
(`/tmp/cabol-bank08-op2-runsteps32-trace-20260717.log`, `exit=0`),
showing that sixteen more deterministic CEK unfolds cycle the six goals
to bare `isSuccessful (ifBoundOtherwiseError ...)` states with one
remaining `UnMapData` branch per goal. Explicitly simplifying that
second lookup in
`CabolBlaster.TheoremsOp2RunSteps32IfBound2Trace20260717` built
(`/tmp/cabol-bank08-op2-runsteps32-ifbound2-trace-20260717.log`,
`exit=0`) and exposes six `runSteps default (State.Return ... HeadList)
9753` goals: the value has advanced from `IfThenElse` into the next
list-builtin continuation over the serialized value-map scanner. A
scratch-only generated optimizer patch that let `cabolOptimizeSuccessState?`
try the existing state-head reducer on bare states still timed out under
300s, and the same patch with the bounded `runSteps` reducer raised from
24 to 96 also timed out under 360s, both after prep-CEK `Prepared` with
no `.olean`
(`/tmp/cabol-bank08-op2-runsteps32-blaster-statehead-300-20260717.log`,
`/tmp/cabol-bank08-op2-runsteps32-blaster-statehead-limit96-360-20260717.log`).
A follow-up `blaster (only-optimize: 1) (verbose: 1); trace_state;
admit` diagnostic at the same post-lookup boundary also timed out after
420s with no trace output
(`/tmp/cabol-bank08-op2-runsteps32-ifbound2-onlyopt-trace-420-20260717.log`).
Do not productize a generic state-head success rewrite, larger
`runSteps` budget, or full-expression only-optimize tracing as Bank-08
closure; the remaining bridge is the branch-local `HeadList` /
value-map CEK scanner back to the indexed asset source facts.

2026-07-18 bank-08 HeadList boundary retest: the current worktree was
confirmed as `/Users/angerman/Projects/zw3rk/cabol` on
`audit/2026-06-17-findings` at `ab327815`, clean; the only durable
Blaster sibling worktree found was `cabol-blaster-master` on `master`,
which is an ancestor of the audit branch, and the detached `/private/tmp`
proof worktrees in `git worktree list` are prunable entries whose gitdirs
no longer exist. A read-only subagent independently classified the latest
Bank-08 failure as theorem-phase only: `Spec`, prep-CEK `Prepared`, and
`Obligations` build, while the latest narrowed proof shape remains six
`runSteps default (State.Return ... HeadList) 9753` goals. Three fresh
scratch probes did not close that boundary. In
`/tmp/cabol-bank08-return-success-20260718`, a sound generated-optimizer
shortcut from `runSteps (State.Return ... HeadList)` to the existing
`cabolContinueValueSuccessWhnf?` bridge compiled but the narrowed theorem
still timed out after 420s with no `.olean`; an unsound instrumentation
variant that returned `True` for the exact match produced six `Valid`
results quickly, proving the hook sees the state, but also proving the
honest continuation proposition is still too large. In
`/tmp/cabol-bank08-eqmap-script-20260718`, a narrow ByteString
equality-map extension plus `EqualsData` equality-map rewrite compiled,
then timed out on the same theorem after 420s with no `.olean`. In
`/tmp/cabol-bank08-script-rw-20260718`, theorem-local input indexed-script
rewrites plus the local debug-file `blaster (timeout: 10)` syntax fix also
timed out after 300s with no `.olean`. A follow-up scratch in
`/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
compiled a generated-Blaster monadic known-term materializer for `toData`
chains plus a guarded `runSteps (State.Return ... HeadList)`
known-argument bridge that resumes from the exact post-application CEK
state with decremented fuel
(`/tmp/cabol-bank08-headlist-arg-scan-optapp-20260718.log`, exit 0).
The trace rebuild completed
(`/tmp/cabol-bank08-headlist-arg-scan-trace-20260718.log`, exit 0) but
still displayed the same six fuel-9753 HeadList goals, and the focused
state-head theorem timed out after 420s after replaying `Prepared`, with
no `TheoremsOp2RunSteps32BlasterStateHead20260717.olean`
(`/tmp/cabol-bank08-headlist-arg-scan-statehead-420-20260718.log`,
exit 124). Do not promote any of those probes; the remaining Bank-08 fix
still needs a safe branch-local address / value-map CEK scanner bridge,
not source Blasterization, generic continuation success, broad ByteString
equality rewriting, theorem prelude script rewrites, or a standalone
HeadList argument materializer.

2026-07-18 bank-08 second-field materializer probe: continuing in
`/private/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`,
a scratch-only generated-Blaster patch added a monadic
second-constructor-field projection fallback for the observed
`HeadList (TailList (SndPair (UnConstrData ...)))` argument shape,
including a narrow `TxInInfo` resolved-output materializer. The patched
`Blaster.Optimize.Rewriting.OptimizeApp` built successfully
(`/tmp/cabol-bank08-second-field-optapp-20260718.log`, exit 0), but the
focused `CabolBlaster.TheoremsOp2RunSteps32BlasterStateHead20260717`
target still timed out after 420s after replaying prep-CEK `Prepared`,
with no theorem artifact
(`/tmp/cabol-bank08-second-field-statehead-420-20260718.log`, exit 124).
The matching
`CabolBlaster.TheoremsOp2RunSteps32IfBound2OnlyOptTrace20260717`
diagnostic also timed out after 300s after replaying `Prepared`, with no
`.olean` or `.trace`
(`/tmp/cabol-bank08-second-field-onlyopt-trace-300-20260718.log`,
exit 124). A read-only sidecar confirmed the pre-optimization boundary
has six `isSuccessful`, six `runSteps default`, six `State.Return`, 60
`HeadList`, 48 `TailList`, 48 `NullList`, 84 `EqualsData`, and zero
`UnMapData` occurrences. Treat this as another ruled-out standalone
HeadList argument/projection shortcut; the next Bank-08 attempt still
needs a branch-local value-map scanner that consumes the surrounding CEK
frame sequence.

2026-07-19 bank-08 indexed-asset theorem-prelude retest: continuing in
`/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`,
the existing `CabolBlaster.TheoremsAssetRw` proof copy applied the
theorem-local indexed-asset rewrites for `hSource1`, `hSource2`,
`hSource8`, and `hSource10` into `hSource4` / `hSource7`, but still timed
out after replaying prep-CEK `Prepared` under a 300s cap, with no theorem
artifact (`/tmp/cabol-bank08-assetrw-blaster-300-20260719.log`,
exit 124). A matching trace copy,
`CabolBlaster.TheoremsOp2RunSteps32IfBound2AssetRwTrace20260719`, rebuilt
successfully (`/tmp/cabol-bank08-assetrw-trace-20260719.log`, exit 0) and
left the same counts as the previous headlist boundary trace: six
`runSteps default`, six `State.Return`, 84 `EqualsData`, 126 `dbi_12`,
186 `dbi_13`, 60 `HeadList`, 48 `TailList`, 48 `NullList`, zero
`UnMapData`, zero `cabolContinueValue`, zero
`cabolRunDataListOpResidual`, and the same 3/3 `hSource4`/`hSource7`
case split. Do not spend the next Bank-08 pass on theorem-prelude
indexed-asset rewrites; the missing bridge is still the branch-local
address/value-map CEK frame sequence.

2026-07-02 bank-02 follow-up: the source theorem keeps exact
account-script input and account-script output counts, while the
account datum-field predicates stay lower-bound (`COUNT AT LEAST 1`).
The exact account-output count is deliberate:
`read-output-datum-field-*` reads the first matching script output, so
allowing extra account outputs can make the theorem source predicate
weaker than the validator path being proved. A later source-pruning pass
removed the redundant whole-datum continuation witness because the
validator only reads account output datum fields 0 and 1, and the
theorem already states those field witnesses under the exact account
output count. The bank total and attacker-payment witnesses remain
present. With that witness shape, bank-02 builds `Prepared`,
`Obligations`, and `Diagnostics`; `CabolBlaster.Theorems` still times
out.

2026-07-02 bank-02 lower-bound follow-up: after the payout witness and
the remaining input-owner datum-field witness were relaxed to
`COUNT AT LEAST 1`, a fresh `/tmp/cabol-bank02-lower-bound-input-field`
run rebuilds `Prepared`, `Obligations`, and `Diagnostics` for a
nonrecursive 83,895-byte / 1,030-line / 159-builtin profile. The
generated theorem has 9 source hypotheses, 32 valid-context hypotheses,
and 271 lines, and already performs context, input-list, and output-list
splits before `blaster`. Warmed `CabolBlaster.Theorems` still times out
after 300s; a scratch generated theorem probe that cleared the
non-runtime branch/input/bank/payout facts before `blaster` also timed
out after 300s. Keep Bank-02 classified as theorem-side
proof-search/bridge work.

2026-07-02 bank-02 exact-output follow-up: a fresh
`/tmp/cabol-bank02-exact-output` run with the exact account-script
output count rebuilds `Prepared`, `Obligations`, and `Diagnostics` for
the same nonrecursive 83,895-byte / 1,030-line / 159-builtin profile.
The generated theorem still has 9 source hypotheses and 32
valid-context hypotheses. Warmed `CabolBlaster.Theorems` timed out
after 300s, so the exact-output alignment is retained as source
precision but does not close the strict proof gate.

2026-07-02 bank-02 whole-datum pruning follow-up: after removing the
redundant `OUTPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT WITH DATUM FROM
ACCOUNT-DATUM ...` theorem predicate, a fresh
`/tmp/cabol-bank02-pruned-whole-datum` run rebuilds `Prepared`,
`Obligations`, and `Diagnostics` for the same nonrecursive
83,895-byte / 1,030-line / 159-builtin profile. The generated theorem
now has 8 source hypotheses and 240 lines. Warmed
`CabolBlaster.Theorems` still times out after 300s, so Bank-02 remains
theorem-side bridge/proof-search work.

2026-07-02 lower-bound lowering regression probe: a scratch generator
change made bounded `COUNT AT LEAST` theorem predicates emit
positive-only disjunctions instead of the previous
match-or-non-match/tail form. This shrank Bank-02's lower-bound output
hypotheses and fresh `/tmp/cabol-bank02-positive-atleast` plus
`/tmp/cabol-bank00-positive-atleast` runs still built `Prepared`,
`Obligations`, and `Diagnostics`, but warmed `CabolBlaster.Theorems`
timed out after 300s for both cases. A combined Bank-02 scratch theorem
with deeper output-list splitting also timed out after 300s. The same
generator change regressed closed CTF evidence:
`/tmp/cabol-ctf08-positive-atleast` timed out in
`CabolBlaster.Theorems` after 1200s. The generator change was not
promoted; keep the current lower-bound lowering unless a replacement
preserves CTF-08 strict `Valid`.

2026-07-02 bank-02 exact-field probe: with the exact account-script
output count already present, changing the account-output datum-field
and whole-datum witnesses from `COUNT AT LEAST 1` to exact `COUNT 1`
rebuilt `Prepared`, `Obligations`, and `Diagnostics` in
`/tmp/cabol-bank02-exact-fields`, but warmed `CabolBlaster.Theorems`
still timed out after 300s. The source probe was reverted; keep the
datum-field witnesses lower-bound. The whole-datum witness was later
removed as redundant.

2026-07-03 bank-02 current-HEAD optimizer/proof-shape recheck: a fresh
`/tmp/cabol-bank02-next-proof` project for the current source rebuilt the
same nonrecursive 83,895-byte / 1,030-line / 159-builtin profile. The
generated theorem now has 8 source hypotheses, 31 valid-context
hypotheses, and 241 lines. Warmed `CabolBlaster.Optimize` completes in
1.3s and reports `Undetermined`, so Bank-02 is no longer classified as
optimizer-build scale under the local prep-CEK patch. Warmed
`CabolBlaster.Theorems` still times out under a 180s shell cap. A
scratch no-Blaster theorem stop showed simple residual branches first:
unfolding `cabolHasScriptAddress`/`cabolScriptCredentialMatches` during
credential splitting pruned PubKeyCredential impossibilities, and adding
`cabolOutputInlineDatumFieldEquals` output-datum splitting pruned
NoOutputDatum branches. The patched real theorem still timed out under
180s, and a naive deeper output-tail split hit Lean naming/tactic errors,
so do not promote those scratch edits as a standalone Bank-02 fix.

2026-07-03 bank-02 clean redeemer-split probe: a fresh
`/tmp/cabol-bank02-clean-head` regeneration from HEAD rebuilt `Spec`,
`Prepared`, `Obligations`, and `Optimize` for the same nonrecursive
83,895-byte / 1,030-line / 159-builtin profile; `Optimize` completed in
3.9s with `Undetermined`. A scratch `Theorems.lean` edit that only split
`ctx.scriptContextRedeemer` still timed out under a 240s shell cap. A
follow-up scratch edit moved redeemer splitting after the existing
input/output/datum splits and exposed the redeemer `Data.Constr` field
spine enough for fields 0 through 3; that variant hit Lean's
200k-heartbeat `whnf` limit, and a scratch `set_option maxHeartbeats 0`
rerun still timed out under 240s. Do not promote broad redeemer
field-spine splitting as a standalone Bank-02 fix; the next Bank-02
proof-shape pass should target a lighter selected-output bridge from the
exact account-output witness instead.

2026-07-03 bank-02 selected-output bridge probe: the lighter scratch
bridge copied the exact account-output selector (`hSource4`) into the
lower-bound datum-field witnesses (`hSource5`/`hSource6`) after the
existing input/output/datum splits. The first run failed in Lean because
`split at` cannot target multiple hypotheses. After narrowing the split
and locally unfolding only `cabolHasScriptAddress`,
`cabolScriptCredentialMatches`, and `cabolOutputInlineDatumFieldEquals`
around the constructor/datum splits, the theorem still failed before
Blaster closed: selected-field hypotheses expanded into large residual
selector branches, and two branch simplifications hit Lean's max
recursion depth. Do not promote the selected-output bridge as a
standalone generator fix; at that checkpoint, Bank-02 remained
theorem/proof-shape work over a nonrecursive profile whose `Optimize`
target completes.

2026-07-03 bank-02 clean long-baseline proof recheck: after regenerating
the preserved `/tmp/cabol-bank02-clean-head` project back to a clean
theorem, warmed `CabolBlaster.Spec`, `Prepared`, `Obligations`, and
`Optimize` rebuilt/replayed in 6.6s, with `Optimize` still reporting
`Undetermined`. A clean warmed `CabolBlaster.Theorems` run then replayed
`Prepared` and timed out under a 900s shell cap with no Lean tactic error
output. Bank-02 is therefore not merely under-budgeted at the earlier
180-300s caps; the remaining blocker is proof-shape/search under the
current theorem layout.

2026-07-03 bank-02 opaque-constructor SMT compatibility probe: in
`/tmp/cabol-bank02-theorem-trace/bank-02-mutual-exclusion.blaster`, a
scratch Blaster SMT patch declared opaque external constructor
tester/selector symbols for V3 governance/certificate constructors. It
removes the earlier SMT `unknown constant` failures around
`Voter.CommitteeVoter`, `TxCertRegStaking`, and related delegatee/DRep
constructors, but it does not close Bank-02. With the scratch patch,
`TheoremsDirect.lean` finishes optimization at `total=111335` and fails
with Lean `unsolved goals`; `TheoremsBundledBoth.lean` finishes at
`total=111635` and also fails with `unsolved goals`; and the lighter
source-hypotheses-only `TheoremsBundledSource.lean` finishes at
`total=59397` and fails with `unsolved goals`. Do not promote the SMT
compatibility patch or bundled-valid-context theorem shape alone;
Bank-02 still needs a stronger residual/source bridge.

2026-07-03 bank-02 script-info split follow-up: in the same scratch
workspace, `TheoremsScriptInfoSplit.lean` destructures `ctx` and cases on
`scriptInfo` before the final proof search. With the opaque-constructor
SMT patch applied, the split reports `Valid` for the five non-spending
script-purpose branches, but the `SpendingScript` branch remains a large
Lean `unsolved goals` failure. The optimizer finishes at `total=640251`
with no SMT `unknown constant` errors. Do not promote script-info
splitting alone; Bank-02's remaining proof bridge is the spending-path
residual/proof shape.

2026-07-03 bank-02 output-0 bridge follow-up: the same preserved
workspace tested stronger theorem-side witnesses that force output 0 to
be the account-script continuation and to carry the expected balance and
owner datum fields. `TheoremsOutput0Bridge.lean` proves the same five
non-spending script-purpose branches, but still leaves the
`SpendingScript` branch as Lean `unsolved goals`; the optimizer finishes
at `total=12062801` with no SMT `unknown constant` errors. A generated
prelude variant, `TheoremsOutput0Generated.lean`, threaded the output-0
witnesses through the main theorem simplification path, but timed out
under a 600s shell cap before emitting any Blaster proof marker. Do not
promote indexed output-0 assumptions as a standalone Bank-02 fix; they
increase proof-search/elaboration scale without closing the spending
path.

2026-07-03 bank-02 bounded-output tail split refresh: a fresh
`/tmp/cabol-bank02-current-probe` regeneration from current HEAD rebuilt
the same nonrecursive 83,895-byte / 1,030-line / 159-builtin profile.
With `BLASTER_LAKE_PREP_CEK=1`, `CabolBlaster.Spec`,
`Obligations`, `Diagnostics`, and `Optimize` all build; `Optimize`
still reports `Undetermined` in 1.5s. Three scratch theorem variants
then tested whether exposing the second and third bounded outputs closes
the remaining proof gap. `TheoremsOutputTailSplit.lean` still fails at
the tactic layer (`too many variable names provided`) and trips the
deterministic `whnf` heartbeat; `TheoremsOutputLengthSplit.lean` avoids
the naming issue but leaves explicit length-branch `unsolved goals`
before the shared proof tail; and `TheoremsOutputCaseSplit.lean` uses
`case cons` branches to return to the shared proof tail, but times out
under a 600s shell cap before any Blaster proof marker. Do not promote
bounded output-tail splitting alone; Bank-02 remains a spending-path
proof-shape/search problem after non-theorem targets.

2026-07-04 bank-02 fresh strict/selected-output-lemma probe: a fresh
`/tmp/cabol-bank02-next-strict` focused run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt `Spec`, `Prepared`, and `Obligations`, then timed out in
`CabolBlaster.Theorems`. The manifest stayed nonrecursive at
83,895 UPLC bytes / 1,030 lines / 159 builtins. A scratch finite
selected-output lemma in
`/tmp/cabol-bank02-clean-head/bank-02-mutual-exclusion.blaster`
compiled: exact one account-script output plus separate lower-bound
field-0 and field-1 witnesses imply a single selected account output
with both field facts. Importing that lemma into the theorem and carrying
the combined witness through the generated simplification path still
timed out under a 600s `CabolBlaster.Theorems` cap. Do not promote the
finite selected-output lemma alone; Bank-02 still needs a stronger
spending-path bridge or a materially different theorem layout.
A follow-up scratch copy in `/tmp/cabol-bank02-selected-clear` tested the
generator-level variant suggested by that result: derive the compact
selected-output witness, clear the three broad output source hypotheses,
and simplify the structural split with only the compact witness plus the
bank/payment facts. `CabolBlaster.Bank02SelectedOutput` still compiled,
and a direct Lake build replayed `Prepared`, but
`CabolBlaster.Theorems` again timed out under a 600s cap while compiling
the theorem module. Do not promote selected-output clearing as a
standalone generator change; it still leaves Bank-02 in spending-path
theorem proof-search.

2026-07-04 bank-02 helper-unfold selected-output witness recheck:
reusing
`/tmp/cabol-bank02-helper-unfold/bank-02-mutual-exclusion.blaster`, a
scratch theorem proved the finite helper that derives one compact
selected account-output witness from the exact account-output selector
and the two lower-bound datum-field witnesses, then cleared the three
broad output source hypotheses before structural simplification. With
only the final proof tail replaced by `trace_state; admit`, the generated
theorem built, but the residual trace broadened to 27 post-split branches
instead of the 11 branches from the plain helper-unfold baseline. Do not
promote the selected-output witness/clearing bridge alone; it increases
the residual proof surface without closing Bank-02.

2026-07-04 bank-02 generated contradiction-pruning follow-up: a fresh
`/tmp/cabol-bank02-current-codex/bank-02-mutual-exclusion.blaster`
workspace confirmed the current nonrecursive 83,895-byte / 1,030-line /
159-builtin profile. The first cold direct target run exhausted its 600s
cap while finishing dependency closure, but the preserved generated
project replayed warm enough for theorem probes. Adding
`try contradiction` immediately after the generated output-datum,
own-datum, and input-datum structural splits reduced the trace-only final
tail from 11 residual branches to 2 residual branches. Restoring the real
final `blaster (timeout: 10)` tail still timed out under a 600s shell cap
after replaying `Prepared`, so Bank-02 remains open. A branch-local split
of the exact account-output count fact widened the trace to 4 branches,
and late clearing of the unused bank-output/payment source facts timed
out before emitting trace output. Do not promote those two standalone
probes; keep the generated contradiction pruning as proof-shape progress
and target the remaining two multi-output spending branches next.

2026-07-04 bank-02 two-branch proof-shape follow-up: reusing the
contradiction-pruned
`/tmp/cabol-bank02-current-codex/bank-02-mutual-exclusion.blaster`
workspace, raising the final solver call to `blaster (timeout: 30)` still
timed out under a 900s shell cap after replaying `Prepared`. A fresh
exact-field source probe changed the two account-output datum-field
witnesses from `COUNT AT LEAST 1` to `COUNT 1` and regenerated
`/tmp/cabol-bank02-exact-field-current/bank-02-mutual-exclusion.blaster`;
`Spec`, `Prepared`, `Obligations`, and `Optimize` built, with
`Optimize` reporting `Undetermined` in 4.5s. The trace-only theorem tail
remained at the same 2 residual branches, and the real final theorem
still timed out under a 600s shell cap. Keep the datum-field witnesses
lower-bound; the next Bank-02 work should be a direct increase-branch
acceptance bridge over the two residual multi-output spending cases, not
solver-budget tuning or exact datum-field counts.

2026-07-04 bank-02 literal exploit-witness probe: a scratch
`/tmp/cabol-bank02-literal-witness-codex` variant kept the Bank-02
redeemer ABI unchanged but changed the theorem-only bank-output and
attacker-payout witnesses from symbolic redeemer fields to concrete
literals (`TOTAL-QUANTITY 0` and `WITH LOVELACE AT LEAST 1000000`).
The generated UPLC profile stayed nonrecursive at 83,895 bytes /
1,030 lines / 159 builtins, but `Obligations.lean` dropped the
redeemer integer validity requirements for fields `[1]` and `[2]`,
leaving only field `[3]`. A warmed patched workspace copied from
`/tmp/cabol-bank02-current-codex` built `Spec` in 22s, `Prepared` in
8.0s, `Obligations` in 9.1s, and `Optimize` in 14s (`Undetermined`).
The direct theorem run replayed `Prepared` and then timed out under a
900s shell cap with no `Theorems.olean`, so the literal-witness source
shape is not sufficient as a standalone Bank-02 closure. Do not promote
the ABI-preserving literal witness change unless it is paired with a
stronger final theorem bridge.

2026-07-04 bank-02 fresh strict recheck: a fresh
`/tmp/cabol-bank02-current-proof/bank-02-mutual-exclusion.blaster` run
with `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
timeout rebuilt the current nonrecursive 83,895-byte / 1,030-line /
159-builtin profile. `Spec`, `Prepared`, and `Obligations` all built, and
the direct warmed `CabolBlaster.Optimize` target completed in 6.1s with
`Undetermined`. The strict `CabolBlaster.Theorems` target still timed out
after 1200s, so at that checkpoint Bank-02 remained theorem/SMT
proof-search work after optimization, not generated source, CEK
preparation, or optimizer scale.
A later `/tmp/cabol-bank02-natmatch` rerun with the productized
Nat-literal direct matcher kept `Spec`/`Obligations` green and warmed
`CabolBlaster.Optimize` fast (`Undetermined` in 3.9s), but warmed
`CabolBlaster.Theorems` still timed out under a 300s shell cap.
Another scratch pass kept the preserved generated profile in
`/private/tmp/cabol-bank02-bridge-codex` and extracted the two account
output datum-field source facts into local conjuncts before the final
proof; the real theorem still timed out under a 300s shell cap. A
runtime-facts helper probe in
`/private/tmp/cabol-bank02-helper-test/bank-02-mutual-exclusion.blaster`
proved a finite bridge from `hSource4`/`hSource5`/`hSource6` to a
bounded account-output count plus first-account-output field facts, but
wiring those facts into the theorem still timed out under a 600s shell
cap after replaying `Prepared`. The trace-only helper shape remained at
3 residual branches; splitting the helper `if` facts with `omega`
widened the residual trace to 11 branches. Do not promote simple source
field extraction, the Bank-02-specific runtime-facts helper, or
helper-fact splitting as standalone closure.

2026-07-04 bank-02 indexed-output predicate follow-up: CABOL now accepts
singular Blaster theorem witnesses for indexed outputs:
`OUTPUT N AT SCRIPT-HASH ...`, indexed script-hash datum-field equality,
indexed script-hash lovelace total, `OUTPUT N AT ADDRESS ...`, and
indexed address lovelace lower bounds. The Bank-02 theorem uses that
shape to pin output 0 as the account continuation, output 1 as the bank
script output, and output 2 as the attacker payout; the generated theorem
prelude also exposes the inline datum `Data.Constr` field spine for the
indexed output datum-field facts before final proof search. A fresh
`/tmp/cabol-bank02-indexed-field-split/bank-02-mutual-exclusion.blaster`
run with `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s
Lake timeout built `Spec`, `Prepared`, and `Obligations`, but strict
`CabolBlaster.Theorems` still timed out after the full 1200s cap. Bank-02
therefore remains theorem/SMT proof-search work, not missing source
Blasterization or missing indexed output syntax.

2026-07-06 bank-02 strict closure follow-up: the stale timeout
classification above is superseded by the opaque-output-tail theorem
shape. A fresh `/tmp/cabol-bank02-final-proof` run with
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake cap
built `CabolBlaster.Theorems` in 270s and reported `Valid`.

2026-07-02 theorem-function operand follow-up: bounded
`FUNCTION COUNT-TX-INPUTS/OUTPUTS-AT-SCRIPT`,
`FUNCTION SUM-INPUT/OUTPUT-VALUE-AT-SCRIPT`, and
`FUNCTION COUNT-TX-INPUTS/OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST`
theorem operands now lower to finite `...Bounded n` Lean helpers when
matching `FIELD-INDEX ... OCCURS n TIMES` metadata is present; unbounded
contracts keep the original recursive helpers. A bank-00 guard-function
source theorem probe using those helpers still timed out in
`CabolBlaster.Theorems` after 300s, so the bank proof matrix is
unchanged.

All six V3 script purposes are now wired end-to-end:
SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING.

Recent history (condensed 2026-06-17)
-------------------------------------

This file previously carried a ~3,100-line append-only changelog of every
Blaster theorem-operand addition. That narrative has been removed (DEBT
AUDIT-M2): it duplicated `git log` and buried the actual status. For
per-commit detail use `git log` and the `lode/SESSION-*.md` handoff docs;
`lode/ROADMAP.md` tracks deferred work and `lode/GAPS.md` / `lode/DEBT.md`
track open items.

2026-06-18 — Blaster theorem DSL gained native operator sugar in integer
operand positions: `a + b`, `a - b`, `a * b`, `a / b` desugar to FUNCTION
ADD/SUBTRACT/MULTIPLY/DIVIDE-INTEGER, and a non-current `<field> IS LESS/
GREATER THAN <expr>` (plus the NOT variants) desugars to FUNCTION
LT/LE-INTEGER(...) IS TRUE. The FUNCTION spellings remain valid aliases;
both lower to byte-identical Lean. Operator-less builtins
(QUOTIENT/REMAINDER/MOD/LENGTH/…) keep the FUNCTION form; equality and a
non-bare-identifier comparison LHS still use FUNCTION EQ/LT/LE-INTEGER.

2026-06-19 — Blaster theorem count predicates gained lower-bound syntax:
`COUNT AT LEAST ...` lowers to `cabolIntegerAtLeast`, while exact
`COUNT ...` remains the cardinality form. Minting current-policy
`ASSET-COUNT AT LEAST ...` uses the same lower-bound helper while
`ASSET-COUNT ...` remains exact. Explicit-policy mint asset counts use
`MINT CONTAINS <policy> ASSET-COUNT ...`, including selected
`POLICY-ID` bindings and redeemer-backed policy fields; asset-specific
quantities stay under `MINT CONTAINING ASSET ... TOTAL-QUANTITY ...`.
CTF-08 now uses the lower-bound spelling for the first borrower payment
assumption to mirror the runtime `WS-FIRST-PAYMENTS < 1` guard. The
strict Blaster smoke selectors also include output-address
`COUNT AT LEAST`, current-policy `ASSET-COUNT AT LEAST`, and
selected-policy `ASSET-COUNT AT LEAST` predicate theorems, so these
paths have proof-level coverage outside the heavier CTF corpus.

2026-06-20 — CTF-05 purchase-offer shared-sale defect now reaches strict
Blaster `Valid` under the Nix-backed CTF driver. The fixture declares
bounded output `Value` map metadata, runtime output-address asset sums
lower without recursive output or value-map walkers, generated Blaster
predicates use bounded serialized `TxOut`/`Data.Map` scans, nested
linkage field codegen retains intermediate group positions for
`FIELD OF GROUP OF RECORD` extraction, and generated theorem proofs
promote `cabolIntegerEquals` source hypotheses to equality facts before
invoking Blaster. A current `-O 3` regeneration records a nonrecursive
profile with 9,238 UPLC bytes, 136 UPLC lines, and 30
manifest-counted builtins.

2026-06-20 — Runtime output-address lovelace totals now share the direct
lovelace path used by indexed and script-hash lovelace reads:
`CALL "sum-output-value-at-address" USING address "" ""`, the
`SUM-OUTPUT-VALUE-AT-ADDRESS(address, "", "")` FUNCTION form, and
fused exact reject guards all avoid the generic native-asset `Value`
map scan. Non-lovelace output-address asset sums still use bounded
`Value` map scans when declared and the recursive generic lookup when
unbounded.

2026-06-20 — CTF-06 tipjar-v2 token-bloat transcription generates a
nonrecursive Blaster project profile for the bounded exploit shape.
After switching its single script-input/script-output value reads to
indexed `value-of-input-asset` / `value-of-output-asset` calls,
routing literal `"" ""` indexed ADA reads through the direct lovelace
lookup instead of the generic native-asset map path, and caching the
one-slot `txInfo.inputs` plus bounded `txInfo.outputs` fields once in
the V3 preamble for helper/assertion reuse, the profile stood at
41,261 UPLC bytes, 518 UPLC lines, and 74 manifest-counted builtins.
A 2026-06-25 follow-up also
caches repeated indexed `inputs[n].resolved.value` /
`outputs[n].value` pair-list decodes at first use, so later indexed
lovelace/native-asset reads at the same slot reuse the same decoded
`Value` map without moving the read before the original program point.
Another 2026-06-25 follow-up caches indexed `outputs[n]`/`inputs[n]`
`TxOut` field lists at first value/assertion use, so a later output
assertion can reuse the field list already decoded by the indexed value
read. A later 2026-06-25 UPLC optimizer follow-up keeps multi-use
non-total decoder bindings shared instead of inlining and duplicating
partial `UnListData` / `UnConstrData` work, which trims the prepared
validator profile without changing the source lowering. Another
2026-06-25 follow-up caches repeated linkage leaf asset-key operands at
their first value-lookup use, so the CTF-06 `JUNK-POLICY-ID` and
`JUNK-ASSET-NAME` redeemer fields are decoded once and shared by both
input/output indexed asset checks. Another 2026-06-25 follow-up caches
repeated linkage record field lists at the first simple statement that
reads a sibling field, so the CTF-06 redeemer field list is decoded once
for `REQUIRED-LOVELACE`, `JUNK-*`, and `UPDATED-MESSAGES` field reads
without hoisting that partial decode ahead of the first redeemer-field
guard. Another 2026-06-25 refinement lets those record/leaf caches wrap
immediate fused bounded value-sum guards and builds leaf caches from an
in-scope record field-list cache when available. Another 2026-06-25
follow-up decodes cached bounded `txInfo.outputs` once in the V3
preamble and reuses that list across output scans and indexed
`outputs[n]` access. Another 2026-06-25 follow-up constructs the
expected `ScriptCredential` once per bounded script-hash scan and
compares ledger-origin credentials directly with `equalsData` instead
of destructuring each credential. A follow-up reuses that same selected
`ScriptCredential` cache for repeated indexed
`ASSERT OUTPUT ... AT SCRIPT-HASH ...` checks, so the assertion compares
the whole payment credential instead of re-destructuring it. A further
follow-up threads the bounded exact-one output guard fact through the
straight-line CPS context: with `OUTPUTS OCCURS 1`,
`count-tx-outputs-at-script == 1` over an immutable selected script hash
proves the later
`ASSERT OUTPUT 0 AT SCRIPT-HASH ...` check, while continuing
datum/value clauses still run normally. A later refinement binds the
output 0 TxOut field list already decoded by that exact-count guard in
the guard success branch, so following indexed output value/datum
clauses reuse it without moving any `headList` before the guard's
`nullList`. A matching input-side refinement binds the
`inputs[0].resolved` TxOut field list decoded by an exact
`count-tx-inputs-at-script == 1` guard in the guard success branch, so
following indexed input value clauses reuse it without moving any
`headList` before the guard's `nullList`. Single-branch
`IF ... IS NOT EQUAL ... REJECT` guards now lower through the direct
positive equality branch instead of materializing a negated boolean,
which removes the two CTF-06 theorem witness-mismatch inversions. The
CTF-06 theorem now carries the input lovelace and input junk quantity
facts directly as source predicates, using grouped theorem arithmetic
for `REQUIRED-LOVELACE - 5000000`; the validator no longer emits
runtime-only theorem witness mismatch guards. A 2026-06-25 correctness
follow-up changed the CTF-06 input `Value` policy bound from one total
policy slot to two, matching ADA plus the selected native policy. A
later 2026-06-25 CPS refinement elides a dead final
`ASSERT CONTINUING OUTPUT` sequence binder. A subsequent CPS
refinement shares the bounded non-lovelace asset lookup function when
the same already-bound policy/token operands and map bounds are used
more than once. The current profile is 28,553 UPLC bytes, 363
manifest-counted UPLC lines, and 54
manifest-counted builtins.
Runtime
script-hash native-asset sums can use declared input/output `Value` map
bounds, Blaster script-hash native-asset total predicates lower to
bounded serialized `TxOut`/`Data.Map` scans, and continuing output
`HAS-VALUE` checks read output `n` directly after `AT SCRIPT-HASH`
instead of aggregating every output at that script again. The focused
Nix CTF obligations gate builds `CabolBlaster.Spec` and
`CabolBlaster.Obligations`. A prior focused `CabolBlaster.Prepared`
run timed out after 300 seconds against the previous larger profile;
after the Nix-built Blaster dependency closure was realized locally, a
2026-06-25 rerun against the earlier 46,031-byte / 578-line /
104-builtin profile also timed out after 300 seconds. A follow-up
2026-06-25 rerun against the then-current 43,769-byte / 551-line /
93-builtin profile still timed out in `CabolBlaster.Prepared` after
300 seconds. A later 2026-06-25 focused Nix rerun against the then-current
43,275-byte / 545-line / 83-builtin profile still timed out in
`CabolBlaster.Prepared` after 300 seconds. A 2026-06-25 focused
Nix rerun against the then-current 41,853-byte / 525-line /
77-builtin profile still timed out in `CabolBlaster.Prepared` after
300 seconds. A focused rerun against the then-current 38,078-byte /
480-line / 68-builtin profile still timed out in
`CabolBlaster.Prepared` after 300 seconds. A focused rerun against the
then-current 36,910-byte / 466-line / 66-builtin profile still timed
out in
`CabolBlaster.Prepared` after 300 seconds. A focused rerun against the
then-current 36,204-byte / 457-line / 65-builtin profile still timed
out in `CabolBlaster.Prepared` after 300 seconds. A focused rerun
against the then-current 35,329-byte / 445-line / 62-builtin profile
still timed out in `CabolBlaster.Prepared` after 300 seconds. A focused
rerun against the then-current 34,369-byte / 433-line / 62-builtin
profile still timed out in `CabolBlaster.Prepared` after 300 seconds.
A focused rerun against the then-current 31,930-byte / 404-line /
58-builtin profile still timed out in `CabolBlaster.Prepared` after
300 seconds. After the input `Value` policy bound was corrected, a
focused rerun against the 35,859-byte / 451-line / 62-builtin profile
also timed out in `CabolBlaster.Prepared` after 300 seconds. A focused
rerun against the then-current 35,685-byte / 449-line / 62-builtin
profile also timed out in `CabolBlaster.Prepared` after 300 seconds. A
focused rerun against the current 28,553-byte / 363-line / 54-builtin
profile also timed out in `CabolBlaster.Prepared` after 300 seconds.
The current CTF-06 profile reaches strict Blaster `Valid` through the
focused legacy list-case prep wrapper, which layers
`BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` on top of the local
`BLASTER_LAKE_PREP_CEK=1` proof-fastpath patches. Current-HEAD
prep-CEK-only replays get through generated source, `Prepared`, and
`Obligations`, then time out in `CabolBlaster.Theorems`.
Discarded single-destination `COMPUTE` temporaries now fuse into
immediate reject guards, including the CTF-06 minimum-tip guard. A
2026-06-27 correctness follow-up fixed the fused
`COMPUTE ...` / `IF computed < ... REJECT` polarity so the reject
branch is taken when the source reject condition is true; the focused
`compute_reject_guard_test` covers both accept and reject under `pluc`
and is included in O3 correctness coverage. CTF-06 is now marked strict
`Valid` when run with the local Blaster proof-fastpath patches.
The manifest runner now has opt-in Blaster preparation triage controls:
`BLASTER_LAKE_PROFILE=1` / `BLASTER_LAKE_PROFILE_FILE=...` record
target-level Lake timings, `BLASTER_LAKE_PREP_TRACE=1` patches a
non-shared generated Lake project (`BLASTER_LAKE_REUSE=0`) so
PlutusCore's `#prep_uplc` emits coarse phase markers,
`BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=N` patches that same non-shared
generated dependency checkout so `#prep_uplc` optimizes bounded CEK
preparation in fuel chunks of at most `N`, and
`BLASTER_LAKE_OPT_TRACE=1` patches Blaster optimizer counters around
`Optimize.main`, `optimizeExprAux`, match reduction, constant-match
propagation, and function propagation. The optimizer trace now also
writes `cabol-opt-profile.log`, `cabol-reduce-match.log`, and a
single-line `cabol-reduce-match-current.log` inside the generated Lake
project so future probes do not depend on Lake relaying Lean
stdout/stderr and can identify the currently active `reduceMatch?`
candidate at timeout. Decision recorded 2026-06-27: pursue this
opt-in checkpointing path as the least-invasive Blaster-side first
mitigation; it is an experimental runner patch, not a CABOL UPLC
generation change, and it intentionally refuses the shared Lake
workspace cache.
A 2026-06-27 warm disposable CTF-06 probe had `lake update` at 22.161s,
built `CabolBlaster.Spec` in 7.3s, then timed out in
`CabolBlaster.Prepared` after 300.167s. A later optimizer-instrumented
probe rebuilt the patched dependencies, built `CabolBlaster.Spec` in
4.5s, then timed out in `CabolBlaster.Prepared` after 600.192s. Neither
run produced `Prepared.olean`, `Prepared.ilean`, or generated C.
The decisive counters are the live Lean stack samples. Sample 1 showed
3,250 samples in `Blaster.Optimize.Optimize_main`, 773 in
`optimizeExprAux`, 681 in `OptimizeMatch.reduceMatch?`, 419 in
`reduceMatch?.tryReduction?`, and 406 in Lean WHNF. Sample 2 showed
3,807 / 1,285 / 1,132 / 750 / 713 for the same stack. A lower-overhead
v3 counter build still showed 3,445 in `Optimize.main`, 932 in
`optimizeExprAux`, 846 in `reduceMatch?`, 566 in `tryReduction?`, and
539 in Lean WHNF, while the counter increment helpers were no longer
hot. `FunPropagation` frames were present but small relative to
`reduceMatch?` / WHNF. The v6/v8 candidate logger then made the stuck
site concrete: a warm 180s `CabolBlaster.Prepared` probe timed out with
`cabol-reduce-match-current.log` at
`PlutusCore.UPLC.CekMachine.runSteps.match_1`, phase `before-whnf`,
fuel literal `8984`, and `State.Eval` depth 82. The sampled
`runSteps` fuel literals in `cabol-reduce-match.log` ranged from 8795
to 9918, so the 10,000-fuel preparation was still around the first
10-12% of CEK execution when it timed out. A later v8 trace that also
resolves CEK environment bindings timed out at fuel 9057 with
`runSteps.match_1` before WHNF on `State.Eval`; the active term was
`Var(dbi_22)` under a `RightApplicationOfValue` frame for
`BuiltinFun.EqualsData`, and `dbi_22` resolved to
`VCon(Const.Data)`. Nearby periodic samples showed the same CEK state
moving through `SndPair (UnConstrData data)`, `HeadList`, `IfThenElse`,
and `LessThanInteger` frames. This ties the hot state to evaluation of
decoded datum/value data, not to an arbitrary opaque Lean expression.
Calibration targets in the same disposable workspace sharpened the
scale picture: a 1,000-fuel variant timed out after 120s with final
`runSteps` fuel 90, while a 100-fuel variant completed in 11.971s
(`CabolBlaster.PreparedFuel100`, Blaster target 10s) after 1,334,443
optimizer iterations, 19,704 `reduceMatch?` calls, and 15,982
successful reduce-match WHNF cache entries. The first opt-in
checkpointing prototype then rebuilt a disposable CTF-06 workspace
with `BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=50` and built
`CabolBlaster.PreparedFuel100`, but that was a false-positive for proof
progress: it started chunks with `cekExecuteProgram`, and
PlutusCore's `runSteps` returns `State.Error` at fuel zero, so an
unfinished intermediate chunk collapsed the prepared proposition to
`fun _ => State.Error`. The corrected checkpoint path now starts from
the initial CEK state, uses a resumable intermediate runner whose
zero-fuel case returns the current state, and reserves normal
`runSteps` exhaustion for the final chunk. Focused 2026-06-28 probes
confirmed the semantics and the remaining scale problem: 51 fuel with
chunk 50 built `Prepared` in 5.5s and printed a constant `State.Error`
as expected for insufficient final fuel; 501 fuel with chunk 50 built
in 171s after 15,598,844 optimizer stack steps and also printed
constant `State.Error`; full 10,000 fuel with chunk 50 was still
CPU-bound in Lean when killed after 627.719s, and chunk 500 was still
CPU-bound when killed after 768.586s. At that point, before the later
2026-06-30 proof-fastpath fix, full 10,000-fuel CTF-06 strict `Valid`
was still open.
A 2026-06-29 follow-up opened upstream Lean-blaster issue #138 and
tested cache-preserving checkpoint preparation. Reusing the optimizer
environment across 501-fuel / chunk-50 checkpoints grew the preserved
WHNF cache to 154,236 entries and reduced optimizer stack steps from
15,598,844 to 12,995,851, but the real `Prepared` build still took
354.723s and remained dominated by CEK-state match reduction. The local
manifest-runner checkpoint patch now threads a sanitized `TranslateEnv`
between chunks: reusable global / WHNF / matcher / function caches are
kept, while local rewrite cache, hypothesis context, match context,
visited-recursion state, options flags, restart flag, local context, and
SMT state are reset before the next chunk. A real low-fuel CTF-06 smoke
with chunk 50 rebuilt patched `PlutusCore.UPLC.PreProcess`, completed
`CabolBlaster.Prepared` for fuel 51, and printed
`fun ctx => State.Error`, confirming the final chunk still uses normal
fuel-exhaustion semantics.

A subsequent local CEK-specialized `#prep_uplc` path now exists as an
opt-in runner patch (`BLASTER_LAKE_PREP_CEK=1`, generated workspaces
only). It applies a conservative Blaster match-reduction fast path
(`BLASTER_LAKE_MATCH_FASTPATH=1`, also available independently) that
selects known-constructor match alternatives directly and falls back to
the existing reducer for named/unknown patterns, avoiding generic
matcher-body WHNF in the #138 hot path. It also evaluates CEK `State` /
`Term` / `Frame` constructors in Lean meta code instead of sending the
whole `runSteps` expression to Blaster's generic optimizer. It
preserves the semantic fixes found by the prototype: `UnConstrData`
returns a `Const.Pair` whose fields are `Const.Integer` and
`Const.ConstDataList`; symbolic `FstPair` / `SndPair` use `Prod.fst` /
`Prod.snd`; and list builtins support generic `Const.ConstList` in
addition to `ConstDataList` / `ConstPairDataList`. With selective
continuation specialization for symbolic data/list/pair-list paths, the
disposable CTF-06 workspace builds full-fuel `CabolBlaster.Prepared`;
generated module time was 1.7-15s after dependency replay in local
probes. A traced CTF-06 theorem-side scratch run with the match fast path
showed the prior generic matcher-WHNF path gone (`reduceMatch.try`
stayed at zero), then exposed broad traversal of the expanded theorem
formula (`Eq`, `BEq.beq`, `Not`, `LT.lt`, `List.cons`, and
`Data.Constr`) as the next bottleneck. Full `CabolBlaster.Theorems`
still times out after 300s with the original generated
`blaster (timeout: 10)` proof. Temporary proof experiments show the
remaining blocker is theorem-side proof search / optimization over
unfolded match-shaped source hypotheses and the prepared match tree, not
`#prep_uplc` preparation.

2026-06-29 follow-up: the manifest runner now also has
`BLASTER_LAKE_PROOF_FASTPATH=1` (generated workspaces only, implied by
`BLASTER_LAKE_PREP_CEK=1`). This local Blaster optimizer patch reduces
known `Data.casesOn`, `List.casesOn`, CEK `fromHaltState.match_1`, and
the CABOL CEK-prep case wrappers before generic optimization, and pushes
`isSuccessful`/`isHaltState` through known CEK `State.Error` /
`State.Halt` and known Data/List case wrappers. It is intentionally
conservative: unknown scrutinees and named/unknown patterns fall back to
the existing Blaster optimizer. Focused runner coverage verifies dry-run
behavior, shared-workspace refusal, patch insertion, and idempotence.
This was implemented locally only; nothing has been pushed upstream. A
focused Nix-backed CTF-06 rerun with `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_REUSE=0`, and `CabolBlaster.Prepared` first exhausted the
300s Lake-command guard while rebuilding patched dependencies from a
fresh disposable workspace at 297/302 modules; the immediate warmed
rerun replayed the patched dependencies and built `CabolBlaster.Prepared`
successfully in 11s. A warmed `CabolBlaster.Theorems` run replayed
`Prepared`, built `CabolBlaster.Obligations` in 1.3s, and then timed out
after 300s in `CabolBlaster.Theorems`, confirming the remaining blocker
is still theorem-side proof optimization/search rather than CEK
preparation or patch typechecking.

2026-06-29 proper-fix follow-up: the local match fast path now fixes
the actual Lean matcher alternative bug instead of working around it.
Both the direct constructor reducer and Blaster's generic matcher
reducer route selected alternatives through `betaReduceRhs`, which
forces Lean's hidden `Unit` thunk for nullary alternatives. The proof
fast path was also extended to recursively push success predicates
through known CEK/Data/List case wrappers, handle Plutus bool
`ifThenElse`, and keep Prop-valued matcher apps compact instead of
optimizing every branch. Verified locally with
`scripts/test_blaster_manifest_runner.sh` and a cold generated CTF-06
`BLASTER_CTF_TARGETS=CabolBlaster.Optimize` run under
`BLASTER_LAKE_PREP_CEK=1`: `CabolBlaster.Optimize` built successfully
and reported `Undetermined` in 1.7s. At that historical checkpoint, full
`CabolBlaster.Theorems` / SMT proof remained open; scratch translator
experiments were not shipped after reaching a Lean stack overflow.

2026-06-30 theorem-side proper-fix follow-up: the local Blaster runner
patch now gets CTF-06 past the concrete translator failures seen after
`Prepared` started completing and avoids the later recursive-body
optimizer runaway. The known-case/projection simplifier is binder-safe,
ByteString relational operators are routed to string SMT operators, and
the final known-case sweep is skipped in `onlyOptimize` mode. A follow-up
also reduces ledger `mkDataConstr` as `Data.Constr` and reduces known
`txInfoInputsToListData` / `txInfoOutputsToListData` serializer
applications over concrete list spines, so singleton input/output
serialization no longer leaves the old false counterexample branch. The
CABOL Blaster generator now aligns source-side theorem predicates with the
imported UPLC equality surface: Data comparisons use `equalsData`, script
address predicates use `cabolHasScriptAddress` over
`equalsData (Data.B ...)`, and the theorem script preserves
`cabolCurrentRedeemerPresent` while splitting singleton spending
input/output/datum structure.

A fresh CTF-06 run from the repo patch with `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_REUSE=0`, and a disposable workspace rebuilt the patched
dependency closure and built `CabolBlaster.Prepared` plus
`CabolBlaster.Obligations` successfully. The all-in-one strict command hit
the 300s Lake timeout because cold dependency compilation shared the same
target budget; a warmed direct `CabolBlaster.Theorems` rerun in the same
workspace passed under the same 300s cap and reported `✅ Valid` for the
generated theorem branches.

A full focused Nix-backed CTF-06 gate later passed with the normal 1200s
Lake timeout under the legacy list-case prep profile:
`BLASTER_CTF_CASES=ctf-06-tipjar-v2 BLASTER_LAKE_REUSE=0 BLASTER_LAKE_PREP_CEK=1 BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200 make test-blaster-ctf-nix`.
That profile builds `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
`CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; current
preserved evidence reports `Valid` in `/tmp/cabol-ctf06-legacy-target`.
`make test-blaster-ctf-06-nix` is the focused wrapper for this CTF-06
proof gate.

The theorem-side #138 root cause was that branch-local arithmetic facts
were present in hypotheses but not usable by the relational optimizer, and
Plutus integer internal builtins stayed opaque instead of reducing to Lean
`Int` operations. The local proof-fastpath patch now populates Blaster's
`equalityMap` from Nat/Int equalities using structurally larger-to-smaller
orientation, rewrites relational operands from that map, normalizes
`addInteger` / `subtractInteger` / integer equality and ordering builtins,
and re-enters optimizer processing after success-state simplification. The
previous spurious concrete `Falsified` model is gone; the concrete model
evaluated through `cabolBlasterDiagnosticExecState` halts successfully.

The current CTF-06 root cause is therefore split cleanly. The original
preparation-phase problem was Blaster's `#prep_uplc` optimizing the
specialized CEK interpreter (`runSteps` / `step` / builtin evaluation)
over the whole imported UPLC program; the local CEK-prep and matcher
fast paths move CTF-06 past that phase. The later #138 theorem-side
runaway was residual known cases hidden behind selector applications and
generated matcher helpers; the final known-case sweep plus known
serializer reducers fix that path. The final symbolic `Value` map/list
arithmetic branch is closed by equality-map relational rewrites plus
Plutus-integer builtin reduction. CTF-06 is no longer blocked on
`#import_uplc`, missing CABOL syntax/lowering, cold Lake dependency cache,
recursive UPLC walkers, textual builtin count, one isolated source span,
or the old optimizer blowup.
`scripts/compare_ctf06_aiken.sh` now compares CABOL CTF-06 against the
upstream Invariant-0 Aiken validator. Current `nixpkgs#aiken` exits
nonzero while rebuilding the old upstream project after printing
`Compiling ctf/tipjar_v2`, so the helper also supports
`AIKEN_SKIP_BUILD=1` to decode the upstream committed `plutus.json`.
Using that committed blueprint, CABOL CTF-06 is 619 flat bytes versus
1,945 flat bytes for upstream Aiken. Textual UPLC bytes are not directly
comparable across these emitters because the Aiken decoder produces
deeply indented pretty text. A representative native-shape `pluc`
fixture now accepts for both artifacts: CABOL V3 single-context CTF-06
costs 37,520,479 CPU / 72,476 mem, while upstream Aiken V2
datum-redeemer-context costs 93,728,176 CPU / 312,918 mem for the same
semantic tipjar update. This is not an exact ABI/context comparison,
but it answers the current on-chain-cost question better than textual
builtin counts: CABOL has more textual builtin occurrences because
lowering inlines data/map/list destructors, while dynamic execution can
still be cheaper on the representative path.

2026-06-20 — CTF-07 multisig-treasury-v2 validation-token escape now
declares the bounded exploit shape in its context metadata: two inputs,
one output, one signatory, and one input/output native-asset `Value`
policy/token slot. The theorem now states the runtime-required
multisig input count and validation-token input total explicitly,
alongside the treasury input, zero multisig continuations, attacker
asset output, and attacker signature predicates. Regenerating
`ctf-07-multisig-treasury-v2` at `-O 3` now recognizes the zero-output
count guard and fuses the immediate bounded validation-token sum reject
guard without rebinding the discarded `RETURNING` variable. Exact
`COUNT 1` guards over the declared two-input witness now lower as
finite exact-one boolean checks instead of materialized integer counts.
Another 2026-06-25 follow-up lets linkage record-field and leaf-key
caches wrap immediate fused bounded value-sum reject guards, so the
validation policy/name fields decode once at first use and the later
attacker-output and signature checks reuse the cached redeemer field
list.
Another 2026-06-25 follow-up fuses adjacent exact-one
`count-tx-inputs-at-script` guards over the declared two-input witness
into one status-returning bounded scan, preserving the original first
vs second count reject reason while avoiding a second input-list pass.
The one-slot bounded `sum-output-value-at-address` asset path also
returns the matched amount directly instead of materializing an
accumulator add.
Another 2026-06-25 follow-up fuses that two-input count status scan with
the later validation-token `sum-input-value-at-script` guard when the
value hash is one of the counted scripts. The intervening zero-output
guard still runs before the value reject, preserving source reject
ordering while avoiding the standalone input value scan.
It records
`proofPreparation: phase=nonrecursive, recursiveUplc=False,
recursiveListWalker=False` with 40,921 UPLC bytes, 517 UPLC lines, and
66 manifest-counted builtins after the V3 preamble decodes cached
bounded `txInfo.outputs` once for output scans while deliberately
leaving two-slot `txInfo.inputs` scans local, after the UPLC optimizer
stopped duplicating multi-use partial decoder bindings, and after
bounded script-hash input/output scans started comparing ledger-origin
credentials directly against constructed `ScriptCredential` data. The
focused Nix CTF obligations gate
builds `CabolBlaster.Spec` and `CabolBlaster.Obligations`. Older
focused `CabolBlaster.Prepared` runs against larger 2026-06-25 profiles
timed out under 300-second caps. Current preserved evidence uses
`BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1`, and
`BLASTER_LAKE_TIMEOUT_SECONDS=1200`; it built `Prepared`,
`Obligations`, `Theorems`, and `Diagnostics`, and
`CabolBlaster.Theorems` reported `Valid` in
`/tmp/cabol-ctf07-prep-cek` (`Theorems` 27s on 2026-07-19).
`make test-blaster-ctf-07-nix` is the
focused wrapper for this legacy list-case proof profile.

2026-06-20 — CTF-09 multisig-treasury-v3 validation-token
double-satisfaction now generates a nonrecursive Blaster project profile
for the bounded exploit shape. Runtime `VALUE-OF-MINT-ASSET` and
theorem `MINT CONTAINING ASSET ... TOTAL-QUANTITY ...` predicates can
use declared mint `Value` policy/token bounds, parallel to the existing
input/output `Value` bounds. The fixture declares two outputs, one
minted policy/token slot, and one output policy/token slot. A
2026-06-25 source-fidelity pass removed the redeemer-supplied
`VALIDATION-POLICY-ID` field/premise and uses `CURRENT-POLICY-ID` for
the runtime output asset scans and theorem output asset predicates,
matching the policy's `ownCurrencySymbol` source. The theorem generator
now lowers `CURRENT-POLICY-ID` as a minting-only bytes operand in
generic asset-policy positions and rejects that operand for non-minting
theorem purposes. Regenerating `ctf-09-multisig-treasury-v3` at `-O 3`
also fuses the immediate bounded minted-token and output asset-sum
reject guards. Its exact
two-output `COUNT 1` script-output guard now fuses with the following
bounded `sum-output-value-at-script` reject guard when the output
`Value` map bounds are declared, preserving the original count-vs-value
reject reason through a status result while scanning the bounded outputs
once. It records `proofPreparation: phase=nonrecursive,
recursiveUplc=False, recursiveListWalker=False` with 38,501 UPLC bytes,
482 UPLC lines, and 61 manifest-counted builtins after the V3 preamble
decodes cached bounded `txInfo.outputs` once for the script-output and
attacker-output checks, after bounded output script-hash scans started
comparing ledger-origin credentials directly against constructed
`ScriptCredential` data, and after fused bounded value-sum guards can
reuse cached linkage keys and record field lists plus the UPLC optimizer
stopped duplicating multi-use partial decoder bindings. A 2026-06-25
follow-up specializes the fused count+value helper into unseen/seen scan
states so literal state branches are not emitted. The
focused Nix CTF obligations gate
builds `CabolBlaster.Spec` and `CabolBlaster.Obligations` against the
current 38,501-byte profile. Older focused `CabolBlaster.Prepared` runs
against larger 2026-06-25 profiles timed out under 300-second caps.
Current preserved evidence uses `BLASTER_LAKE_REUSE=0`,
`BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1`, and
`BLASTER_LAKE_TIMEOUT_SECONDS=1200`; it built `Prepared`,
`Obligations`, `Theorems`, and `Diagnostics`, and the theorem build
reported `Valid` in `/tmp/cabol-ctf09-prep-cek` (`Theorems` 6.4s on
2026-07-19). The successful
generator shape clears
non-spending `cabolCurrentRedeemerPresent` facts, splits minting
script-info, and destructures the bounded `txInfo.outputs` evidence
before SMT so the previous unsupported `Voter.CommitteeVoter`
translation and unsolved `MintingScript` goal are both closed. CTF-09 is
now strict `Valid` under the legacy list-case prep profile.

2026-06-20 — CTF-10 king-of-cardano extra-continuation defect now
reaches strict Blaster `Valid` under the Nix-backed CTF driver. The
fixture declares the bounded witness shape as two transaction outputs
and one output `Value` policy/token slot, so runtime output scans and
generated theorem predicates lower without recursive output or value-map
walkers. Regenerating `ctf-10-king-of-cardano` at `-O 3` records
`proofPreparation: phase=nonrecursive, recursiveUplc=False,
recursiveListWalker=False` with 44,185 UPLC bytes, 553 UPLC lines, and
85 manifest-counted builtins.

High-level: as of the snapshot above the corpus compiles end-to-end, all
six V3 script purposes are wired, Map/Constr/Data-destructuring language
support has shipped, and the Blaster `VERIFICATION DIVISION` theorem
surface (`cabol compile --blaster`) covers a broad set of operands and
predicates across all purposes (transaction/value/asset/datum/address
predicates, the current-* objects, and a large `FUNCTION` operand family),
exercised by the in-tree `blaster_*` fixtures and the strict smoke gate.
The authoritative, structured status is the Feature Status matrix below.

Midnight/ZKIR implementation status (2026-06-19)
------------------------------------------------

The in-progress Midnight/ZKIR path now has required `COMPILER-TARGET`
dispatch, `CARDANO-UPLC-V3` corpus migration, `MIDNIGHT-ZKIR-V1`
parsing/validation, a CABOL-owned Midnight IR, Compact source
generation, a machine-readable artifact manifest, and optional Compact
toolchain invocation. Target names are intentionally canonical:
`CARDANO-UPLC-V3` names the current Cardano/UPLC backend,
`MIDNIGHT-ZKIR-V1` names the Midnight backend, and
`PLUTUS-UPLC-V3` is not a compatibility alias. The first
supported Midnight contract shape includes `LEDGER-STORAGE`,
`WITNESS-STORAGE`, `ENTRY-POINT`, structured `REJECT-TRANSACTION CODE`,
`FUNCTION PERSISTENT-HASH(...)`, explicit `MOVE ... WITH DISCLOSURE`,
the `DISCLOSE source TO target` alias, fixed byte-vector and field
element sugar kept as distinct type families, `LOW-VALUES` byte
initialization, local `COMPUTE`, `ADD`,
`SUBTRACT`, `SET` assignment, and ordinary `EVALUATE` / `WHEN` control
flow followed by explicit disclosure. Ledger and Linkage `MAP-OF`
declarations now lower to Compact `Map<K,V>` types for the conservative
BYTESTRING (`Bytes<32>`), INTEGER (`Uint<64>`), and DATA (`Field`)
mapping, and `MAP-NAME(KEY)` source operands lower to `map.lookup(key)`
with key arity/type diagnostics. Linkage maps are read-only public entry
inputs; ledger maps remain the only source-level mutable map storage.
Map lookup keys, map insert key/value-source operands, and integer
read-modify-write key/source operands may read materialized local
`OCCURS` tables through range-checked finite selection, so they do not
emit raw Compact array access.
`MOVE source TO MAP-NAME(KEY) WITH DISCLOSURE` now lowers to Compact
`map.insert(disclose(KEY), disclose(source))` when the key and value
types match. Explicit integer map arithmetic updates,
`ADD source TO MAP-NAME(KEY) WITH DISCLOSURE` and
`SUBTRACT source FROM MAP-NAME(KEY) WITH DISCLOSURE`, now lower as
read-modify-write inserts using `map.lookup(KEY)` plus a disclosed
inserted value. Bare map arithmetic without disclosure and arithmetic
over non-INTEGER map values remain diagnostics. Working-storage and
witness `MAP-OF` declarations remain diagnostics until local/default map
values and private map ABI semantics are specified.
Exact-width
`STRING ... DELIMITED BY SIZE ... INTO local-field` lowers fixed byte
concatenation to Compact `Bytes[...]`, with source widths required to
sum exactly to the target width. `MOVE CORRESPONDING` expands
matching grouped leaf fields into ordinary checked assignments, with
qualified Compact names when duplicate leaf names would collide.
`MOVE CORRESPONDING source TO ledger-target WITH DISCLOSURE` applies
the same expansion to matching ledger leaf fields and emits disclosed
ledger writes; the bare form still reports the ordinary missing
disclosure diagnostic for ledger destinations. Simple
paragraph `PERFORM` and `PERFORM A THRU B` inline named paragraphs into
the entry circuit, with diagnostics for missing paragraphs and cycles.
Integer `PERFORM VARYING` loops lower in two checked forms. When
`FROM`, `BY`, and `UNTIL` can be evaluated at compile time from
declaration values or prior local static integer assignments from
`MOVE`, `COMPUTE`, `ADD`, or `SUBTRACT`, the loop is fully unrolled.
When `FROM`, `BY`, or `UNTIL` depend on public runtime integer data, the
Midnight IR emits a bounded dynamic unroll: runtime `FROM` and `BY`
operands are snapshot before the loop, `BY = 0` emits a local
`PERFORM-ZERO-STEP` rejection, and each iteration updates the varying
field plus supported local integer body effects, including valid
`SET condition-name TO TRUE` assignments to local fields, behind an
active guard. Public `DISPLAY` operands lower under the same active
guard, including local materialized `OCCURS` element reads rendered as
finite conditional expressions with active-guarded
`OCCURS-INDEX-RANGE` checks; witness-tainted `DISPLAY` remains a
privacy diagnostic. Local `MOVE` and `SET identifier TO value`
assignments in bounded dynamic loops use the same finite materialized
`OCCURS` read model for runtime table indexes, so they do not emit raw
Compact array access. Local `ADD` / `SUBTRACT` source operands and
local `COMPUTE` arithmetic
expressions in bounded dynamic loops use that same active-aware finite
read model when they reference materialized `OCCURS` tables. The
deterministic Data-destructuring CALL family
(`CALL "data-constr-tag"` and `CALL "data-constr-field-*"` with
`RETURNING`, and literal non-negative field indexes for the field forms)
also lowers as active-guarded local assignments, and its data operands
may read materialized local `OCCURS` tables through the same active-aware
finite selection. Exact-width
`STRING ... DELIMITED BY SIZE ... INTO local-field` bodies lower as
active-guarded local byte assignments when the target already has a
current local value for inactive iterations. Fixed-width runtime
delimiter scans in those dynamic loop bodies also lower when the finite
delimiter-position combinations exactly fill the target and the target
has a current local fallback value; their local
`STRING-DELIMITER-RANGE` assertion is guarded by the loop active flag so
inactive unroll slots do not fail the proof. `STRING WITH POINTER`
inside bounded dynamic loops lowers in the same fixed-width subset when
the pointer is a local numeric field with a current local fallback value.
No-`VALUE` `WORKING-STORAGE` fields of deterministic Midnight scalar or
fixed-byte type now provide that fallback (`0`, empty bytes, or
`false`), and the Compact renderer emits the default local binding only
when generated code actually reads it.
The lowerer emits active-guarded target and pointer assignments,
active-guarded runtime pointer range assertions, and active-guarded runtime
delimiter assertions; partial writes preserve bytes from the current
local target value. Fixed-width `UNSTRING` with one non-empty fixed-width
delimiter also lowers in bounded dynamic loop bodies as active-guarded
local byte assignments, allows trailing source bytes after the last
declared target, emits active-guarded `UNSTRING-DELIMITER-RANGE`
assertions for runtime source/delimiter data, supports local numeric
`WITH POINTER` start/update with active-guarded
`UNSTRING-POINTER-RANGE` assertions, and optionally updates a local
numeric `TALLYING` counter when all targets/pointers/counters have
current local fallback values. Fixed-byte
`INSPECT target TALLYING counter FOR [ALL] needle` lowers in bounded
dynamic loops as an active-guarded local counter assignment when the
counter has a current local fallback value. Local materialized
`OCCURS` table `INSPECT TALLYING` lowers in the same body subset by
emitting a finite count expression over the materialized element values
and active-guarding the counter update. Fixed-byte
`INSPECT target REPLACING ALL/FIRST/LEADING search BY replacement`
also lowers in bounded dynamic loops as an active-guarded local byte
assignment when the local target has a current fallback value and the
search/replacement widths match; `INSPECT ANY ASSET` remains outside
the dynamic-loop body subset.
Guarded `MOVE ... WITH DISCLOSURE` writes to `LEDGER-STORAGE` and
active-guarded `REJECT-TRANSACTION` statements may also appear in those
bodies; the lowerer emits public active-guarded ledger assignments for
ordinary fields and active-guarded `map.insert(disclose(KEY),
disclose(value))` operations for ledger `MAP-OF` entry targets, with
key and source operands allowed to use the same active-aware finite
materialized `OCCURS` read model.
`MOVE CORRESPONDING` in bounded dynamic bodies expands matching group
leaf fields into active-guarded local assignments, and
`MOVE CORRESPONDING source TO ledger-target WITH DISCLOSURE` expands
matching ledger leaf fields into active-guarded disclosed writes.
Disclosed `ADD` / `SUBTRACT` ledger updates in bounded dynamic loops
lower through the same active guard, including map read-modify-write
inserts for `MAP-OF ... TO INTEGER`; their key and source operands may
also read from materialized local `OCCURS` tables without emitting raw
Compact array access. The ledger target is not fed back into static loop
analysis. Runtime `PERFORM VARYING` `UNTIL` conditions also use the
same active-aware finite selection for materialized local `OCCURS`
reads, including the final unroll-limit check, so loop termination does
not emit raw Compact array access. Public runtime `IF`, ordinary
`EVALUATE`, and
`EVALUATE MATCHING` branches may guard those same supported body
effects and may contain `EXIT PERFORM`; branch conditions are
snapshotted before branch assignments and public `IF` / ordinary
`EVALUATE` conditions may read materialized local `OCCURS` tables
through active-aware finite selection, so following statements and later
iterations see the merged active/SSA values without raw Compact array
access. The loop then emits a
final `PERFORM-UNROLL-LIMIT` rejection if the public runtime condition
still has not been reached within the configured unroll limit. Private
or non-integer runtime `FROM` / `BY`, private runtime `UNTIL`,
non-terminating static loops, other unsupported body effects, and
private or otherwise unsupported runtime-controlled exit branches remain
diagnostics rather than emitting an underspecified Compact loop. Integer
`PERFORM UNTIL` loops lower in
the same two checked forms. Static loops are fully unrolled when the
compiler can simulate the loop condition and integer state updates
through the body, starting from declaration values or prior local
static integer assignments. Public runtime `UNTIL` conditions lower as
bounded dynamic unrolls, including materialized local `OCCURS` reads
through active-aware finite selection in the condition itself, when the
body effects are local integer updates,
valid `SET condition-name TO TRUE` assignments to local fields, guarded
ledger disclosure moves, local or disclosed-ledger `MOVE CORRESPONDING`
group leaf expansion, public `DISPLAY` including materialized local
`OCCURS` reads, deterministic
Data-destructuring `CALL "data-constr-*"` assignments with `RETURNING`
targets and literal field indexes, exact-width
`STRING ... DELIMITED BY SIZE` local byte assignments, fixed-byte
`UNSTRING` local byte assignments with optional `WITH POINTER`, fixed-byte
`INSPECT TALLYING` local counter assignments, fixed-byte
`INSPECT REPLACING` local byte assignments, or active-guarded
`REJECT-TRANSACTION` statements, optionally under public runtime `IF`,
ordinary `EVALUATE`, or `EVALUATE MATCHING` branches; each candidate
iteration computes an active guard from the current public condition,
updates locals and disclosed ledger targets, including ledger `MAP-OF`
entry inserts and disclosed arithmetic updates, only while active, and emits
`PERFORM-UNTIL-UNROLL-LIMIT` if the condition is still
false after the configured unroll limit. A top-level
`EXIT PERFORM` in statically unrolled or bounded dynamic loop bodies
stops after the current iteration and drops subsequent statements in
the same loop body. Circuit-level terminal statements inside loop
bodies (`ACCEPT`, `EXIT-CIRCUIT`, bare `GOBACK`, and
`GOBACK RETURNING`) now report `MIDNIGHT-PERFORM-010` instead of being
partially unrolled or falling through to a generic unsupported body
diagnostic; use `EXIT PERFORM` for loop control and place circuit exits
after the loop. The static loop simulator accepts local integer
`MOVE`, `COMPUTE`, `ADD`, `SUBTRACT`, `SET`, valid local
`SET condition-name TO TRUE`, and simple integer `MOVE ... WITH
DISCLOSURE` effects. Integer 88-level condition names are resolved
through their owning fields for static `PERFORM UNTIL`, `IF`, and
ordinary `EVALUATE` planning when that field has a static binding.
Statically decidable `IF` and ordinary `EVALUATE` branches inside those
loop bodies are simulated during unrolling, including their integer
state updates. Nested
`EXIT PERFORM` inside such a statically selected `IF` or `EVALUATE`
branch stops the current static or bounded dynamic loop and drops
subsequent statements / iterations. Public runtime `IF`, ordinary
`EVALUATE`, and `EVALUATE MATCHING` branches inside bounded dynamic
loops can also contain `EXIT PERFORM`; private exit-control conditions
and unsupported runtime branch forms remain diagnostics.
Exact-width `STRING` lowering covers `DELIMITED BY SIZE` and exact
static byte source / delimiter operands where the compiler can compute
the result width statically. Single-source fixed-width runtime
delimiter scans also lower when the target width determines an exact
valid first-delimiter position, or when a full-width target requires
the delimiter to be absent; the lowerer emits a local assertion for
that delimiter condition and writes a fixed-width prefix slice.
`STRING POINTER` clauses now lower for fixed-width strings when the
pointer is a positive numeric
`WORKING-STORAGE` item. Static pointer values may come from a
declaration-time value or a prior static local integer assignment from
`MOVE`, `COMPUTE`, `ADD`, or `SUBTRACT`; full overwrites do not need the
target's prior value, while partial pointer writes require an exact
static target byte value so the compiler can preserve prefix/suffix
bytes. Runtime/non-static pointer values lower through a bounded local
circuit assertion that the pointer is inside the valid one-based range.
For full-width writes that range is exactly `1`; for partial writes the
compiler reconstructs the fixed-width target with a finite conditional
over every legal pointer position, preserving prefix/suffix bytes from
the target's current local byte value. No-`VALUE` local fixed-byte
targets use the deterministic empty-byte default for that preserved
prefix/suffix; target shapes without a current value or deterministic
default remain diagnostics. Successful
exact static `STRING` assignments feed their resulting byte value back
into static analysis, so later static `INSPECT` and `UNSTRING` lowering
can consume the generated local value. Multi-source runtime delimiter
scans now lower for fixed-width sources when the finite combination of
runtime prefix lengths can produce exactly the target width; the lowerer
emits a local assertion for the selected delimiter positions and a
bounded fixed-width concatenation. Runtime delimiter scans combined with
`STRING POINTER` now lower in the same fixed-width subset: static
pointers use the known one-based start, runtime pointers get a local
range assertion, and partial writes preserve bytes from the current
local target value or a deterministic no-`VALUE` local default.
Unknown-width delimiter scans, pointer writes whose selected runtime
width cannot fit the target, and partial pointer writes whose target
has neither a current local value nor a deterministic local default
remain diagnostics.
`UNSTRING` lowers exact fixed-width splits with one non-empty fixed
byte delimiter, exact target count, and exact fixed-byte target widths.
Static byte sources/delimiters fold to literal target assignments;
runtime fixed-byte sources or delimiters lower by asserting the
delimiter positions implied by the target widths and assigning bounded
`slice<N>` expressions. Runtime `UNSTRING` may leave trailing source
bytes after the last declared target; those bytes are not copied into
any target. `UNSTRING POINTER` starts from a positive numeric
`WORKING-STORAGE` pointer. Static values may come from either
declaration or a prior local integer assignment from `MOVE`, `COMPUTE`,
`ADD`, or `SUBTRACT`; runtime/non-static values lower through a bounded
range assertion over every start position that leaves enough fixed-width
source bytes, with conditional `slice<N>` expressions selecting the
pieces for the runtime pointer value. Successful pointer-bearing
`UNSTRING` updates the pointer to the one-based position after the
source, and `TALLYING` assigns the number of produced target fields to a
local numeric counter.
`INSPECT` now lowers a conservative fixed-byte subset:
`INSPECT target TALLYING counter FOR [ALL] needle` counts
non-overlapping occurrences when target and needle are fixed-width
bytes. If both byte values are statically known the count is folded to a
literal; otherwise the lowerer emits a bounded Compact expression using
compile-time `slice<N>(target, index)` checks, so linkage and ledger
byte fields with known widths are supported at runtime.
`INSPECT local-occurs-table TALLYING counter FOR [ALL] needle` also
lowers when the `WORKING-STORAGE` `OCCURS` table has a statically
known count and every element has a materialized default, static, or
stable public runtime value. Fully static counts fold to literals;
otherwise the lowerer emits a finite Compact conditional count
expression over the materialized element values and avoids unresolved
array access.
`INSPECT target REPLACING
ALL/FIRST/LEADING search BY replacement` rewrites the target when
target, search, and replacement are fixed-width bytes and
search/replacement widths match. If all byte values are statically known
the rewritten bytes are folded to a literal; otherwise the lowerer emits
a bounded Compact expression using `slice<N>(target, index)` checks and
typed `Bytes[...]` reconstruction. Static byte knowledge is limited to
local `WORKING-STORAGE` exact-width byte literals, exact-width local
literal moves, and exact static byte outputs from `STRING`, `UNSTRING`,
and `INSPECT REPLACING`; ledger initializers, linkage inputs, and
witness values are not treated as compile-time constants.
`SEARCH` and `SEARCH ALL` lower to nested Compact `if` chains when the
searched table has a statically known `OCCURS` count; the generated
control flow binds the explicit `VARYING` index or the table's
`INDEXED BY` name for each one-based position. `TABLE(IDX)` references
inside matching `WHEN` branches are lowered when the `OCCURS` table has
an exact repeated static initializer such as `VALUE 7`, or when every
searched occurrence has a prior local static element value, including
`MOVE 13 TO TABLE(3)` and static `ADD` / `SUBTRACT` updates to literal
indexes, including qualified duplicate table names such as
`NUMS OF GROUP-A(1)`. No-`VALUE` local `OCCURS` declarations use
materialized defaults for static element modeling (`0` for numeric and
field-element tables, empty bytes for byte tables, and `false` for
boolean tables), so default-initialized table values can be searched and
read without diagnostics. Literal-index assignments from
stable public runtime operands, such as `MOVE LINKAGE-VALUE TO
TABLE(2)` or `MOVE LEDGER-VALUE TO TABLE(2)`, are also materialized for
later `SEARCH` predicates and reads; those materialized values can flow
through another literal-index OCCURS assignment. Direct
`WORKING-STORAGE` local sources such as `MOVE LOCAL-VALUE TO TABLE(2)`
are captured with a synthetic Compact snapshot binding at the
assignment point, so later reassigning `LOCAL-VALUE` does not mutate the
materialized table element. Deterministic function calls such as
`FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, TABLE(2))` can be
materialized when every argument is a static/default or stable public
runtime value. Static byte literals used this way preserve their exact
`Bytes<N>` width in Compact function type arguments. Witness-tainted
values and local values that cannot be captured as direct assignment
snapshots remain diagnostics. Static literal-index reads such as
`TABLE(2)` can also be substituted after those assignments and updates
in ordinary `MOVE` sources, arithmetic `COMPUTE` expressions, `ADD` /
`SUBTRACT` source operands, and `IF` / `EVALUATE` conditions. Direct
dynamic-index
reads in ordinary scalar `MOVE` sources now lower when every
WORKING-STORAGE occurrence has a materialized local value: the lowerer
emits a local one-based range assertion and a finite conditional
expression over those element values, so no unresolved Compact array
access is emitted. The same guarded finite-expression model is also
used in integer `COMPUTE` expressions, scalar `ADD` / `SUBTRACT` source
operands, `IF` conditions, `EVALUATE` conditions, and `SEARCH` branch
conditions/bodies after static current-index replacement has run.
Nested
intrinsic/function arguments reached from those guarded read-expression
positions are also lowered, including
`FUNCTION PERSISTENT-HASH(..., TABLE(runtime-index))`. Witness
`CALL ... USING`, `DISPLAY`, and `GOBACK RETURNING` operands are routed
through the same guarded lowering, with witness callback argument types
preserved from the original CABOL operands. Dynamic-index
`MOVE source TO TABLE(IDX)` now lowers for local `WORKING-STORAGE`
tables when every occurrence has a materialized old value and `source`
is static/default, stable public runtime, or a captured local snapshot:
the lowerer emits a range assertion and per-slot finite conditional
snapshot bindings. Dynamic-index `ADD source TO TABLE(IDX)` and
`SUBTRACT source FROM TABLE(IDX)` lower for local integer
`WORKING-STORAGE` tables under the same materialized-slot rule, using
range-checked per-slot arithmetic snapshot bindings. Dynamic-index
table values inside `SEARCH` report
`MIDNIGHT-SEARCH-002` when the table cannot be represented as a finite
materialized value set.
`EVALUATE MATCHING` lowers to constructor-tag dispatch with
`data_constr_tag(...)` and arm binders lower through
`data_constr_field_int`, `data_constr_field_bytes`, or
`data_constr_field_data` based on the bound target's Compact type. The
same direct `CALL "data-constr-tag"` and `CALL "data-constr-field-*"`
family now lowers as deterministic Compact expressions, not witness
callbacks; field extraction requires a literal non-negative index and a
`RETURNING` target.
Bare `GOBACK` / `GO-BACK` is accepted as the same empty successful
circuit completion as `EXIT-CIRCUIT`. `GOBACK RETURNING value` now
lowers to a typed Compact circuit return. The lowerer rejects mixed
value-return / empty-exit paths and mismatched value-return types with
`MIDNIGHT-GOBACK-001`, so a non-empty-return entry circuit must either
return a value or reject on every path.
Compact generation renders repeated local CABOL assignments as SSA-style
`const` bindings because Compact locals are immutable. Privacy-flow
checks cover missing ledger disclosure, witness-tainted `DISPLAY`, and
witness-tainted `IF` / `EVALUATE` / `SEARCH` conditions that control
public ledger writes, public `DISPLAY`, or public circuit returns. The
`SEARCH` check also covers the unrolled continuation path, so a
witness-tainted search predicate cannot privately choose whether an
`AT END` ledger write or public display is executed. Witness-tainted
conditions that choose an empty successful exit (`EXIT-CIRCUIT`, bare
`GOBACK`, or `ACCEPT`) before a later public boundary also report
`MIDNIGHT-PRIVACY-002`, including through nested source `IF`,
`EVALUATE`, `EVALUATE MATCHING`, `SEARCH`, performed paragraph bodies,
and `PERFORM ... THRU ...` paragraph ranges; identical empty-success
exits on all selected paths remain allowed. Witness-tainted conditions
that select local assignment targets through source `IF`, `EVALUATE`,
or `EVALUATE MATCHING` now conservatively mark those non-ledger targets
as witness-tainted, so a later public `DISPLAY` reports
`MIDNIGHT-PRIVACY-001` and a later `GOBACK RETURNING` reports
`MIDNIGHT-PRIVACY-003` instead of treating the local as public. Ledger
targets remain covered by the direct public-boundary diagnostic.
Witness-tainted conditions
may guard literal
`REJECT-TRANSACTION` statements; this is the intended ZK assertion
pattern for witness authorization. Direct witness-tainted
`GOBACK RETURNING` values report `MIDNIGHT-PRIVACY-003`.
`ENTRY-POINT ... USING` identifiers must resolve to `LINKAGE SECTION`
fields; using a `WORKING-STORAGE`, `LEDGER-STORAGE`, or
`WITNESS-STORAGE` item as a public entry argument reports
`MIDNIGHT-ENTRY-ARG-002`.
The Midnight lowerer rejects the older sketch form
`CALL "PERSISTENT-HASH"` for deterministic hashing, and the parser /
target design reject `DISCLOSE target FROM source` for disclosure moves.
It also rejects `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` as an
implicit-output witness fetch with `MIDNIGHT-WITNESS-002`; v1 witness
fetches must use `RETURNING` so private data flow is visible to privacy
analysis. Witness callbacks may not `RETURNING` directly into
`LEDGER-STORAGE`; return into private/local storage and use `MOVE ...
WITH DISCLOSURE` for the public write, otherwise
`MIDNIGHT-DISCLOSURE-001` is reported.
Cardano-only `VALIDATE`, `ASSERT`, legacy `REJECT`, and
`INSPECT ... FOR ANY ASSET` statements under `MIDNIGHT-ZKIR-V1` report
`MIDNIGHT-TARGET-001`, because those source forms are tied to the
Cardano V3 script context rather than Midnight entry-point circuits.
Handler-free `COMPUTE`, `ADD`, and `SUBTRACT` lower under
`MIDNIGHT-ZKIR-V1`; the scoped COBOL `ON SIZE ERROR` /
`NOT ON SIZE ERROR` forms are not part of the current Midnight arithmetic
subset and report `MIDNIGHT-ARITH-001`, including inside statically
planned and bounded dynamic loop bodies, instead of falling through to a
generic lowerer or `PERFORM` body diagnostic.
Fixed-width handling treats overwide inputs as local
compile/input-adapter/proof-setup errors, not classic COBOL truncation
and not on-chain verifier rejections; an overwide `PIC X(64)` entry-point
argument must fail before proof construction with the supplied value
validated as-is, not enter contract logic as a truncated value or a
contract-level `REJECT-TRANSACTION`.
Focused Midnight lowering coverage now also proves that source literals
are measured by encoded byte width: a UTF-8 two-byte literal assigned to
`PIC X(1)` reports `MIDNIGHT-SIZE-001` with the supplied literal counted
as 2 bytes, not as one character.
This is a boundary-validation rule, not a `.cabol` runtime mode:
adapters validate the original supplied payload, and no proof is built
for a silently truncated prefix.
The target and property docs now use explicit failure phases
(`compile`, `input-adapter`, `proof-setup`, `contract-reject`, and
`verifier-reject`) so COBOL-style local reports can stay verbose without
misclassifying local adapter/proof failures as transaction rejections.
The Midnight input-adapter API now exposes those phases structurally:
entry-point argument validators and both whole-contract and per-entry
ledger snapshot validators return `input-adapter` diagnostics, while
witness callback return validation returns `proof-setup` diagnostics;
compatibility helpers still project the same results back to plain
compiler diagnostics for existing callers.
`FUNCTION PERSISTENT-HASH(...)` is an ordinary COBOL-85-style
intrinsic expression in contracts and property expectations; the
string-named `CALL "PERSISTENT-HASH"` sketch form remains a negative
test input with a fix-it diagnostic.
The deterministic `CALL "data-constr-*"` accessor family remains its own
compatibility surface and does not weaken that rule: new pure
expression-like Midnight operations use `FUNCTION`, while witness and
host effects use explicit `CALL ... RETURNING` plumbing.
Midnight storage declarations are read as `PIC`
shape plus `USAGE` interpretation. `OCTET-VECTOR LENGTH N` is exact
byte-vector sugar for `PIC X(N) USAGE IS OCTET-VECTOR` and does not
desugar to `PIC 9(78)`. Explicit `PIC ... USAGE IS OCTET-VECTOR`
declarations must use byte-shaped `PIC X(N)`; numeric or missing PIC
shapes report `MIDNIGHT-TYPE-005`. Bare `PIC X(N)` remains ordinary
fixed-width byte/text storage; cryptographic byte-vector values such as
hash preimages, digests, and public keys should use
`USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N` so the compiler and
property shrinker keep that intent. `ZK-FIELD-ELEMENT` and
`USAGE IS ZK-FIELD-ELEMENT` are scalar-field sugar for
`PIC 9(78) USAGE IS COMPUTATIONAL-X`, and the mixed
`OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT` spelling remains
reserved until explicit bytes-to-field conversion semantics exist.
The misspelled `OCTET-ECTOR` shorthand is rejected by the parser with a
targeted suggestion to use `OCTET-VECTOR`; it is not accepted as an
alias.
Explicit `PIC ... USAGE IS COMPUTATIONAL-X` /
`PIC ... USAGE IS ZK-FIELD-ELEMENT` declarations must use exactly
`PIC 9(78)`; byte or wrong-width numeric PIC shapes report
`MIDNIGHT-TYPE-004`. The
property-testing design follows the same split: deterministic hashes are
ordinary `FUNCTION PERSISTENT-HASH(...)` expressions in contracts and
expectations, disclosure aliases lower to the same checked assignment,
local input assertions carry an explicit phase such as
`EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`, and
shrinkers must preserve failure phase, for example shrinking a 100-byte
`PIC X(64)` argument only to the shortest still-overwide input.
Such overwide values are scenario inputs to the local adapter, not
successful source-level `MOVE`s that rely on COBOL truncation.
The clarified design rule is that the compiler, property generator,
replay harness, diagnostics, source maps, ABI metadata, and direct-ZKIR
handoff artifacts preserve a canonical `(PIC shape, USAGE
interpretation, semantic domain)` triple. `OCTET-VECTOR LENGTH N` and
`ZK-FIELD-ELEMENT` are sugar for different triples, not two ways to name
one backend-sized storage bucket.
This byte/scalar split is aligned with Compact's `Bytes<N>` / `Field`
distinction: `PERSISTENT-HASH` lowers to a Compact `persistentHash`
operation returning bytes, and any future bytes-to-field path must be an
explicit conversion rather than declaration sugar.
The design docs now make the implementation contract explicit:
`FUNCTION PERSISTENT-HASH(...)` is parsed as an intrinsic expression and
is not silently recovered from a `CALL`; declarations retain both
post-desugaring `PIC` shape and `USAGE` interpretation; `OCTET-VECTOR
LENGTH N` fills in `PIC X(N) USAGE IS OCTET-VECTOR`, while
`ZK-FIELD-ELEMENT` fills in `PIC 9(78) USAGE IS COMPUTATIONAL-X`; and
the property generator must track source spelling, canonical shape,
usage, semantic domain, and failure phase so shrink/replay does not turn
byte-vector or adapter-error cases into scalar-field or contract-reject
cases. The design docs also now require AST, ABI manifest, source-map,
diagnostic, property replay, and direct-ZKIR plan metadata to preserve
those distinctions instead of inferring byte/scalar intent from names or
backend-sized representations.
The generated-property harness has now started as a separate executable:
`test/property/test_generated_properties.ml` accepts deterministic
`--seed`, `--count`, `--shrink-limit`, `--target`, `--backend-mode`,
`--property`, and `--replay-output` flags. Its first concrete property,
`midnight-proof-runner-replay-schema`, compiles official-direct
fake-runner paths for static readiness, untrusted pure-hash replay,
verified pure-hash success, verified scalar read-only ledger success,
verified qualified group-leaf read-only ledger success,
verified fixed-byte constant return success, verified scalar disclosed
ledger-write success, verified exact `Bytes<32>` disclosed ledger-write
success, verified scalar Field disclosed ledger-write success, verified
witness-backed hash-disclosure success, verified Boolean value constant
return success, verified source-level constant-only `Uint<64>` arithmetic
success, verified byte-vector read-only ledger success, verified static
vector read-only ledger success, ledger-vector count-mismatch failure,
scalar ledger
snapshot overflow rejection,
byte-vector ledger snapshot exact-width rejection, and overwide public
input rejection, then asserts the stable
`contract.midnight-proof-runner-replay.json` schema, machine
phase/code/outcome fields, digest fields, command summaries, redaction
policy, top-level selected external contract decision fields for the
stable ledger-v8 / ZKIR 2.1 proof-tool and proof-runner contracts, the
redacted `entryArguments`, artifact-level scalar Field boundary
metadata, redacted `witnessReturns`, and structured `ledgerWrites`
proof-output rows for the scalar, exact byte-vector, scalar Field, and
witness-backed hash-disclosure cases, the redacted `ledgerSnapshots`
replay rows for scalar, byte-vector, and qualified group-leaf ledger
cases, preservation of `sourceName: ACCOUNT-NONCE` and
`groupPath: [ACCOUNT-STATE]` in the proof-runner input contract for the
group-leaf case, the `input-adapter` range failure for
`Uint<64>` overflow, and the `input-adapter` exact-width failure for a
short `Bytes<32>` ledger snapshot. Normal generated replay input rows
for the current replay-schema matrix are now emitted from the lowered
`contract.midnight-abi.json` / `inputAdapterContract` rows before the
backend validates them: entry arguments, ledger snapshots, and witness
callbacks use ABI-selected compact names and sections. Pure-hash
`successful-replay`, `verified-success`, and `overwide-public-input`
now source `passing_secret` from typed generated scenario inputs; the
bulletin-board incomplete and bundle replay rows now source their
`post_message` entry argument, ledger snapshot, witness return, and
`clear_message` bundle snapshot/witness values from typed
`Generated_model.scenario` records. The malformed proof-output,
verifier-output, verifier-reject, and contract-reject harness cases
reuse the generated `verified-success` payload while keeping their
mutated runner behavior harness-owned. The remaining hand-authored replay
payloads are malformed top-level/section replay shape fixtures.
Map-shaped ledger snapshot replay
validation is now covered by focused Midnight backend tests and generated
properties: ABI/proof-boundary rows expose
`mapBoundary.key` / `mapBoundary.value`, replay rows use
`value.mapEntries`, key and value payloads are recursively validated,
duplicate normalized keys fail in `input-adapter`, and raw map payloads
stay redacted. Ledger map lookup circuits now also emit a
`mapLookupEvidence` contract in the direct boundary, proof plan,
input-adapter contract, and proof-runner input contract. That row binds
the selected map name, selected key expression, key/value boundary
domains, and the still-required map-root/snapshot commitment,
membership evidence, non-membership policy, duplicate-key rejection, and
value-domain checks. Backend replay validation now consumes that row for
the simple public selected-key case: the selected key replay value must
be materialized in `entryArguments`, must fingerprint under the
selected-key boundary, and must match a key in the named
`ledgerSnapshots` map before proof-runner invocation. The replay
artifact records this as a redacted `mapLookupEvidence` input row and
does not echo either the selected key or supplied map keys. For valid
map snapshots, that row now also carries an adapter-side deterministic
SHA-256 snapshot commitment over a domain-separated preimage containing
the map name and sorted normalized `key_fingerprint => value_fingerprint`
entries, plus algorithm and entry-count metadata. The proof boundary now
names the matching redacted `mapSnapshotCommitment` contract as a
`Bytes<32>` / `[1, 31]` public proof input, and the IrSource candidate
allocates those derived commitment slots. For a matched selected entry,
replay validation also records a redacted
`selectedEntryCommitmentMaterialDigest` over a domain-separated selected
`key_fingerprint => value_fingerprint` preimage, with algorithm
`sha256-adapter-selected-entry-material-v1`. Valid replay now also
materializes that selected-entry commitment as a redacted
`derivedProofInputs` row with binding kind
`map-lookup-selected-entry-commitment-proof-input`; missing membership or
an invalid selected value does not materialize that row. Valid map
replay also materializes the matched selected value as a redacted
adapter-derived `derivedProofInputs` row with binding kind
`map-lookup-selected-value-proof-input`, selected-value field-width
metadata, and redacted semantic digest metadata. Valid map snapshots now
also materialize a redacted snapshot-root
`derivedProofInputs` row with binding kind
`map-lookup-snapshot-commitment-proof-input`; malformed map snapshots and
duplicate keys do not. The proof boundary now names a redacted
`selectedEntryCommitment` contract as a `Bytes<32>` `[1, 31]` public
proof input. The IrSource candidate allocates that selected-entry
commitment, emits a `persistent_hash` plus chunk equality checks over
the selected key and selected value proof inputs, folds those equality
bits, and emits the official v2 `assert` instruction against the folded
condition. It records that the replay adapter materializes the redacted
selected-entry row only when membership matches, and records the
snapshot commitment as the bound snapshot-root proof input. It also records
`duplicateKeyPolicyBound: true` with the
`replay-adapter-rejects-duplicate-normalized-map-keys-v1` policy, making
duplicate-key rejection an explicit adapter-bound fail-closed proof
boundary rule rather than a missing IrSource blocker. The boundary,
ABI, replay report, and IrSource evidence rows now also name the
`membershipProof` and `selectedValueMembershipBinding` contracts
explicitly: membership proof is required and now materialized as a
redacted adapter-derived proof-witness row when the snapshot-root and
selected-entry commitments are both available; missing root or
selected-entry material records the corresponding unavailable status.
Selected-value membership witness materialization is now present for the
clean matched case, but semantic binding remains blocked as
`blocked-official-selected-value-membership-binding-constraints-not-lowered`.
Replay validation now also treats the ABI-side map proof contract
objects as required adapter contracts: missing or non-object
`mapSnapshotCommitment`, `selectedEntryCommitment`, `membershipProof`,
or `selectedValueMembershipBinding` fields fail closed in
`input-adapter` with stable
`official-proof-runner-replay-map-lookup-*-contract-missing` codes.
Those proof contracts are now content-checked as well: snapshot-root,
selected-entry, membership-proof, and selected-value-membership objects
must carry the expected binding kinds, sources, Compact types, field
widths, digest algorithms, visibility, redaction flags, and blocked
statuses. Malformed contract content fails closed with stable
`official-proof-runner-replay-map-lookup-*-contract-malformed` codes,
is treated as unavailable when redacted replay summaries and derived
proof-input rows are built, and is not trusted just because it is
object-shaped.
The redacted replay row records missing or malformed contract status
without echoing selected keys, map keys, map values, or malformed ABI
payloads.
The generated invalid-profile harness now covers the same ABI contract
surface as a first-class `map-abi-contract` family. It generates the
full four-field by three-shape matrix (missing field, malformed
non-object field, and malformed nested field), preserves both the
selected field and shape through
shrinking, and writes replay JSON containing only the mutation recipe,
model IDs, expected phase/code/status, and SHA-256 replay-input digests.
Replay execution rebuilds the valid map snapshot locally, mutates the
trusted ABI contract, and re-runs
`official_replay_input_validation_json` to prove the failure reproduces
without exposing raw map keys, values, or malformed ABI payload strings.
The generated invalid-profile harness now also carries
`map-lookup-fail-closed` replay payloads for missing selected-key
membership, omitted selected-key rows, missing selected-key boundaries,
missing map boundaries, missing map snapshot rows, duplicate normalized
map keys, missing and semantically mismatched selected-value boundary
contracts, and a selected map entry whose value uses the wrong replay
payload domain.
The missing-selected-key case
reconstructs a full `LEDGER-MAP-LOOKUP.lookup_balance` replay with
distinct selected and ledger map keys, expects
`official-proof-runner-replay-map-lookup-key-not-found` in
`input-adapter`, and asserts the replay report keeps
`membershipMatched: false`, computed snapshot commitment metadata,
absent selected-entry material, blocked membership/selected-value
membership statuses, redacted key material, and no proof-runner
invocation. The omitted selected-key row case keeps a valid map
snapshot but removes `entryArguments/account_key`, expects
`official-proof-runner-replay-map-lookup-selected-key-not-found` plus
the selected-key-not-materialized failure, records
`selectedKeyValuePresent: false` /
`blockedBySelectedKeyValidation: true`, and still proves raw key
material stays redacted. The missing-snapshot case omits the
`ledgerSnapshots`
`balances` row, expects
`official-proof-runner-replay-map-lookup-snapshot-not-found`, keeps the
selected public key row redacted/digest-only, and proves no snapshot,
selected-entry, or selected-value derived proof inputs are materialized.
The duplicate-normalized-key case emits two ABI-derived
`value.mapEntries` rows with the same normalized map key, expects
`official-proof-runner-replay-duplicate-map-key:input-adapter:ledgerSnapshots:balances`,
and proves no snapshot, selected-entry, or selected-value derived proof
inputs are materialized.
The missing-selected-value-boundary and selected-value-boundary-mismatch
cases keep a valid selected key and ledger snapshot, require
`membershipMatched: true` / `selectedValuePresent: true`, then remove
`mapLookupEvidence.balances.selectedValueBoundary` or make its semantic
boundary fingerprint disagree with `mapBoundary.value`. They fail at
`input-adapter:mapLookupEvidence:balances.selectedValue` with
`official-proof-runner-replay-map-lookup-selected-value-boundary-missing`
or
`official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch`,
record `selectedValueBoundaryStatus` as
`blocked-selected-value-boundary-missing` or
`blocked-selected-value-boundary-mismatch`, keep the snapshot commitment
proof input materialized, and prove no selected-entry commitment or
selected-value derived proof input is materialized.
The selected-value wrong-domain case keeps the selected public key and
ledger snapshot rows present but emits the selected `mapEntries[0].value`
as bytes where the ABI `mapBoundary.value` requires an integer. It
expects `official-proof-runner-replay-missing-integer` at
`input-adapter:ledgerSnapshots:balances.value1`, records
`blockedByMapValidation: true`, and proves no snapshot commitment,
selected-entry commitment, selected-value, membership, or
selected-value-membership derived proof rows are materialized.
The selected-entry material mismatch case keeps the selected public key,
ledger snapshot, map membership, and selected-value boundary valid, but
also injects a replay-supplied `derivedProofInputs` selected-entry
material digest that disagrees with the adapter-derived selected-entry
material. It expects
`official-proof-runner-replay-map-lookup-selected-entry-material-mismatch`
at `input-adapter:derivedProofInputs:balances.selectedEntryCommitment`,
keeps the generic proof-semantic spoof rejection for top-level
`derivedProofInputs`, records `proofSemanticSpoofed: true`, leaves
`readOnlyLookupEvidenceComplete: false`, and does not echo the supplied
mismatched digest or raw selected key/value payloads.
Generated map ABI, proof-spoof, and fail-closed replay files now also
digest-bind the `ledger-map-lookup` Midnight ABI plus the official-direct
`mapLookupEvidenceLowering` evidence text.
These digests are still replay-derived or selected-entry evidence, not
the final Midnight map root. This is not yet a generated official-direct
map scenario because CABOL cannot honestly emit official map lookup
proof artifacts until in-circuit membership/non-membership lowering and
selected-value membership binding exist in the official
IrSource/proof artifact contract.
Invalid scenario replay metadata is now ABI-boundary typed: overwide and
duplicate entry, ledger, witness, and map scenarios store their ABI
fixture plus the selected entry or callback boundary. The
`generated-model-invalid-replays` path resolves that descriptor against
`inputAdapterContract` before validating supplied payloads, so renamed
or missing adapter rows fail the replay assertion instead of being
hidden behind hard-coded source-name conventions. The replay guard now
uses production `Input_adapter` row projection helpers and checks the
payloads themselves against those ABI rows for byte/scalar domain,
exact/max byte length, witness redaction, unsigned minima,
`mapBoundary` key/value shape, duplicate boundary names, and duplicate
map keys.
The generated-property framework now also has its first source-free typed
model layer in `test/property/generated_model.ml`: targets, backend
modes, divisions, sections, declarations, expressions, statements, entry
points, scenarios, and expected outcomes carry stable model IDs, source
spelling, canonical PIC/USAGE intent, semantic domain, privacy role,
boundary phase, scenario ABI-boundary descriptors, and expected failures.
The `generated-model-skeleton` property constructs a Cardano scalar model,
a Midnight pure-hash model, a Midnight scalar disclosed ledger-write
model, a Midnight exact byte-vector disclosed ledger-write model,
Midnight scalar Field disclosed ledger-write model, a Midnight scalar
Field `FUNCTION IDENTITY` assignment-return model, a Midnight scalar
Boolean `FUNCTION IDENTITY` assignment-return model, Midnight scalar,
byte-vector, and static vector read-only ledger models, a Midnight
fixed-byte constant
return model, a Midnight source-level fixed-byte `STRING ... DELIMITED
BY SIZE` concat model, a Midnight source-level exact-byte `LENGTH OF`
model, a Midnight source-level fixed-byte `SLICE-BYTES` model, a
Midnight source-level fixed-byte indexed-read model, a
three Midnight source-level fixed-byte `INSPECT ... REPLACING`
mode models, a
Midnight Boolean value constant return model, a Midnight scalar Field
constant return model, a Midnight witness-backed
hash-disclosure model, a Midnight source-level
constant-only `Uint<64>` arithmetic model, a Midnight two-entry privacy
bulletin-board model, a rejected `PLUTUS-UPLC-V3` model, and an overwide
`PIC X(64)` boundary scenario without rendering CABOL source.
The generated model now also has the first canonical invariant gate:
`validate_program` and `validate_scenario` reject malformed model
construction before rendering, including octet-vector-to-field
reinterpretation, field-to-byte reinterpretation, mixed byte/scalar
usage, `PLUTUS-UPLC-V3` modeled as success, invalid-profile nodes without
expected diagnostics, and overwide boundary inputs modeled as success.
This closes PBT-D for the shipped model fields: renderers,
invalid-profile generators, scenario/ABI generators, shrinkers, replay
files, oracles, and source-level `PROPERTY-TESTING SECTION` syntax remain
open.
The first positive renderer layer now exists in
`test/property/generated_renderer.ml`. It validates a positive model
before rendering, emits complete `.cabol` contracts for the Cardano
scalar, Midnight pure-hash, Midnight scalar disclosed ledger-write,
Midnight exact byte-vector disclosed ledger-write, Midnight scalar Field
disclosed ledger-write, Midnight scalar Field `FUNCTION IDENTITY`
assignment-return, Midnight scalar Boolean `FUNCTION IDENTITY`
assignment-return, Midnight scalar, byte-vector, and static vector
read-only ledger,
Midnight fixed-byte constant return, Midnight source-level fixed-byte
`STRING ... DELIMITED BY SIZE` concat return, Midnight source-level
exact-byte `LENGTH OF` return, Midnight source-level fixed-byte
`SLICE-BYTES` return, Midnight source-level fixed-byte indexed-read
return, Midnight source-level fixed-byte `INSPECT ... REPLACING`
ALL/FIRST/LEADING returns, Midnight Boolean value constant return, Midnight
scalar Field constant return, Midnight exact byte-vector
and `Uint<64>` identity returns,
Midnight source-level constant-only `Uint<64>` arithmetic return,
Midnight source-level guard-pinned public `Uint<64> + 1` /
`Uint<64> - 1` / `IDX + 2` / `2 + IDX` / `IDX - 2` returns,
Midnight witness-backed hash-disclosure, and Midnight two-entry privacy
bulletin-board models, uses the v1 Midnight
hash/identity/disclosure, condition-name guard/reject branches,
`LEDGER-STORAGE`, initialized `WORKING-STORAGE`, `WITNESS-STORAGE`,
explicit witness `CALL ... RETURNING`, and read-only/local
`GOBACK RETURNING` forms, and the `generated-model-positive-renderers`
property parses the rendered source through the real parser while
checking the parsed compiler target and lowered Midnight intent. The
same generated-property executable now also has a typed Cardano
source-syntax seed layer: `generated-source-syntax-models` renders
model-owned cases for `ASSERT OUTPUT ... FROM ... REPLACING ... BY ...`,
selected reference-input `CONTAINING ASSET` filters, theorem
arithmetic/grouping, `MAP-OF` lookup plus `PERFORM VARYING ... IN`
iteration, and `EVALUATE MATCHING WHEN CONSTR ... WHEN OTHER`, then
parses, validates, and asserts the expected AST constructors. A
2026-07-19 follow-up adds one valid regression seed and one
parser-negative seed for each of those five families, so the property now
checks 15 typed source-syntax cases while preserving machine diagnostic
expectations for invalid expansions. This is a parser/validator seed
layer only; shrink/replay oracles for those Cardano syntax families
remain future PBT work. The
generated replay-schema property now
also compiles the scalar disclosed-write success, exact byte-vector
disclosed-write success, scalar Field disclosed-write success, and the
byte-vector read-only ledger success, static vector read-only ledger
success, ledger-vector count-mismatch, and exact-width failure scenarios,
the scalar Field identity success plus over-modulus and wrong-domain
replay-validation scenarios, the scalar Boolean identity true/false
success and wrong-domain replay-validation scenarios, the exact
`Bytes<32>` identity success scenario, the exact `Bytes<5>` identity
success scenario, the `Uint<64>` identity success scenario, plus the
witness-backed hash-disclosure success scenario and the zero-input
Boolean value constant return success scenario, plus the zero-input
scalar Field constant return success scenario, plus the zero-input
source-level constant-only `Uint<64>` arithmetic success scenario, plus
the source-level guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`,
`IDX + 2`, `2 + IDX`, and `IDX - 2` success scenarios,
from generated models rather than hand-written source strings. The incomplete replay-coverage
bulletin-board scenario now also compiles the generated two-entry
`PRIVACY-BULLETIN-BOARD` source while keeping the deliberate
single-`post_message` replay input, and the complete bulletin-board
bundle scenario compiles the same generated source while expanding and
verifying both `post_message` and `clear_message` replay members.
Field identity replay payloads are now typed generated scenario values:
success and over-modulus use `Scenario_field_integer_text`, while the
wrong-domain case deliberately uses a byte-vector model value and expects
`official-proof-runner-replay-missing-integer`. Boolean identity replay
payloads are now `Scenario_boolean` true/false values, with an integer
wrong-domain model value for the
`official-proof-runner-replay-missing-boolean` failure.
This closes the first
PBT-E renderer slice plus the first PBT-G scalar/exact byte/scalar Field
disclosed-write, scalar/byte-vector ledger-read, exact byte-vector,
`Uint<64>`, scalar Field, and Boolean identity assignment-return,
fixed-byte constant, Boolean value constant, scalar Field constant,
source-level constant-only
`Uint<64>` arithmetic, guard-pinned public `Uint<64> + 1` /
`Uint<64> - 1` / `IDX + 2` / `2 + IDX` / `IDX - 2`,
and witness-backed hash-disclosure broadening
cases. PBT-G.2 generated
invalid replay now
persists and roundtrips machine diagnostics for both source and current
non-source invalid locations: parser/frontend-validation/Midnight-lowerer
source spans, including generated duplicate `ENTRY-POINT` `TARGET015` and
duplicate `ENTRY-POINT ... USING` `TARGET017`, ABI-boundary
adapter/proof-setup failures, map proof ABI contract
failures, replay-supplied map proof-semantic spoofing
(`derivedProofInputs`, `mapLookupEvidence`, `membershipProof`, and
`selectedValueMembershipBinding`), missing-selected-key membership,
omitted selected-key row, missing selected-key boundary, missing map
boundary, missing-snapshot, duplicate-normalized-key,
missing-selected-value-boundary, selected-value-boundary-mismatch,
selected-value-wrong-domain, and selected-entry-material-mismatch
map lookup fail-closed
evidence, and malformed
direct-emitter artifact failures.
The generated map ABI matrix now covers missing, non-object,
and nested-malformed proof-contract shapes for all four required map
proof contract objects. Replay files record stable phase, layer, code,
location kind/location, source construct, and source-construct-presence
fields, regenerate those rows during replay, compare them exactly,
require at least one observed diagnostic, and mark
`humanMessageAsserted: false` under the stable `diagnosticRoundtrip`
schema. The new `generated-model-invalid-replay-determinism` property
now runs that invalid replay generation twice for the same seed/count
and compares the generated replay filenames and JSON bytes exactly,
covering deterministic artifact output for source, ABI-boundary,
map-proof, map-lookup fail-closed, and direct-emitter invalid replay
files. The generated proof-runner replay-schema property now also
checks proof-runner `machineDiagnostics` rows by stable phase, code,
redaction status, section/name location metadata, artifact location, and
contract/status/outcome for every one of its seventy-eight scenarios. It
distinguishes zero-diagnostic verified successes, the two untrusted
verification diagnostics for an unpinned runner, input-adapter
validation failures including generated exact byte-vector short-input and
`Uint<64>` negative/overflow identity replay rows, proof-setup validation
for a generated short witness return, source-level fixed-byte
`STRING ... DELIMITED BY SIZE` / `bytes-concat` success, zero-input
local constant fixed-byte `STRING ... DELIMITED BY SIZE` success,
source-level
exact `OCTET-VECTOR LENGTH 32` `LENGTH OF` / `length-property` success,
source-level static `Vector<Bytes<32>>` membership,
`Vector<Uint<64>>` membership, `Vector<Bytes<32>>` indexed-read, and
`Vector<Uint<64>>` indexed-read / `index-access-output` successes,
source-level fixed-byte `SLICE-BYTES` / `slice-output` success,
source-level fixed-byte `INSPECT ... TALLYING` success,
source-level guard-pinned public `Uint<64> + 1` / `Uint<64> - 1` /
`IDX + 2` / `2 + IDX` / `IDX - 2` success,
source-level fixed-byte indexed-read / `index-access-output` success,
source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING
successes,
straight-line runtime delimiter `STRING` / `UNSTRING` successes,
bounded straight-line runtime `STRING ... WITH POINTER` /
`UNSTRING ... WITH POINTER` successes,
generated pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion
successes,
proof-output and verification schema failures,
verifier rejection, observed contract rejection, and incomplete
proof-circuit replay coverage; the manifest and proof-index
`officialDirectProofRunnerMachine.machineDiagnostics` projections must
match the replay artifact rows exactly. The generated property harness
now also owns ABI-derived map-boundary component failures as typed
generated scenarios: wrong-domain, short-byte, bad-range, and duplicate-key
mutations for the current `BYTESTRING`, `INTEGER`, and `DATA`
`mapBoundary` families carry `input-adapter` expected outcomes, render
through `scenario_value_replay_json` as `value.mapEntries`, and only then
feed the ABI adapter validation path. This keeps map-boundary negative
coverage model/replay-owned without promoting map lookup proof semantics.
The harness also includes `midnight-direct-comparison-machine-schema`, which
cycles a generated disclosed-ledger-write proof circuit through missing
managed proof reference, managed `.zkir` byte mismatch, and copied byte
match cases. It pins direct-comparison `phase: "comparison"` rows,
stable `MIDNIGHT-COMPARISON-*` codes, redaction/location fields,
manifest `directZkirComparisonStatus.machineDiagnostics` projection,
and release-ineligible provenance for controlled or unaudited managed
references.
The Makefile now exposes the first PBT-M command surface. `make
test-property` runs the corpus property executable plus the generated
harness fast profile; `make test-property-pluc` is the explicit
`pluc`-required Cardano structural profile; `make test-property-midnight`
generates retained proof-runner, direct-comparison, and invalid replay
directories under `_build/property-replays`, reloads their replay-file
modes, and validates the retained directories through production
`cabol replay`; and `make test-property-long` runs high-count local
profiles plus replay determinism checks. The retained Midnight target
cleans its replay subdirectories before generation, so stale JSON cannot
change replay counts. CI workflow grouping remains open.
Broader positive shapes, scenario/ABI generation, shrinkers, oracles, and
source-level `PROPERTY-TESTING SECTION` syntax remain open.
The latest lode clarification turns those choices into normalized
compiler records: `PERSISTENT-HASH` is a pure intrinsic expression,
`OCTET-VECTOR LENGTH N` is exact byte-vector metadata, `ZK-FIELD-ELEMENT`
is scalar-field metadata, `MOVE source TO target WITH DISCLOSURE` and
`DISCLOSE source TO target` become the same source-to-ledger disclosure
node, and `DISCLOSE target FROM source` stays invalid. Property
counterexamples must preserve those records through shrinking; for
example, a 100-byte value supplied to a `PIC X(64)` entry argument may
shrink only to the shortest still-overwide adapter input, not to a
64-byte truncated success and not to `EXPECT REJECTS`.
`PROPERTY_TESTING_DESIGN.md` names the planned regression properties for
these review decisions: intrinsic hash expressions, byte-vector domain
preservation, disclosure-direction preservation, and overwide-input
classification as local ZK circuit generation errors with phase
`input-adapter` or `proof-setup`.
The 2026-06-25 wording also makes the `PIC` policy explicit: CABOL keeps
`PIC` / `USAGE` as the canonical source record, but octet-vector and
field-element sugar fill in different records. `OCTET-VECTOR LENGTH N`
is exact byte storage (`PIC X(N) USAGE IS OCTET-VECTOR`);
`ZK-FIELD-ELEMENT` is scalar field storage
(`PIC 9(78) USAGE IS COMPUTATIONAL-X`). A 100-byte ASCII scenario value
supplied to `PASSING-MESSAGE PIC X(64)` remains the original overwide
adapter input and must report a local size diagnostic before proof
construction, not a truncated success and not an on-chain rejection.
For non-ASCII source text, the check is against the lowered encoded byte
width; character count may be useful local context, but it is not the
adapter's acceptance rule.
The short conformance matrix is the current policy for positive examples
and generated properties. The right-hand column may appear in negative
fixtures only, where the expected result is a parser, target, type, or
local `input-adapter` / `proof-setup` diagnostic:

| Concern | Positive source | Rejected or negative-profile source |
| --- | --- | --- |
| compiler target | `COMPILER-TARGET. CARDANO-UPLC-V3.` or `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` | missing target, unknown target, or aliases such as `PLUTUS-UPLC-V3` |
| deterministic Midnight hash | `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` | `CALL "PERSISTENT-HASH" ... RETURNING ...` |
| witness fetch | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | implicit-output `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` |
| byte-vector hash preimage | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | treating the value as `PIC 9(78) USAGE IS COMPUTATIONAL-X` without an explicit conversion |
| scalar field element | `ZK-FIELD-ELEMENT`, `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | combining scalar usage with `OCTET-VECTOR LENGTH N` |
| ledger disclosure | `MOVE source TO target WITH DISCLOSURE`; alias `DISCLOSE source TO target` | `DISCLOSE target FROM source` |
| overwide boundary input | local ZK circuit generation diagnostic such as `MIDNIGHT-SIZE-001`; entry arguments and ledger snapshots use `input-adapter`, witness returns use `proof-setup` | silent truncation, `EXPECT REJECTS`, or on-chain rejection |
| duplicate boundary input | one supplied value per normalized entry-point argument, ledger snapshot field, and `MAP-OF` key | `MIDNIGHT-INPUT-004`; no first-wins or last-wins adapter behavior |

`cabol compile` for `MIDNIGHT-ZKIR-V1` now writes
`contract.midnight-artifacts.json` next to `contract.midnight-ir.json`,
`contract.midnight-abi.json`,
`contract.compact`, `contract.direct-zkir-plan.json`,
`contract.direct-zkir-boundary.json`,
`contract.direct-zkir-draft.json`,
`contract.direct-zkir-wire-program.json`,
`contract.direct-zkir-encoder-input.json`,
`contract.direct-zkir-official-emitter.json`,
`contract.direct-zkir-official-emitter.map.json`,
`contract.direct-zkir-official-text.json`,
official text candidate sidecars under
`direct-zkir/official-text/<circuit>.zkir.candidate` plus map sidecars
under `direct-zkir/official-text/<circuit>.zkir.candidate.map.json`,
`contract.direct-zkir-raw-preview.json`,
raw-preview sidecars under
`direct-zkir/raw-preview/<circuit>.zkir.preview` plus line-map sidecars
under `direct-zkir/raw-preview/<circuit>.zkir.preview.map.json` and
structured program sidecars under
`direct-zkir/raw-preview/<circuit>.zkir.preview.program.json`,
`contract.direct-zkir-raw-encoder.json`,
raw-encoder sidecars under
`direct-zkir/raw-encoder/<circuit>.zkir.encoder.json`,
`contract.direct-zkir-raw-text.json`,
raw-text candidate sidecars under
`direct-zkir/raw-text/<circuit>.zkir.candidate` plus line-map sidecars
under `direct-zkir/raw-text/<circuit>.zkir.candidate.map.json`,
`contract.direct-zkir-raw-artifact.json`,
raw-artifact sidecars under
`direct-zkir/raw-artifact/<circuit>.zkir.experimental` plus line-map
sidecars under
`direct-zkir/raw-artifact/<circuit>.zkir.experimental.map.json`,
`contract.direct-zkir-comparison.json`, and
`contract.proof-artifacts.json`, and
`diagnostics.json`; the proof artifact index records the compact
proof-runner view of `proofCircuits`, `proofPlan`,
`directZkirBoundaryArtifact`, embedded `directZkirBoundary`,
`officialDirectEmitterArtifact`, `officialDirectEmitterMapArtifact`,
`officialDirectEmitter`, `proofArtifactStatus`, generated artifacts, and
toolchain status, while the manifest records fixed
artifact filenames, top-level ABI identity fields
(`abiVersion: cabol-midnight-abi-v1`, `abiSchemaVersion: 3`), the
current backend mode (`compact-managed-zkir`), the current direct backend
mode (`experimental-direct-handoff`), non-official direct-output flags
(`officialZkir: false`, `rawZkirEmitted: false`,
`directEmitterAvailable: false`), aggregate `proofSurface` /
`proofSurfaceSummary` fields, `backendModeStatus`,
`effectiveBackendMode`, a versioned `backendModePolicy` object, and an
`backendModeConsistency` object with `consistent`,
`contradictions`, selected/effective mode, `officialZkir`,
`rawZkirEmitted`, `directEmitterAvailable`, and direct-handoff-stage
fields so build tools can reject contradictory mode claims from the
manifest or proof index without scraping sidecars. The manifest also
includes an `officialDirectEmitter` summary. The official emitter
summary points to `contract.direct-zkir-official-emitter.json` and its
source-reference sidecar
`contract.direct-zkir-official-emitter.map.json`; these artifacts are a
typed model and validation/source-map surface only. The sidecar
preserves typed circuit, wire, instruction, expression, and
source-instruction reference rows with future `.zkir` line placeholders.
The typed model and summary also embed an
`officialEmitterValidation` object for the
`official-emitter-validation` phase, with `typedModelValid`,
`officialScopeReady`, `officialTextEmissionImplemented: false`,
`readyForOfficialTextEmission: false`, issue counts, issue reasons, and
per-circuit validation rows. Direct malformed-row tests now feed
synthetic encoder-input JSON into the official-emitter model and verify
that duplicate wire IDs, duplicate instruction IDs, duplicate output
wires, unresolved instruction and boundary wires, known instruction-input
wires used before they are bound, unknown source kinds, unknown roles,
unknown opcodes, missing payloads, missing `sourceInstructionRef` rows,
and private witness return wires all block with
`blocked-by-malformed-typed-model` before any future official `.zkir`
text can be written. The input-binding check treats public inputs,
public arguments, constants, ledger/ledger-read inputs, linkage values,
witness values, and CABOL working-storage value wires as initially bound;
expression wires and ledger-write output wires must be produced by an
earlier instruction in deterministic instruction order.
Each typed instruction also carries `payloadKind`,
`typedPayloadReady`, `typedPayloadValidation`, and an
`officialEmitterPayload` object with a payload digest and the normalized
encoder payload needed by a future official serializer. Payload
validation records required and missing fields for the supported
payload kinds; missing opcode-specific fields block as
`official-payload-field-missing`. Pure public hash-commitment rows now
validate `reference`, `persistent-hash`, `assign`, and `return` payloads
as typed and digest-stable while still reporting the official text
format as unimplemented.
`contract.direct-zkir-official-text.json` is now the validator-gated
official-text candidate artifact. It builds an explicit deterministic
`cabol-official-direct-zkir-text-ast` from the typed emitter model before
rendering candidate text, so the candidate path is no longer a direct
pretty-print of JSON handoff rows. The AST records stable wire order,
stable instruction order, normalized payload kinds, payload digests, and
source-instruction references. It emits deterministic
`direct-zkir/official-text/<circuit>.zkir.candidate` sidecars only for
deterministic-boundary circuits that pass typed-model validation, typed
payload validation, and the current official-text opcode subset. The
pure hash `commit` fixture reaches `official-text-candidate-ready` and
writes a candidate text sidecar plus a source-reference map sidecar that
records AST indexes and the source AST digest. The top-level JSON,
manifest summary, proof-index summary, and LSP preview expose
`officialTextAstBuiltCount` / `officialTextAstCircuits`. They also carry
an `officialSerializerContract` /
`officialSerializerContractStatus` surface that records the current
target contract as `blocked-official-zkir-format-unimplemented`, keeps
`candidateIsOfficialZkir: false`, `officialGrammarPinned: false`, and
`officialSerializerImplemented: false`, lists the supported candidate
opcodes, and names the remaining serializer blockers. This remains a
staging artifact: the top-level JSON, text sidecars, map sidecars,
manifest summary, and proof-index summary keep `officialZkir: false`,
`rawZkirEmitted: false`, and `officialFormatFinalized: false`.
The manifest and proof artifact index also carry
`officialDirectProofArtifacts`, a separate official-direct lifecycle
surface for the future proof family under `direct-zkir/official/`.
It records planned per-circuit `textZkir`, `binaryZkir`, `proverKey`,
`verifierKey`, and `sourceMap` paths such as
`direct-zkir/official/commit.zkir`,
`direct-zkir/official/commit.bzkir`,
`direct-zkir/official/commit.prover`,
`direct-zkir/official/commit.verifier`, and
`direct-zkir/official/commit.zkir.map.json`. The lifecycle status is
`not-requested` for non-official backend modes and
`blocked-before-artifact-generation` for fail-closed
`official-direct-zkir`; all planned artifacts remain absent with
`generationStatus: not-generated`. Current official-direct text, map,
binary, prover-key, and verifier-key outputs are confined to
`direct-zkir/official/`; CABOL still does not mirror them into the
Compact-managed `zkir/` and `keys/` directories or claim official
success until proof-runner replay and verifier checks are complete. If
stale or user-created files already exist under
`direct-zkir/official/`, the lifecycle status becomes
`stale-official-artifacts-present`; the files are listed in
`staleArtifacts`, the per-file rows keep `trustedForCurrentCompile:
false`, and the planned artifact row is marked `stale: true` instead of
being treated as an official output of the current compile.
The lifecycle now also exposes an `officialProofToolContract` object for
the future official proof tool/library integration. It records
`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL`, optional
`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_VERSION_ARG`, command availability,
version-probe policy, invocation status, required inputs/outputs,
artifact suffixes, optional proof-tool contract pin source
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_CONTRACT_PIN`), pin validation
status, verification source, provided/pinned contract metadata, and
blockers. Embedding callers can pass an explicit
`official_proof_tool_config` so tests and future integrations can model
configured, missing, unconfigured, unpinned, invalid-pinned, or
verified-pinned tools without mutating process environment. An invalid
proof-tool pin fails closed before version probing or command
invocation. A configured proof tool without a verified official pin may
still be invoked for evidence, but any generated `.bzkir`, prover-key,
or verifier-key rows are marked `generated-current-untrusted`,
`trustedForCurrentCompile: false`, and
`delegatedProofArtifactsTrusted: false`; they cannot feed the
proof-runner or promote `officialZkir`.
MZK-D is now decided and encoded as
`officialDirectGenerationDecision` in backend policy, readiness,
`officialDirectProofArtifacts`, and `officialProofToolContract`. The
selected path is hybrid: CABOL owns official textual `.zkir`
serialization only after the official grammar or serializer contract is
pinned, while binary `.bzkir`, prover-key, and verifier-key generation
are delegated to an official Midnight tool or library implementing the
same versioned contract. Compact-managed output remains the
production-like reference/fallback only; it cannot make
`official-direct-zkir` successful or set `officialZkir: true`.
MZK-E is also closed. Embedding callers can attach a controlled fake
official proof-tool lifecycle to `official_proof_tool_config`; this
simulates version probing, invocation, and delegated output validation
without running the configured command and without writing
`direct-zkir/official/*` artifacts. Manifests and proof indexes now carry
`fakeProofToolLifecycleConfigured`,
`fakeProofToolArtifactValidationStatus`, and a nested
`fakeProofToolLifecycle` report for fake cases. The fake lifecycle
classifies version probe success/failure, incompatible versions,
invocation nonzero exit, missing output, empty `.bzkir`, empty prover
key, empty verifier key, and stale output under
`official-proof-artifact-lifecycle`. Even a complete fake lifecycle
remains untrusted: `officialZkir` and `rawZkirEmitted` stay false, and
the fake harness writes no official artifact files.
MZK-F is in progress but not closed. The serializer contract records
public evidence from the `midnightntwrk/midnight-ledger` `zkir` crate:
`midnight-zkir` 2.1.0 exposes an `IrSource` JSON loader for version
2.0/2.1 input, tagged binary serialization for `.bzkir`, and `zkir`
CLI subcommands `mock-compile`, `mock-compile-many`, `compile`, and
`compile-many`. A 2026-07-03 external ref check observed that
`ledger-8` still points at
`b3551952593f44e82308ca4802bfb849453ea199`, `main` points at
`730dba0875e75bb317e3ac81200326ef634249be`, and a newer public
`zkir-2.2.0` tag exists at
`b49ab46392ba1ad2d1b9625cde293c17747e9b67`; CABOL has not retargeted
to that tag in this slice, so the verified serializer pin remains the
ledger-8 / v2.1 contract. The selected external contract decision is now
machine-readable as `cabol-midnight-official-external-contract-decision`
and is emitted through the official text JSON, backend mode policy,
backend readiness, proof-artifact lifecycle, proof-runner contract, proof
index, manifest, and standalone replay artifact. The decision selects
stable `ledger-v8`, `@midnight-ntwrk/ledger-v8` 8.0.3, `midnight-zkir`
2.1.0, `midnight-zkir-ir-json-v2`,
`midnight-zkir-proof-artifact-compile-v1`, and
`midnight-zkir-proof-runner-replay-v1`; it also selects `zkir` as the
serializer/proof-tool binary and `midnight-proof-runner` as the replay
binary. It now also carries a structured `selectedContractEvidence`
array with one row each for the selected ledger package, ZKIR IrSource
serializer, proof-artifact compiler, and proof-runner replay contract.
Those rows repeat the selected authority, URI/ref/digest evidence,
contract identity, binary/tool surface, accepted input suffixes, and
generated output suffixes, while marking public execution evidence as
pending audited real-tool/runner evidence. The ledger package,
serializer, and proof-tool rows are marked `public-source-backed`; the
proof-runner row is deliberately weaker, with
`public-runner-contract-evidence-unavailable`,
`not-release-eligible-without-audited-runner-evidence`, and
`test-harness-only`. Standalone proof-runner replay artifacts now list
the structured selected-evidence fields in
`propertyReplay.stableFields`, and the generated replay-property helper
asserts the four selected evidence rows plus the unavailable-runner
status for every generated replay artifact. CLI summaries and LSP
Midnight previews now also expose navigation paths for
`officialDirectBackendReadiness.externalContractDecision`, its
`selectedContractEvidence` row array, and the proof-runner evidence row,
so editor/summary clients can locate the selected external-contract
evidence without opening raw official text or replay artifacts.
`ledger-v9` / ZKIR 2.2.0 is
recorded only as `observed-not-selected` pre-release evidence. CABOL
mirrors this evidence as
`publicZkirCrate`, `publicZkirCrateVersion`, `publicIrSourceTag`,
`publicInstructionTag`, `publicJsonVersionRange`,
`serializerCliSubcommands`, accepted input extensions `.zkir` /
`.bzkir`, and generated output extensions `.bzkir`, `.prover`, and
`.verifier`. Verified serializer command/library, proof-tool, and
proof-runner pins now have to match the selected source URI, source
repository ref, and content digest before trust; serializer
command/library pins also have to match the selected crate name/version,
IrSource format, instruction-set version, selected binary name, and
command-template binary binding. CABOL now also emits untrusted
`officialIrSourceJsonCandidate` artifacts for the first covered pure
shapes under `direct-zkir/official-text/<circuit>.ir-source-v2.zkir`,
with a
`cabol-official-irsource-json-v2-candidate-map` sidecar recording
field-memory scalarization. The current supported scalarization maps a
public `Bytes<32>` argument to two v2 field inputs with byte widths
`[1, 31]`, emits `constrain_bits`, `declare_pub_input`, and `pi_skip`,
lowers exact byte, Boolean, `Uint<N>`, and native scalar `Field`
constant wires plus typed literal expressions to `load_imm` (`Boolean`,
`Uint<N>`, native scalar `Field`, exact `Bytes<N>`, and padded
`Bytes<N>`), lowers
references and assignment to `copy`, lowers `PERSISTENT-HASH` to the
public `persistent_hash` opcode with `Bytes<N>` alignment atoms, lowers
public scalar equality/comparison to `test_eq` / `less_than`, lowers
boolean unary `NOT` to `not`, lowers Boolean `AND` / `OR` over one-bit
Boolean operands through `cond_select` with `00` / `01` immediates,
lowers the first branch-return shapes to `cond_select` plus `output`,
lowers narrow one-return/one-reject authorization branches to `assert`
plus the surviving return `output`, and lowers ordinary returns to
`output`.
At the `contract.direct-zkir-official-text.json`
layer this remains candidate output only:
`officialIrSourceJsonWriterImplemented: true`,
`officialIrSourceJsonExternalValidationImplemented: false`,
`candidateIsOfficialZkir: false`, `officialZkir: false`, and
`rawZkirEmitted: false`. The official serializer candidate-input
preflight now validates this `IrSource` candidate as a required input:
per circuit it checks the expected `.ir-source-v2.zkir` path, map path,
JSON version, non-empty text, digest match, validation-readiness object,
`num_inputs` / instruction shape, map digest, memory layout, and
instruction mappings. The fake serializer lifecycle and
`officialDirectSerializerToolContract` report these checks as
`candidateInputReadiness`, with stable failures such as
`candidate-input-irsource-digest-mismatch:<circuit>` and
`candidate-input-irsource-map-invalid:<circuit>`. This is still local
preflight for the candidate artifact itself, so
`officialIrSourceJsonExternalValidationImplemented` on
`contract.direct-zkir-official-text.json` remains false. The
`officialDirectSerializerToolContract` layer now has a separate external
validator lifecycle: when an official backend compile has a verified
serializer-command pin, clean candidate preflight, no stale official
artifacts, and a configured available serializer command, CABOL probes
the command version and invokes
`<serializer> mock-compile <candidate-irsource-json>` for each planned
candidate. The manifest and proof index record the nested
`externalIrSourceValidation` report, `externalIrSourceValidationStatus`,
`externalIrSourceValidationCommandStatus`, captured stdout/stderr/exit
codes, per-circuit validation runs, and stable failure codes such as
`official-irsource-validator-version-probe-failed` and
`official-irsource-validator-command-failed`. A successful external
validation now triggers a conservative promotion step for the current
covered subset: CABOL copies the validated
`direct-zkir/official-text/<circuit>.ir-source-v2.zkir` plus map into
`direct-zkir/official/<circuit>.zkir` and
`direct-zkir/official/<circuit>.zkir.map.json` using current-compile
promotion metadata, refuses to overwrite pre-existing official files,
and records `officialTextPromotionStatus: promotion-succeeded`,
`promotedOfficialArtifacts`, byte lengths, file MD5 digests, and
`trustedForCurrentCompile: true` for the promoted text/map rows. When a
configured proof artifact command is also available after promotion,
CABOL now runs the delegated lifecycle exactly once for the compile:
`<tool> compile <official.zkir> <official.zkir.map.json>
<contract.midnight-abi.json> <out.bzkir> <out.prover> <out.verifier>`.
The manifest and proof index record the nested
`externalProofToolLifecycle`, version probe, per-circuit command line,
captured stdout/stderr/exit codes, generated artifact paths, MD5
digests, byte lengths, and proof-tool pin evidence. CABOL records
`generationStatus: generated-current` and `trustedForCurrentCompile:
true` for the `.bzkir`, prover-key, and verifier-key rows only when
every delegated output is present, non-empty, and the configured
proof-tool contract pin validates as official. If outputs are present
but no verified official proof-tool pin exists, the lifecycle reports
`external-proof-artifacts-generated-untrusted`,
`external-artifacts-present-nonempty-untrusted`, and
`official-proof-tool-contract-pin-not-provided` or
`official-proof-tool-contract-pin-unverified`; the generated paths remain
listed for audit, but they are not trusted. Invalid proof-tool pins fail
closed as `proof-tool-contract-pin-invalid` /
`invalid-official-proof-tool-contract-pin` before command invocation.
Verified proof-tool pins also fail closed unless their contract name and
version match the selected stable
`midnight-zkir-proof-artifact-compile-v1` /
`ledger-v8-8.0.3-zkir-2.1.0` decision; official-looking authority,
source, digest, and command fields are not enough to trust an arbitrary
contract name.
Version-probe failures, nonzero generation commands, missing outputs,
empty outputs, and pre-existing stale files all remain fail-closed with
stable `official-proof-tool-*` failure codes. This is now followed by a
proof-runner contract/readiness and opt-in replay layer. Once
text/map/binary/key artifacts are trusted for the current compile, the
manifest and proof index record
`officialDirectProofRunner`: the configured runner command source
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER`), version argument source
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_VERSION_ARG`), optional replay
input source (`CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT` or embedding
configuration), optional proof-runner contract pin
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_PIN`), legacy
runner-contract metadata
(`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERIFIED`,
`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_NAME`,
`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERSION`, and
`CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_AUTHORITY`, now reported
as untrusted compatibility metadata), command discovery status,
version-probe result, optional tool version, artifact readiness, the
`prove-and-verify` invocation contract, replay
validation/invocation/output-validation metadata, and a
`proofRunnerInputContract` derived from the ABI
`inputAdapterContract`. That input contract records circuit rows, entry
argument counts, ledger snapshot counts, required witness-return counts,
required replay input counts, and `runtimeInputValueStatus:
not-supplied-by-compile` when no replay file is present. The status
vocabulary now distinguishes
`blocked-before-proof-artifacts`, `proof-runner-tool-not-configured`,
`proof-runner-tool-missing`, `proof-runner-version-probe-failed`, and
`proof-runner-contract-ready-runtime-inputs-required` when replay inputs
are absent; with a replay file it additionally distinguishes
`proof-runner-replay-input-validation-failed`,
`proof-runner-invocation-failed`,
`proof-runner-output-validation-failed`,
`proof-runner-verifier-rejected`, and
`proof-runner-prove-and-verify-succeeded-untrusted`. A successful replay
without a valid official proof-runner pin remains untrusted even if the
legacy verified flag is set, and records blockers such as
`official-proof-runner-contract-pin-not-provided` or
`official-proof-runner-legacy-verified-flag-untrusted`. Invalid
proof-runner pins fail closed before version probing or runner
invocation with `proof-runner-contract-pin-invalid`. Verified
proof-runner pins also fail closed unless their contract name and version
match the selected stable `midnight-zkir-proof-runner-replay-v1` /
`ledger-v8-8.0.3-zkir-2.1.0` decision. When a valid
official proof-runner pin verifies authority, source URI, digest, command
contract, and `verifiedOfficial`, a successful replay is trusted only for
the replayed circuit. The manifest, proof index, and standalone replay
artifact now also record `replayCoveragePolicy:
all-proof-circuits-require-verified-replay-v1`,
`requiredReplayCircuitNames`, `coveredReplayCircuitNames`,
`missingReplayCircuitNames`, their counts, and
`proofRunnerReplayCoverageStatus`. Coverage membership accepts the same
case-insensitive, hyphen/underscore-normalized circuit aliases as replay
input validation, but the emitted coverage lists use canonical ABI
`compactName` values. If any proof-required circuit lacks verified replay
evidence, CABOL records
`proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage`,
keeps `proofRunnerSuccessTrusted: true` for the selected run, sets
`officialSuccessGateStatus:
blocked-incomplete-proof-circuit-replay-coverage`, and adds
`official-proof-runner-replay-incomplete-proof-circuit-coverage`; the
standalone replay artifact reports machine outcome
`success-trusted-incomplete-replay-coverage` and phase
`replay-coverage`, and still leaves `officialZkir: false`. When replay
coverage is complete, the same valid official proof-runner pin advances to
`proof-runner-prove-and-verify-succeeded-verified` and records
`runnerContractStatus: verified-official-proof-runner-contract` and
`officialSuccessGateStatus: proof-runner-success-trusted`. For the
covered single-circuit pure shapes, the verified replay now promotes final
official-direct success: the compile result drops the unavailable-backend
error, records
`MIDNIGHT-BACKEND-OFFICIAL-DIRECT-ZKIR` as an info diagnostic, and the
manifest/proof index/replay artifact report `backendModeStatus:
selected`, `effectiveBackendMode: official-direct-zkir`,
`officialDirectAvailable: true`, `officialZkir: true`,
`rawZkirEmitted: true`, and `officialSuccessAllowed: true`. Replay input
validation reads `contract.midnight-replay-input.json`-style data,
checks that the replay file parses as a top-level JSON object, checks the
top-level replay format, integer `version: 1`,
target/contract/backend/circuit identity, optional ABI/proof-index digest
strings, required/extra/duplicate entry arguments, ledger snapshots,
required witness returns, exact byte widths, decimal `Uint<N>` range shape
including upper-bound overflow, and boolean shape, and redacts payloads in
manifest reports. Invalid JSON records `topLevelShapeStatus:
replay-top-level-unparseable`; parsed arrays or scalars fail before section
validation with `official-proof-runner-replay-top-level-not-object` and
`topLevelShapeStatus: replay-top-level-not-object`. Missing, non-integer,
or unsupported replay schema
versions fail as
`official-proof-runner-replay-version-mismatch` under
`proof-runner-replay-input-validation-failed`; CABOL does not invoke proof
generation for those inputs. Explicit stale or non-string
`midnightAbiDigest` / `proofArtifactIndexDigest` fields also fail under
`proof-runner-replay-input-validation-failed` with the corresponding
`official-proof-runner-replay-abi-digest-mismatch` or
`official-proof-runner-replay-proof-artifact-digest-mismatch` code and
block before the runner starts; current legacy MD5 and SHA-256 artifact
digests are accepted during the transition. The replay input schema now
also treats
`entryArguments`, `ledgerSnapshots`, and `witnessReturns` as required
top-level arrays rather than absent sections that silently mean empty
rows. Missing or non-array public sections fail before proof generation
with `official-proof-runner-replay-section-missing` or
`official-proof-runner-replay-section-not-array` under `input-adapter`;
malformed `witnessReturns` fails under `proof-setup`. Manifest replay
validation and redacted replay payloads record `sectionShapeStatus` plus
`sectionShapes`, and the standalone replay artifact records the stable
top-level `replayInputTopLevelShapeStatus`,
`replayInputSectionShapeStatus`, and `replayInputSectionShapes` fields for
property replay. Replay row
identity is now section-aware: public entry arguments, ledger snapshots,
and proof-output ledger writes accept only `compactName` / `sourceName`,
while witness returns may also use `callbackCompactName` /
`callbackSourceName`. Unnamed rows, non-string or empty identity fields,
callback identity fields in non-witness sections, and conflicting
aliases fail with stable `official-proof-runner-replay-row-*` or
`official-proof-runner-output-row-*` codes instead of disappearing from
the required/extra/duplicate matching pass. Replay and proof-output
scalar payload fields are also strictly typed: `bytesHex` and `integer`
must be JSON strings, not JSON numbers or other scalar forms. Non-string
payload fields fail with stable `*-bytes-hex-not-string` or
`*-integer-not-string` machine codes in the section's phase. `valueRef`
is witness-only and exclusive with inline payloads: public
`entryArguments`, `ledgerSnapshots`, and proof-output `ledgerWrites`
reject any `valueRef` field, even if it is empty or not a string, while
witness returns accept only a non-empty string `valueRef` without an
inline `value`. Malformed witness references fail with stable
`official-proof-runner-replay-value-ref-*` codes. CABOL writes a
provisional `contract.proof-artifacts.json` before invoking the runner
so the configured command receives the documented artifact-index input,
then overwrites the final manifest/index with the completed replay
evidence. CABOL also writes the standalone replay artifact
`contract.midnight-proof-runner-replay.json` for every compile. The
manifest and proof index expose `officialDirectProofRunnerReplayArtifact`
and its file status, while the artifact itself records the runner status,
version-probe status, tool version, replay input path, redacted replay
input validation summary, proof/verification output status, a stable v1
`schemaContract`, top-level `machineStatus` phase/code/outcome,
source-artifact statuses, ABI/provisional-proof-index/replay-input/proof
output digests, command stdout/stderr byte-length summaries,
`propertyReplay` assertion fields, deterministic runner inputs,
redaction policy, and an `officialDirectProofRunner` object whose
captured command stdout/stderr fields are recursively replaced with
length/digest redaction metadata. The command summaries are stable v1
rows for captured and skipped commands: they record command kind,
plan/result presence, executed state, status, command presence, command
byte length/digest, exit code, stdout/stderr byte lengths and md5
digests, digest algorithms, and an explicit `summaryRedaction` policy.
Raw command strings and path-derived digest/length evidence remain
artifact-local evidence, not
property-stable replay fields; generated replay-schema properties assert
the top-level replay shape, version-probe fields, and both executed and
skipped proof-runner invocation fields. The deterministic generated replay
cycle now includes invalid JSON, non-object top-level replay JSON, and a
missing required `entryArguments` section; remaining generated replay
work is broader scenario coverage and the final public runner format. The
standalone replay artifact now also records the trusted official proof
artifact family used by the runner: `.bzkir`, prover-key, and
verifier-key status/digest rows appear under both source artifact
statuses and artifact digests, and a `digestBinding` block records the
trusted artifact count, trusted digest count, replay-input digest,
proof-output digest, verification-output digest, digest algorithm, and
binding scope. The replay artifact's stable file-status and binding
surface now uses SHA-256 for replay inputs, source proof artifacts,
trusted proof artifacts, proof outputs, and verification outputs; legacy
command summaries keep their separate redacted command/stdout/stderr
fingerprints. The block now also reports `complete` and
`missingDigestFields`, so pre-runner and input-adapter failures name the
absent replay/proof/verification digest components instead of requiring
tools to infer incompleteness from null fields. Successful runner replay
therefore binds the replay input, current trusted official proof
artifacts, proof output, and verification output in one replayable
artifact instead of relying on the proof index digest alone, without
retaining raw runner logs in the public manifest, proof index, or replay
artifact. Official
promotion now also requires that digest binding to be complete: a trusted
runner/verifier success that removes the replay input or another bound
artifact after validation remains `proofRunnerSuccessTrusted: true`, but
the replay artifact reports
`officialSuccessPromotionStatus: blocked-incomplete-digest-binding`,
`digestBinding.complete: false`, and `officialSuccessAllowed: false`.
The replay artifact also carries the selected external
contract decision at top level and advertises selected ledger/ZKIR/proof
contract fields through `propertyReplay.stableFields`, so generated
properties and future replay tools do not need to scrape nested backend
objects to prove which stable Midnight contract line was used.
Successful fake-runner replay sets `proofGenerationInvoked:
true`, `verificationInvoked: true`, `proofRunnerSucceeded: true`,
`runtimeInputValueStatus: validated`, and validates non-empty proof
output plus explicit verifier success in both the inline manifest data
and the standalone replay artifact. The verifier output schema is now
strict enough for replay hardening: the verification JSON must be
well-formed as a top-level object, must name the replayed circuit, and
must contain an explicit Boolean `verified` or `success` field. If either
success alias is present it must be Boolean, and if both `verified` and
`success` are present they must agree; malformed or conflicting aliases
fail as verifier-output schema errors instead of falling back to the
other alias. Missing, empty, invalid, or parsed non-object proof output
remains a `proof-output` phase failure. Missing or empty verification
output, invalid verification JSON, parsed non-object verification JSON,
missing verifier circuit, wrong verifier circuit, missing success flag,
non-Boolean success alias, and conflicting success aliases all remain
`proof-runner-output-validation-failed`, but their replay
`machineStatus.phase` is now `verification` so proof-output and
verifier-output schema faults are machine-distinct. Only a schema-valid
`verified: false` / `success: false` result is classified as
`proof-runner-verifier-rejected`. CABOL also normalizes every verifier
path into a replay-stable `verifierResult` object under
`officialDirectProofRunner` and the standalone replay artifact. That
object records `accepted` / `rejected` / `schema-invalid` / `not-run`,
raw and normalized circuit names, circuit match status, the accepted
success alias (`verified` or `success`), normalized success/verified
booleans, and machine failure code fields. The standalone replay
artifact advertises `verifierResult` as a required top-level field and
keeps verifier status/success fields in `propertyReplay.stableFields`.
This is still not full official ZKIR support. Verified official-direct
success is now real only for the first pure-hash path, the first scalar
pure branch-return path, the first boolean-unary scalar pure
branch-return path, the first unsigned-literal scalar pure
branch-return path, the first boolean-binary scalar pure branch-return
path, the first remaining scalar comparison-spelling pure branch-return
path (`<=`, `>=`, `!=` via COBOL `IS NOT GREATER THAN`, `IS NOT LESS
THAN`, and `IS NOT EQUAL TO`), the first fixed byte equality pure
branch-return paths including the first multi-field `Bytes<32>` equality
path, the first field-aligned
fixed byte concat return path, the first unsigned
constant-only return path, the first scalar
read-only ledger return path, the
first byte-vector read-only ledger return path, the first qualified
group-leaf ledger return path, and the first source-level fixed
byte-length return paths (`LENGTH OF PASSING-TEXT` over `PIC X(5)` and
`LENGTH OF SOURCE-VALUE` over `OCTET-VECTOR LENGTH 32`), and
the first source-level packed public-input byte-split slice return paths
(`FUNCTION SLICE-BYTES(1, 1, SOURCE-VALUE)` and the first multi-byte
`FUNCTION SLICE-BYTES(2, 2, SOURCE-VALUE)` over exact fixed byte
arguments), and the first source-level identity checked-copy paths (`FUNCTION
IDENTITY(SOURCE-VALUE)` over `OCTET-VECTOR LENGTH 32` and over
`PIC 9` / `Uint<64>`):
each requires validated/promoted official text/source-map artifacts,
delegated `.bzkir` / prover-key / verifier-key artifacts, replay input
validation, proof generation, verifier acceptance, and explicitly
verified proof-runner contract metadata before `officialZkir: true` and
`rawZkirEmitted: true` appear. For the scalar ledger path, replay
rejects missing, extra, duplicate, wrong-domain, negative, and overflow
`ledgerSnapshots` rows as local `input-adapter` failures before
proof-runner invocation. For the byte-vector ledger path, replay rejects
short, long, and wrong-domain `Bytes<32>` `ledgerSnapshots` rows before
proof-runner invocation. For the group-leaf path, a qualified elementary
ledger field such as `ACCOUNT-NONCE OF ACCOUNT-STATE` is promoted as the
leaf's compact ledger-snapshot input while preserving the ABI
`groupPath`; duplicate leaf names under different ledger groups now
require the group-qualified compact snapshot name such as
`right_state_account_nonce`, and bare `account_nonce` /
source-only `ACCOUNT-NONCE` replay rows fail locally in
`input-adapter` before proof-runner invocation. A whole-group
`GOBACK RETURNING ACCOUNT-STATE` now fails with `MIDNIGHT-GROUP-001`
instead of silently becoming a scalar proof output. For future map
lookup paths, replay validation already checks
`mapBoundary` metadata, requires `value.mapEntries`, validates each
key/value payload, rejects duplicate normalized keys, and redacts the
supplied entries. The ABI/proof boundary now also exposes
`mapLookupEvidence` rows for ledger lookup expressions, including the
selected key expression and required evidence vocabulary. Official
replay validation enforces simple public selected-key membership against
the named `ledgerSnapshots` map and redacts the evidence row. For valid
map snapshots it also records a redacted adapter-side snapshot
commitment digest, digest algorithm, and entry count computed from a
domain-separated map-name plus normalized key/value fingerprint preimage.
The ABI/proof boundary exposes the same commitment as a redacted
`Bytes<32>` / `[1, 31]` public proof-input contract.
That adapter check is not an official map lookup promotion. The IrSource
candidate validator now recognizes `wire.expr.map-lookup` as a
non-scalar map-boundary shape, records a `mapLookupEvidenceLowering`
row with the map/key/output wires and field widths, labels the
replay-adapter snapshot commitment as the current candidate commitment
source, allocates a `map-lookup-snapshot-commitment-proof-input`, binds
the selected value output to an explicit selected-value proof input, and
the replay adapter now materializes valid snapshot-root commitments and
matched selected-entry commitments plus selected-value proof inputs as
redacted `derivedProofInputs` rows without increasing
`requiredReplayInputCount`. The IrSource path reports
`mapRootProofInputBound: true` for this snapshot-root candidate path and
resolves `mapInputWireId` roles through reference-equivalent map wires,
so a lookup whose receiver is a `wire.expr.reference` output inherits the
underlying ledger/linkage/public map role instead of carrying a
presemantic map-wire-role blocker. It still blocks with map-specific
proof obligations instead of the old generic unsupported opcode. Map
lookup still needs actual IrSource/proof
semantics for membership/non-membership policy, selected-value
membership binding beyond the public proof input, and generated
proof-runner artifacts before it can be considered covered. The
selected-entry commitment equality is now asserted inside the v2
IrSource candidate, but that assertion does not prove membership under a
committed map root. Duplicate-key rejection is now adapter-bound as a
normalized-key fail-closed policy before proof-runner invocation.
The manifest/proof-index `officialDirectText` summary, opt-in CLI
summary, and LSP preview now project those candidate
`mapLookupEvidenceLowering` rows through a redacted
`mapLookupEvidenceLoweringSummary`, including row counts, blocked-row
counts, circuit names, the two remaining semantic blocker codes,
bound/unbound proof flags, and the fail-closed promotion policy. This
projection is navigation and review metadata only; it does not make map
lookup official ZKIR.
Unverified runner success, verifier rejection, other bad
replay inputs, stale artifacts, disclosed writes, whole-group ledger
returns, actual map lookup ledger reads, witnesses, and the
bulletin-board flows still remain blocked or candidate-only.
With no explicit pin,
the serializer contract still records the exact missing pin:
`pinStatus: blocked-no-public-official-zkir-contract`,
`pinDecisionStatus:
awaiting-official-grammar-or-serializer-interface`, null pinned contract
and grammar-version fields, false official linter/tool contract pins,
accepted pin kinds, observed Compact-managed artifact suffixes, and the
optional `compact-zkir-lint -r <managed-contract>/zkir` inspection
surface. These fields are mirrored through `officialDirectText` summaries
and `officialDirectBackendReadiness`. The public docs still show Compact
as the supported producer of `zkir/` and `keys/` artifacts and expose a
linter surface, but do not provide a public textual ZKIR grammar in the
docs pass. CABOL therefore keeps `candidateIsOfficialZkir: false`,
`officialGrammarPinned: false`, `officialSerializerImplemented: false`,
`officialZkir: false`, and `rawZkirEmitted: false`.
This MZK-F slice also adds an explicit optional
`official_serializer_pin` record for embedding callers. Invalid pins are
reported as `blocked-invalid-official-zkir-contract` with concrete
failure codes such as `pin-kind-not-accepted`,
`contract-name-missing`, `contract-version-missing`, and
`authority-missing`; shape-valid but unverified pins are reported as
`blocked-unverified-official-zkir-contract`. The manifest, proof index,
official-text summary, and backend readiness mirror
`serializerPinProvided`, `serializerPinValidationStatus`,
`serializerPinValidationFailures`, `serializerPinValidShape`,
`serializerPinVerifiedOfficial`, and the provided contract/version/kind.
Even a shape-valid unverified pin remains non-official:
`candidateIsOfficialZkir`, `officialZkir`, and `rawZkirEmitted` stay
false until a verified official grammar/tool contract is pinned and a
real serializer/output validator exists. A verified-official pin is
itself fail-closed unless it has `authority: midnight-official`, an
official Midnight docs or `midnightntwrk` GitHub source URI, and a
non-empty content digest. Selected serializer command/library pins are
stricter and must match the selected source URI/ref/digest, crate,
IrSource format, and instruction-set version exactly. A verified
linter-validation pin is recorded
as official validation evidence, but it is not treated as a serializer
contract: `officialLinterContractPinned` may be true while
`pinnedOfficialSerializerContract` stays null,
`officialGrammarPinned` stays false, and
`official-zkir-serializer-contract-unpinned` remains a blocker.
Verified serializer-command pins can now also record
`sourceRepositoryRef`, `crateName`, `crateVersion`, `irFormat`,
`binaryToolName`, `supportedCliSubcommands`, `acceptedInputExtensions`,
and `generatedOutputExtensions`; verified command/library pins must name
both an instruction-set version and a binary/tool name, and must match
the selected serializer contract/version before they can validate as
`valid-official-pin`.
The pin schema now also has strict JSON intake:
`official_serializer_pin_of_string`, `official_serializer_pin_from_file`,
`--midnight-official-serializer-pin FILE`, and the
`CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN` environment fallback all load
the same versioned `cabol-official-zkir-serializer-pin` object. Invalid
pin files fail before artifact generation with
`MIDNIGHT-SERIALIZER-PIN-001`. A verified serializer-command pin is
mirrored as `pinned-official-zkir-contract`, but readiness still keeps
`official-zkir-serializer-unimplemented`,
`official-zkir-output-validation-unimplemented`, `officialZkir: false`,
and `rawZkirEmitted: false` because pinning the contract plus emitting
an unvalidated candidate is not the same as validating and promoting an
official `.zkir` artifact.
The manifest and proof artifact index also expose
`officialDirectSerializerToolContract`, a fail-closed MZK-G/MZK-I
preflight object derived from the official-text candidate and serializer
pin. It records the pinned serializer contract/version, validation
command, planned candidate inputs, planned official `.zkir` and
`.zkir.map.json` outputs under `direct-zkir/official/`, stale text
artifact detection, and blockers. The contract is never invoked in the
current implementation: `invoked: false`, `officialZkir: false`, and
`rawZkirEmitted: false` remain mandatory, and a pinned serializer
contract still reports `not-invoked-serializer-unimplemented` until the
real official serializer writer exists.
A follow-up MZK-F.1 hardening pass centralizes serializer-pin source
selection in `Direct_zkir_emit`: blank
`CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN` values are ignored, environment
paths are selected when no explicit CLI path is supplied, and an
explicit `--midnight-official-serializer-pin` path wins over the
environment path. Focused Midnight tests now cover malformed pin JSON,
wrong schema `format` / `version` / `target`, missing required fields,
unknown pin kinds, verified pins without official source URI or content
digest, non-official verified source URIs, missing validation commands,
and bad env-selected files. The stale official serializer-artifact test
now also covers both `direct-zkir/official/<circuit>.zkir` and
`.zkir.map.json`, proving the serializer preflight contract lists them
as stale, marks them untrusted, and keeps `invoked: false`,
`officialZkir: false`, and `rawZkirEmitted: false`.
MZK-G.1 is now closed for the fail-closed serializer lifecycle harness.
`officialDirectSerializerToolContract` accepts a separate
`official_serializer_tool_config` for embedding callers and can report a
configured serializer command, missing serializer command, deferred
version probe, deferred invocation, and an injected fake serializer
lifecycle. The fake lifecycle now depends on a structured candidate-input
preflight before fake invocation: target/format, backend mode, contract
agreement, verified serializer pin, pinned serializer contract,
AST/candidate circuit agreement, candidate and source-map paths, source
encoder/emitter references, non-empty candidate text, AST/candidate
digests, source-map line references, and the planned ABI sidecar. The
ABI sidecar is now validated, not merely named: the report checks the
top-level ABI format/target/contract/version/backend mode, keeps
`officialZkir` and `rawZkirEmitted` false, and requires
`contractInterface.circuits`, `inputAdapterContract.circuits`,
`declarationAbi.entries`, and `proofPlan.circuits` to match the planned
official-text candidate circuit list. The preflight also recomputes the
candidate text byte length, text line count, MD5 digest over the JSON
string payload, and source-map line count/mapping sequence before any
fake serializer lifecycle can proceed. Focused tests corrupt the
candidate byte length, candidate digest, source-map line count, and ABI
contract-interface circuit list and prove candidate readiness fails with
stable `candidate-input-*` failure codes. The lifecycle
also validates fake version probe success/failure, incompatible
versions, fake invocation nonzero exits, missing `.zkir`, missing
`.zkir.map.json`, empty text output, stale source-map output, and
validation-command nonzero exit. Fake serializer outputs are never
written to
`direct-zkir/official/`, never trusted, and never set `officialZkir` or
`rawZkirEmitted`; they only populate manifest/proof-index metadata so
the future real serializer has a fail-closed output validation contract.
The manifest and proof artifact index now also expose
`officialDirectBackendReadiness`. For ordinary
`compact-managed-zkir` / `experimental-direct-handoff` compiles this is
`not-requested`; when `official-direct-zkir` is selected it is derived
from the AST-backed official-text candidate artifact. Without a verified
serializer/proof-tool path, the pure hash fixture reports
`blocked-after-official-text-candidate` with
`officialSerializerContractStatus:
blocked-official-zkir-format-unimplemented`,
`official-zkir-serializer-unimplemented`, and
`binary-zkir-key-lifecycle-unimplemented` blockers while still failing
closed with `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`. With validated
text/map promotion plus generated delegated proof artifacts from an
unpinned or unverified proof tool, readiness remains blocked because the
artifact rows are `generated-current-untrusted` and
`proofArtifactsReady: false`. With validated text/map promotion plus
generated delegated proof artifacts under a verified official proof-tool
pin, readiness instead advances to the proof-runner contract gate. If no
proof runner is configured it records `proof-runner-tool-not-configured`;
if the runner version probe fails it records
`proof-runner-version-probe-failed`; and if the configured runner is
available, artifacts are trusted, and the version probe succeeds, it
records
`proof-runner-contract-ready-runtime-inputs-required` plus
`official-proof-runner-replay-inputs-not-supplied` until an explicit
replay input file is configured. With a replay input, readiness can
advance to input-adapter/proof-setup validation failure, invocation
failure, output-validation failure, verifier rejection, or
`proof-runner-prove-and-verify-succeeded-untrusted`. If the embedding
configuration also supplies a valid official proof-runner pin, the same
successful replay records
`proof-runner-prove-and-verify-succeeded-verified`,
`proofRunnerSuccessTrusted: true`, `outcome: success-verified`, and
`officialSuccessPromotionStatus: promoted-official-direct-zkir` only when
the replay/proof/verification digest binding is also complete; the final
manifest/proof index then mark the backend selected and set
`officialZkir` / `rawZkirEmitted` true for the supported pure hash path
and for the first scalar pure branch-return paths, including the
boolean-unary `IF NOT (...)` guard shape and the Boolean `AND` / `OR`
guard shape plus the remaining scalar comparison-spelling guard shape
using `<=`, `>=`, and `!=`.
Unverified replay success, bad replay inputs, verifier rejection,
proof-runner output schema failures, missing tools, stale outputs, and
non-promoted shapes still remain fail-closed.
The official-text AST candidate gate now accepts the broader pure
deterministic expression surface already present in encoder input:
references, persistent hash, boolean/bytes/uint literals, padded bytes,
byte concat, bounded slice, conditionals, unary/binary operators,
`length`, vector `includes`, vector/index access, generic function calls
including crypto helpers and `identity<T>`, and data-constr helper
calls. The payload validator now uses the concrete encoder-input field
names for these families (`sliceOffset`, `sliceWidth`,
`conditionInputWireId`, `leftInputWireId`, `receiverInputWireId`,
`needleInputWireId`, `indexInputWireId`, etc.).
Pure public `IF` branch operations now also reach the AST-backed
official-text candidate gate when the condition and both arms are in the
supported pure subset. The typed official-emitter model preserves both
source operation IDs and emitter instruction IDs so branch payloads using
`thenOperationIds` / `elseOperationIds` can be resolved against the
validated instruction stream. Duplicate output-wire validation is
branch-aware but deliberately narrow: it allows one producer in the
`then` arm and one producer in the `else` arm for the same branch, while
unguarded duplicates, duplicate writes inside one arm, and duplicates
spanning unrelated branch groups still block as
`official-duplicate-output-wire`. The pure branch fixture now reaches
`official-text-candidate-ready`, emits `wire.branch` candidate text and
map rows, and still keeps `officialZkir: false`,
`rawZkirEmitted: false`, and `officialFormatFinalized: false`.
The v2 `IrSource` writer now supports the first branch lowering shapes:
public `Uint<64>` scalar inputs, reference expressions, scalar
equality/comparison (`==` lowered through upstream `test_eq`, `>`
lowered through upstream `less_than` with reversed operands, and
`<=` / `>=` / `!=` lowered through `less_than`, `test_eq`, and `not`),
fixed byte
equality over scalarized `Bytes<N>` operands, including multi-field
`Bytes<32>` equality folded from per-field `test_eq` results, boolean
unary `NOT` over a Boolean expression (`not`), Boolean binary `AND` /
`OR` over Boolean operands (`cond_select` with `00` / `01` immediates),
typed literal expressions, Boolean, `Uint<N>`, and native scalar
`Field` constant wires, and `identity<T>` function calls for scalarized
public `Boolean`, `Uint<N>`, `Bytes<N>`, and the narrow native-field
`Field` copy shape. The writer
also lowers expression-level `condition ? then : else` rows for the same
scalarized value domains plus the narrow native scalar `Field` domain by
emitting one `cond_select` per output field; the standalone `Bytes<32>`
and native `Field` conditional fixtures now have verified
official-direct replay promotion evidence, while arithmetic-dependent
conditions remain blocked.
Fixed `Bytes[...]` concat rows now lower when the component field layout
already matches the result field layout, such as
`OCTET-VECTOR LENGTH 1` plus `OCTET-VECTOR LENGTH 31` producing
`OCTET-VECTOR LENGTH 32` with `[1, 31]`. Public fixed-byte concat also
lowers when every component is byte-split proof input and the result is
kept byte-split rather than repacked; the first promoted source-level
fixture uses `OCTET-VECTOR LENGTH 2` plus `OCTET-VECTOR LENGTH 3`
producing `OCTET-VECTOR LENGTH 5` with `[1, 1, 1, 1, 1]`. Byte-exact
component partitions can now be preserved instead of repacked: a concat
result may carry field widths such as `[1, 2]` when those fields exactly
cover the declared `Bytes<N>` value. Local/literal or runtime
concatenations that would require true byte packing into a different
field layout still fail closed with
`official-irsource-bytes-concat-field-alignment-unsupported`.
Field-aligned fixed byte slice rows now lower by copying whole
scalarized fields and the first source-level fixture promotes through
verified proof-runner replay. The covered source form is `MOVE FUNCTION
SLICE-BYTES(1, 31, SOURCE-VALUE) TO TAIL-VALUE` over an exact
`OCTET-VECTOR LENGTH 32` argument, which lowers to
`slice<31>(source_value, 1)` over a `Bytes<32>` / `[1, 31]` source,
selects the `[31]` field, and records `slice-output` in the IrSource
map. Packed public-input byte-split slices are also promoted for static
fixed-byte slices that cut through canonical field chunks:
`MOVE FUNCTION SLICE-BYTES(1, 1, SOURCE-VALUE) TO SELECTED-BYTE`
emits a `[1]` `slice-output`, while `MOVE FUNCTION SLICE-BYTES(2, 2,
SOURCE-VALUE) TO MIDDLE-BYTES` over `OCTET-VECTOR LENGTH 5` emits a
split `[1, 1]` `Bytes<2>` slice output. Both forms scalarize the source
into one proof input per byte and record
`bindingKind: "public-input-byte-split"`. Short replay `source_value`
rows for exact-width entry arguments are rejected before proof-runner
invocation with
`official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value`.
Dynamic/private packed slices, true byte packing, and private/local/non-copy
packed concat that requires runtime repacking remain outside the promoted
subset; malformed slice rows with
incompatible output widths fail with slice-specific diagnostics rather
than the generic unsupported-opcode blocker.
Fixed `Bytes<N>.length` expression rows now lower to an exact
`Uint<64>` constant using one fixed-width big-endian `load_imm`, with
`length-property-output` recorded in the IrSource map. Vector length
remains outside the official IrSource subset even though it is direct
handoff-ready at the typed row layer.
Working-storage `Boolean`, `Uint<N>`, and native scalar `Field`
constants now initialize as typed constant wires in the candidate memory
layout; malformed, negative, or overwide unsigned constants fail closed
with `official-irsource-uint-constant-*` diagnostics, malformed Boolean
constants fail with `official-irsource-boolean-constant-*`, and
malformed, negative, or over-modulus scalar Field constants fail with
`official-irsource-field-constant-*`. Source-level fixed-byte constants
such as `OCTET-VECTOR LENGTH 5 VALUE "HELLO"` and native scalar Field
constants such as `ZK-FIELD-ELEMENT VALUE 42` now also promote through
verified official-direct replay as zero-input return circuits,
preserving exact field width and literal `load_imm` bytes in the
IrSource map. Source-level `PIC BOOLEAN VALUE TRUE/FALSE` declarations
now follow the same path, preserving one-bit Boolean semantics in the
IrSource map and emitting `load_imm "01"` or `load_imm "00"` for
zero-input return circuits. Decimal literals assigned to Field targets
are carried as Field-typed `wire.expr.uint-literal` rows, emit one 32-byte
`field-literal-output`, and fail closed with
`official-irsource-field-literal-*` diagnostics for invalid scalar
payloads.
Source-level padded fixed-byte literals now also promote through
verified official-direct replay for zero-input circuits, starting with a
`STRING ... DELIMITED BY` fixture that emits `pad(2, "AB")` as
`load_imm "4142"` and records `pad-bytes-literal-output` with field
width `[2]`.
The source-level Boolean literal constant-return shapes,
`GOBACK RETURNING TRUE` and `GOBACK RETURNING FALSE`, now also promote
through the verified official-direct path. They record
`wire.expr.boolean-literal`, a zero-input IrSource candidate, a
`boolean-literal-output` binding with field width `[1]`, and a
`load_imm` immediate of `01` or `00`. This is a narrow literal-return
promotion; arbitrary synthetic Boolean constant-wire rows and
non-literal Boolean expressions still need their own proof-runner
evidence before joining the official success subset.
`identity<Field>` now lowers only as a one-slot native Field checked
copy for public scalar arguments declared with `COMPUTATIONAL-X` /
`ZK-FIELD-ELEMENT` and source-level `ZK-FIELD-ELEMENT` identity returns;
scalar Field replay schema/range validation is pinned to Compact v1
decimal payloads with `0 <= n < fieldModulus`, and the narrow
source-level scalar `identity<Field>` shape now promotes through verified
official-direct proof-runner replay. Native `Field` conditional branches
now share that one-slot public Field layout and promote through verified
official-direct proof-runner replay for the narrow synthetic-IR shape.
Source-level public Field branch returns now also share the layout for
the narrow parsed CABOL `IF FLAG` shape whose two arms immediately
`GOBACK RETURNING` public `ZK-FIELD-ELEMENT` values; the emitter treats
those return-arm Field references as a native Field-safe receiver only
when the enclosing `wire.branch` has exactly one return operation in
each arm and a Boolean condition.
Straight source-level public Field returns now also share the same
layout for `GOBACK RETURNING SOURCE-FIELD` and the copy-only
`MOVE SOURCE-FIELD TO OUTPUT-FIELD; GOBACK RETURNING OUTPUT-FIELD`
shape. The new receiver is deliberately limited to standalone
`wire.return` consumers outside branch arms. Parsed source-level
return/reject authorization branches now also share the layout for the
narrow `IF FLAG` shape whose arms are one immediate
`GOBACK RETURNING SOURCE-FIELD` and one immediate
`REJECT-TRANSACTION CODE ...`; the emitter treats that return-arm Field
reference as a native Field-safe receiver only when the enclosing
`wire.branch` has exactly one return arm, one reject arm, and a Boolean
condition. Broader Field control-flow joins still need their own
explicit promotion.
Public native scalar Field equality now shares the same layout for
`Field == Field` and `Field != Field` only when both operands are public
`COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` wires. The equality row emits
`test_eq` plus `not` for inequality, records a Boolean
`binary-op-output`, and remains blocked for raw `USAGE DATA` fields,
malformed binary-op input/output wire lists, and broader Field/Data
scalarization.
Raw `USAGE DATA` identity and broader Field/Data scalarization remain
blocked until explicit semantics are implemented; they now fail closed
with `official-irsource-data-identity-semantics-not-lowered` or
`official-irsource-data-boundary-semantics-not-lowered` instead of the
generic type/temporary-wire fallbacks. `Uint<N>` literals are
encoded as fixed-width
big-endian immediates and fail closed if malformed, negative, or
overwide; Boolean literals use `00` / `01`; byte literals preserve exact
payload bytes; padded byte literals append zero bytes to the declared
width. `identity<T>` validates exactly one
argument with matching argument/expression/output type, cross-checks the
payload argument and output wires against the typed instruction row, and
lowers to checked `copy` instructions recorded under
`identity-function-call-output` in the IrSource map. Conditional
expressions validate a Boolean condition, matching then/else/output
types, typed-row input/output wire consistency, and identical field
widths before recording a `conditional-output` binding. Non-identity
function-call rows remain blocked at the IrSource layer until their
official builtin/proof semantics are pinned. Known crypto helper names,
including hash/signature helpers and BLS12-381 helper spellings, use
`official-irsource-crypto-helper-semantics-not-pinned:<name>` rather than
the generic unsupported-function-call blocker; arbitrary function calls
still use the generic function-call blocker. Collection operations
outside the promoted vector length/includes/index subset remain blocked
until their official builtin/proof semantics are pinned.
Packed/intra-field byte slices remain open beyond
the static public byte-split fixtures, because true byte packing and
dynamic/private slice semantics are not yet lowered. The
expression-conditional slice has joined the verified proof-runner
promoted official success set for `Bytes<32>` and native `Field`
fixtures, but broader source syntax and arithmetic-dependent
conditionals remain open. The broader
identity candidate surface is also not fully promoted, but the first
source-level `FUNCTION IDENTITY(SOURCE-VALUE)` shapes over an exact
`OCTET-VECTOR LENGTH 32` public input and over a public `PIC 9` /
`Uint<64>` input, plus the first source-level
`GOBACK RETURNING FUNCTION IDENTITY(TRUE)` Boolean literal identity
shape and the narrow source-level `ZK-FIELD-ELEMENT`
`identity<Field>` checked-copy shape, now promote through the verified
official-direct path. Focused synthetic coverage also proves public
`Boolean` input identity rows emit
one checked copy over `[1]`.
Fixed-byte identity can also preserve a byte-split public layout through
a following `MOVE` when every downstream consumer is byte-split safe; the
first promoted source-level case feeds that copy chain into fixed-byte
concat without introducing true byte packing.
The source-level `PIC 9 VALUE 1` zero-input constant-return shape,
the source-level `GOBACK RETURNING TRUE` / `FALSE` Boolean literal
return shapes, and the source-level fixed `LENGTH OF` shapes over
`PIC X(5)` and `OCTET-VECTOR LENGTH 32` also now promote through
external validation, delegated proof artifact generation, verified
proof-runner replay, and replay-input validation. The first source-level fixed byte equality
branch-return shape, `IF LEFT-BYTES EQUAL RIGHT-BYTES` over
`OCTET-VECTOR LENGTH 5`, now also promotes through that verified path:
the condition lowers to `test_eq` over `[5]`, the branch return lowers
to `cond_select`, and the return remains a `Uint<64>` proof output.
The first multi-field fixed byte equality branch-return shape,
`IF LEFT-BYTES EQUAL RIGHT-BYTES` over `OCTET-VECTOR LENGTH 32`, now
also promotes through that path: the condition compares the `[1, 31]`
byte fields with two `test_eq` rows and folds them with Boolean
`cond_select`-and before the branch return.
The first source-level field-aligned concat shape,
`STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO JOINED`
with `OCTET-VECTOR LENGTH 1`, `OCTET-VECTOR LENGTH 31`, and
`OCTET-VECTOR LENGTH 32`, promotes through the verified path as
`wire.expr.bytes-concat`, `bytes-concat-output`, assignment copies, and
a `Bytes<32>` return over `[1, 31]`.
The Boolean literal constant replay path requires no public inputs; an
unexpected `entryArguments` row fails locally in the input adapter with
`official-proof-runner-replay-extra-input` before proof generation.
The ordinary `PIC X(5)` length replay path requires one public
`entryArguments` row for `passing_text`. Shorter payloads are accepted
under the ordinary max-width `PIC X(N)` replay policy; over-width byte
payloads such as six bytes for `PIC X(5)` fail locally in the input
adapter with `official-proof-runner-replay-bytes-over-maximum-width`
before proof generation. The exact `OCTET-VECTOR LENGTH 32` length
replay path requires one public `source_value` `entryArguments` row and
enforces exact byte-vector width; short 31-byte and long 33-byte payloads
fail locally with
`official-proof-runner-replay-bytes-wrong-exact-width` before proof
generation. The identity replay path requires one public
`entryArguments` row for `source_value` and enforces exact
`OCTET-VECTOR` width; a 31-byte payload for `OCTET-VECTOR LENGTH 32`
fails locally with
`official-proof-runner-replay-bytes-wrong-exact-width` before proof
generation. The numeric identity replay path also uses one public
`source_value` `entryArguments` row and enforces the `Uint<64>` range;
negative and `2^64` values fail locally with
`official-proof-runner-replay-integer-out-of-range` before proof
generation. The byte equality branch replay path requires public
`left_bytes` and `right_bytes` exact `OCTET-VECTOR` arguments plus the
scalar branch return values. The promoted fixtures cover
`OCTET-VECTOR LENGTH 5` and `OCTET-VECTOR LENGTH 32`; a four-byte
`left_bytes` payload for the former or a 31-byte `left_bytes` payload
for the latter fails locally with
`official-proof-runner-replay-bytes-wrong-exact-width` before proof
generation. The field-aligned concat replay path requires public
`part_a` and `part_b` exact byte-vector arguments; a 30-byte `part_b`
payload for `OCTET-VECTOR LENGTH 31` fails locally with
`official-proof-runner-replay-bytes-wrong-exact-width` before proof
generation. The first promoted literal branch shape covers
`IF INPUT-VALUE EQUAL 0` with returning branch arms. The currently
promoted branch/literal/constant/fixed-length/identity shapes lower
either `wire.branch` to `cond_select` plus `output`, a constant/property
return to `load_imm` plus `output`, or `identity<T>` to checked `copy`
instructions plus `output`, promote through external validation,
delegated proof artifact generation, verified proof-runner replay, and
set `officialZkir` / `rawZkirEmitted` true in the final manifest.
The source-level public Field branch-return fixture also now belongs to
that promoted branch subset: it requires `flag`, `yes_field`, and
`no_field` replay arguments, records scalar Field replay policy for the
two arms, validates true- and false-branch proof outputs, and rejects a
negative `yes_field` locally with
`official-proof-runner-replay-integer-out-of-range`.
Straight source-level public scalar Field returns now promote through
verified official-direct replay for `GOBACK RETURNING SOURCE-FIELD`,
record one native 32-byte public Field proof input, emit the return
output directly, and reject a negative `source_field` replay payload in
the local input adapter before proof-runner invocation. The source-level
IrSource fixture also covers the copy-only working-storage variant.
Source-level public scalar Field equality and inequality now promote
through verified official-direct replay for the narrow
`IF LEFT-FIELD IS [NOT] EQUAL TO RIGHT-FIELD` Boolean-return shapes,
record two native 32-byte scalar Field proof inputs, validate the
Boolean proof output, and reject negative scalar Field replay payloads
for either side in the input adapter before proof-runner invocation.
Pure unit completion (`EXIT-CIRCUIT` / bare `GOBACK`) is now in the
verified proof-runner promoted subset as a zero-input,
zero-instruction program with zero proof/return outputs.
General mutable state merge across branch arms, cross-target
branch-local assignments followed by a post-branch return,
private-tainted conditions, non-return branch arms, arithmetic
expressions, and non-Boolean unary operands remain outside the supported
official IrSource subset. The narrow exception is the same-target,
non-disclosed `IF` assignment-select shape, which now lowers to
field-wise `cond_select` before the post-branch return, including
self-target source reads that select the target's pre-branch value.
Local-only public `DISPLAY` statements in those otherwise exhaustive
same-target branch arms are now skipped as diagnostics by the simple
assignment-select lowerer too: the executable IrSource still emits only
`cond_select` plus the later return/output operation, while a `DISPLAY`
proof opcode is not emitted.
Broader mutable local state-join source shapes remain fail-closed with
`official-irsource-source-mutable-branch-state-merge-not-lowered`;
non-Boolean binary operands are likewise rejected before official
promotion.
Pure public `REJECT-TRANSACTION` and public `DISPLAY` operation rows now
also reach the AST-backed official-text candidate gate when the enclosing
circuit is otherwise in the supported pure subset. Reject rows validate
both `code` and `reason`; display rows validate the public
`messageExpressionInputWireId`, with witness-tainted display messages
still rejected earlier by the Midnight privacy checker. The official
payload validator now uses the concrete encoder-input literal fields
`literalValue` and, for padded byte literals, `literalWidth`, so
conditions such as `IF INPUT-VALUE EQUAL 0` no longer fail official-text
candidate validation on stale `literal` field names. The pure reject and
display fixtures now reach `official-text-candidate-ready`, emit
`wire.reject` / `wire.display` candidate text and map rows, and still
keep `officialZkir: false`, `rawZkirEmitted: false`, and
`officialFormatFinalized: false`. Public display rows are local-only
diagnostic metadata at the IrSource layer: the executable candidate keeps
the surrounding proof operations and omits a `wire.display` opcode, while
the raw artifact and official-text maps retain the diagnostic row.
Public/linkage `wire.expr.map-lookup` rows now also reach the
AST-backed official-text candidate gate. The payload validator uses the
concrete encoder-input map fields `mapExpressionId`, `mapType`,
`mapInputWireId`, `keyExpressionId`, `keyType`, and `keyInputWireId`.
The pure linkage-map lookup fixture now reaches
`official-text-candidate-ready`, emits a `wire.expr.map-lookup`
candidate text row and map sidecar, and still keeps
`officialZkir: false`, `rawZkirEmitted: false`, and
`officialFormatFinalized: false`.
Ledger map lookup circuits additionally record `mapLookupEvidence`
metadata in the proof boundary and ABI/proof-runner contracts. Backend
replay validation now uses the row to require simple public selected-key
membership in the named map snapshot while keeping payloads redacted.
For valid map snapshots, the replay row now also records a deterministic
adapter-side `mapSnapshotCommitmentDigest`,
`mapSnapshotCommitmentDigestAlgorithm`, and `mapSnapshotEntryCount`
computed from normalized key/value fingerprints rather than raw user
JSON. For matched selected entries, that row also records
`selectedEntryCommitmentMaterialDigest`,
`selectedEntryCommitmentMaterialDigestAlgorithm`, and
`selectedEntryCommitmentStatus`, tying the selected key/value material
to the redacted derived proof-input commitment without echoing raw keys
or values. The proof-runner input contract now reports the expected
selected-entry commitment under `derivedProofInputs` and valid replay
materializes the matched row with status
`adapter-selected-entry-material-bound-as-redacted-proof-input`; invalid
membership or selected-value domains leave it absent. Valid map snapshots
also materialize a snapshot-root row with status
`adapter-map-snapshot-commitment-bound-as-redacted-proof-input`; malformed
map snapshots and duplicate keys leave it absent. Valid matched entries
now also materialize a redacted selected-value proof-input row with
binding kind `map-lookup-selected-value-proof-input`, the selected value
compact type/field widths, and redacted semantic digest metadata.
The official IrSource candidate path now also emits
`mapLookupEvidenceLowering` rows for public/linkage and ledger map
lookups, explicitly marks the map boundary as non-scalar, records the
declared `Bytes<32>` / `Uint<64>` key/value widths, labels that
replay-adapter snapshot commitment as the candidate commitment source,
binds a `Bytes<32>` / `[1, 31]`
`map-lookup-snapshot-commitment-proof-input`, keeps
`mapRootProofInputBound: true`, binds the selected value output to a
`map-lookup-selected-value-proof-input`, binds a `Bytes<32>` `[1, 31]`
`map-lookup-selected-entry-commitment-proof-input`, records
`selectedEntryCommitmentHashBindingStatus:
selected-key-value-hash-asserted-against-selected-entry-commitment`,
records `selectedEntryCommitmentAssertionOpcode: assert`, records
`selectedEntryCommitmentReplayMaterializationStatus` for the replay
adapter bridge, records `membershipProofInputBound: true` and
`membershipProofWitnessInputMaterialized: true` while keeping
`membershipProofBound: false` until official map path constraints are
lowered. The row carries binding kind `map-lookup-membership-proof`,
input type `Bytes<32>` / `[1, 31]`, root binding kind
`map-lookup-snapshot-commitment-proof-input`, selected-entry binding
kind `map-lookup-selected-entry-commitment-proof-input`, status
`adapter-membership-proof-witness-input-materialized`, and records the
`map-lookup-selected-value-membership-binding` dependency set. The
selected-value membership boundary is now also materialized as a fifth
redacted proof-witness row with input type `Bytes<32>` / `[1, 31]`;
IrSource reports `selectedValueMembershipBindingInputBound: true`,
`selectedValueMembershipBindingWitnessInputMaterialized: true`, and
`selectedValueMembershipBindingBound: false` before
replacing the
generic `official-irsource-opcode-unsupported:wire.expr.map-lookup`
failure with map-specific blockers for unlowered membership proof
constraints and
`official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered`.
The duplicate-key policy, membership evidence, and selected-value
membership boundary are now reported as adapter-bound evidence; official
membership constraints and selected-value membership constraints remain
open.
Replay input validation also rejects replay-supplied proof-semantic map
fields before proof generation: top-level `derivedProofInputs` and
`mapLookupEvidence` are rejected as proof-semantic sections, and
top-level or nested `membershipProof` /
`selectedValueMembershipBinding` payloads are rejected as
proof-semantic fields. The replay artifact keeps these spoofed payloads
redacted and does not treat them as accepted replay-supplied proof
inputs; valid `derivedProofInputs` rows remain explicitly
`adapterDerived: true` and `replaySupplied: false`.
It is still intentionally not promoted until those proof obligations are
lowered to committed map-root and map-snapshot membership evidence.
Non-disclosed `wire.map-insert` rows now reach the AST-backed
official-text candidate gate when the map is local to the circuit. The
payload validator uses the concrete encoder-input map insert fields
`mapName`, `mapValueType`, `keyExpressionId`,
`keyExpressionInputWireId`, `valueExpressionId`,
`valueExpressionInputWireId`, and `disclosure`. The non-disclosure
working-map insert fixture now reaches `official-text-candidate-ready`,
emits a `wire.map-insert` candidate text row and map sidecar, and still
keeps `officialZkir: false`, `rawZkirEmitted: false`, and
`officialFormatFinalized: false`.
The official-text candidate scope is now
`deterministic-boundary-circuit-v1`, not the older pure-public-only
scope. `official-ledger-read-deferred` and
`official-ledger-write-deferred` no longer block AST-backed
official-text candidate construction. Read-only ledger fixtures reach
`official-text-candidate-ready` with ledger-read wires and `wire.return`
rows preserved. Simple disclosed ledger writes reach the same gate with
ledger-write wires and `wire.assign` rows. For simple scalar `PIC 9`,
exact `OCTET-VECTOR LENGTH 32`, and straight-line public scalar Field
disclosed writes, the v2 IrSource candidate now also emits official
`output` instructions for the assigned ledger-write memory slots; the
IrSource map labels those rows as `outputKind: ledger-write` with output
wire/name/type metadata, while ordinary return outputs are labeled
`return-value`. The proof-runner
contract now also derives `proofRunnerOutputContract` from
`proofPlan.circuits[].localProofOutputs`, records required proof-output
counts, and validates structured `ledgerWrites` proof-output rows for
simple scalar, exact `Bytes<32>`, and scalar Field disclosed-write replay
while redacting payloads in `proofRunnerOutputValidation`. The
proof-output validator now also parses pure/read-only proof outputs and
requires a JSON `circuit` field matching the replay circuit instead of
accepting arbitrary non-empty opaque payloads. Return-producing circuits
now also require a structured JSON `returnValue` object whose payload
validates against the ABI return boundary and carries exactly one inline
payload domain (`bytesHex`, `integer`, `boolean`, or `mapEntries`);
missing, malformed, ambiguous, overwide, `valueRef`-based, or stray
return values fail in phase `proof-output` with stable machine codes and
redacted validation summaries. Invalid proof-output JSON,
missing proof-output circuit, and proof-output circuit mismatch fail in
phase `proof-output` with stable machine codes, and the generated replay
property includes a deterministic `proof-output-circuit-mismatch`
scenario. Verifier-output schema failures now derive replay phase
`verification` from the failing verifier output instead of falling back
to `proof-output`, and the generated replay property includes a
deterministic `verification-circuit-mismatch` scenario.
The generated replay-schema property now also has a source-local
preflight for structured map proof outputs: it derives a disclosed
`MAP-OF BYTESTRING TO INTEGER` insert proof output from
`proofPlan.localProofOutputs`, filters map-shaped legacy `ledgerWrites`
out of scalar output generation, emits a `mapLedgerWrites` row keyed by
`writeEventId`, runs the backend proof-output validator against the
standalone `proofRunnerOutputContract`, and asserts the redacted
`mapLedgerWrites` validation row/count/policy without promoting map
output semantics.
Malformed replay/proof-output row identity now fails closed for unnamed rows,
conflicting aliases, and callback identity fields outside
`witnessReturns`, while legitimate witness callback identity remains
accepted. Numeric JSON payloads are no longer coerced into string
`bytesHex` / `integer` values at replay or proof-output boundaries, and
`valueRef` is rejected outside witness returns, rejected when paired with
an inline value, and treated as present by field existence rather than by
valid string shape. Witness `valueRef` rows must be non-empty strings;
return-value proof outputs follow the same public proof-output
`valueRef` rejection rules as `ledgerWrites`. The
`DISCLOSE source TO target` alias now exercises the same direct handoff
for scalar and exact `Bytes<32>` writes. Configured fake-Compact
byte-reference comparison fixtures now cover the same scalar and exact
`Bytes<32>` disclosed-write subset, reaching `ready-for-byte-comparison`
and `byte-match` while preserving ledger-write boundary and local
proof-output counts in `contract.direct-zkir-comparison.json`. This is
comparison-plumbing evidence, not independent real-Compact semantic
equivalence. Verified official-direct promotion now also covers the
canonical scalar and exact `Bytes<32>` `MOVE ... WITH DISCLOSURE`
fixtures under the full proof-tool, proof-runner, replay, verifier, and
verified-runner gate. Simple `MOVE CORRESPONDING ... WITH DISCLOSURE` group
writes now have focused direct-handoff coverage for source-order leaf
expansion: boundary metadata, local proof outputs, wire-program /
encoder ledger-write wires, raw-artifact metadata, and IrSource
`ledger-write` output rows all preserve the first-seen `BETA`, `ALPHA`
style order instead of sorting by compact name, even when the ledger
declarations are ordered `ALPHA`, `BETA`. Straight-line distinct-leaf
group disclosures now also promote through verified official-direct
replay: the focused fixture requires two structured ledger-write proof
outputs, no return output, a valid proof-output contract, ordered
`ledger_dst_beta`, `ledger_dst_alpha` proof-output contract rows, and
the same ordered redacted validation rows in the manifest, proof index,
and standalone replay artifact. Repeated disclosed writes now also have
ordered `ledgerWriteEvents` with one-based source traversal
ordinals threaded through the boundary, local proof outputs, proof plan,
contract interface, proof-runner output contract, and raw-artifact local
proof outputs while the older `ledgerWrites` summary remains
deduplicated. Repeated scalar writes to the same ledger field now fail
closed before proof-runner invocation under
`reject-repeated-targets-v1`. Path-sensitive non-map ledger writes now
retain redacted `ledgerWritePath` branch-arm metadata, including arm
statement counts. The direct-boundary artifact classifies those events
as selected, ambiguous, or unsupported before proof-output validation:
selected branch events carry no direct-boundary failure code, ambiguous
selectable-but-not-promoted events carry
`MIDNIGHT-DIRECT-AMBIGUOUS-LEDGER-WRITE-PATH`, and non-selectable path
events such as raw `USAGE DATA` Field-shaped targets carry
`MIDNIGHT-DIRECT-UNSUPPORTED-LEDGER-WRITE-PATH`. Per-circuit boundary
rows expose selected/ambiguous/unsupported event and target counts.
The exhaustive public `IF` shape where both arms contain only disclosed
assignments to the same non-empty `Uint`/`Boolean` scalar or exact
fixed-byte/native scalar Field ledger target set, with each target
written exactly once per arm, now promotes under
`select-exhaustive-same-target-set-if-else-ledger-write-v1`. The direct
emitter lowers each selected target with field-wise `cond_select`, and the
same policy covers `MOVE CORRESPONDING ... WITH DISCLOSURE` after expansion
to matching leaf writes. Focused parsed-CABOL lifecycle replay now covers
the `PIC 9`, `PIC BOOLEAN`, scalar `ZK-FIELD-ELEMENT`, and exact
`OCTET-VECTOR LENGTH 32` variants: Boolean selected writes keep
`compactType: "Boolean"`, one-byte storage width, and one-bit IrSource
proof constraints while validating structured Boolean proof-output
payloads. Native scalar Field selected writes keep `compactType` =
`"Field"`, `fieldPayloadKind` = `"scalar-field"`, and
`fieldRangePolicy` = `"compact-v1-scalar-field"`. Missing targets, repeated
targets, extra non-ledger arm statements other than local-only
`DISPLAY`, non-disclosed writes, raw `USAGE DATA` Field-shaped targets,
group, and map targets still fail closed before proof-runner invocation under
`block-path-sensitive-ledger-writes-v1` or a more specific write policy.
Selected branch rows suppress path-sensitive failure only for their own
branch-event identities; an invalid same-target branch under a different
branch key still reports `pathSensitiveLedgerWriteTargets`, and repeated
selected branches to the same target still trip `reject-repeated-targets-v1`
as duplicate logical ledger writes.
Local-only public `DISPLAY` statements inside an otherwise exhaustive
same-target branch arm are now treated as proof-irrelevant diagnostics for
this selection policy: the boundary path count uses proof-relevant branch
statements, the direct emitter skips the display no-op while emitting
`cond_select` plus `ledger-write` output for the disclosed assignment, and
the display remains available through diagnostic sidecars rather than as
an IrSource proof operation. A real extra branch statement such as a
working-storage assignment remains ambiguous and fail-closed.
Broader branch/path runtime write promotion semantics remain open.
Disclosed ledger map inserts reach the
gate through a ledger map wire plus a `wire.map-insert` payload marked
`disclosure: true`, and now also carry stable `writeEventId` values,
`proofOutputKind: "map-ledger-write"`, compact `mapWrite` metadata,
`localProofOutputs.mapLedgerWrites`, and
`proofRunnerOutputContract.mapLedgerWrites` / aggregate count fields.
Proof-output validation now keys `mapLedgerWrites` by `writeEventId`,
validates supplied key/value payload shapes against the expected
boundaries, counts map writes separately from scalar `ledgerWrites`, and
keeps `reject-repeated-targets-v1` scoped to scalar ledger-field writes.
Plain assignment, disclosed `ADD`, and disclosed `SUBTRACT` map writes
now carry explicit operation/source-operation, read-modify, and operator
metadata through the direct handoff artifacts, ABI rows, and redacted
proof-output validation rows. Read-modify rows also expose
`mapReadModifyEvidenceStatus`,
`mapReadModifyOldValueStatus`, their required lookup/membership evidence
list, and the promotion/IrSource blockers so generated manifests and
proof indexes can distinguish "structured event present" from "lookup
evidence bound but official map update semantics still blocked".
Observed duplicate normalized map output keys now fail closed during
proof-output validation under
`reject-duplicate-normalized-map-output-keys-v1`; validation reports only
duplicate map names/counts and keeps raw keys redacted.
Plain assignment insert rows now promote under
`promoted-map-output-insert-v1` and
`accept-structured-map-insert-outputs-v1`; disclosed `ADD` / `SUBTRACT`
read-modify-write map updates remain blocked under
`blocked-map-output-semantics-not-lowered` with explicit
`mapReadModifyEvidenceStatus:
"blocked-map-read-modify-evidence-bound-awaiting-official-semantics"` and
`mapReadModifyOldValueStatus:
"blocked-map-read-modify-old-value-bound-to-selected-value-proof-input"`
metadata. Broader map update semantics and branch/path selected-output write semantics beyond the selected
same-target-set `IF` shape remain open.
The emitter now exposes
`deterministicBoundaryCandidate` /
`deterministicBoundaryCandidateCircuits` fields while keeping the older
`purePublicCandidate` / `phaseScopeCandidateCircuits` fields as
compatibility aliases. For the broadened non-promoted shapes this
remains candidate text only: `officialZkir: false`,
`rawZkirEmitted: false`, and `officialFormatFinalized: false` are still
required. The later verified official-direct gate can now promote only
the first pure-hash circuit, the first scalar pure branch-return circuit,
the first boolean-unary scalar pure branch-return circuit, the first
unsigned-literal scalar pure branch-return circuit, the first
boolean-binary scalar pure branch-return circuit, the first unsigned
constant-only return circuit, the first Boolean literal constant-only
return circuit, the first remaining scalar comparison-spelling
branch-return circuit (`<=`, `>=`, and `!=`), the first fixed `LENGTH OF` return over
`PIC X(5)`, the first exact `OCTET-VECTOR LENGTH 32` `LENGTH OF`
return, the first fixed byte equality branch-return circuits including
the first multi-field `Bytes<32>` equality branch, the first
field-aligned fixed byte concat return circuit, the first exact
byte-vector and `Uint<64>`
`FUNCTION IDENTITY(...)` checked-copy returns, the first Boolean
`FUNCTION IDENTITY(TRUE)` checked-copy return circuit, the first
source-level scalar `PIC BOOLEAN` public-input
`FUNCTION IDENTITY(FLAG)` checked-copy return circuit, the first scalar
read-only ledger return circuit, the first byte-vector read-only ledger
return circuit, and the first qualified group-leaf ledger return circuit
after official text/map, delegated proof artifacts, replay validation,
verifier acceptance, and verified proof-runner contract metadata all
succeed.
The model can classify deterministic boundary circuits such as the pure hash
`commit` circuit as
`typed-model-ready-official-format-unimplemented`, while ledger,
map, disclosure, witness callback, unsupported opcode, missing-payload,
malformed-row, privacy-failed, and unresolved-wire cases remain
structural blockers when their metadata is not valid for the
deterministic boundary subset.
Unpromoted deterministic-boundary candidate rows still record
`officialZkir: false`, `rawZkirEmitted: false`,
`officialEmitterAvailable: false`, and `officialEmissionReady: false`.
The backend policy lists `compact-managed-zkir` and
`experimental-direct-handoff` as broadly supported modes and
`official-direct-zkir` as a gated official-direct mode; selecting
`official-direct-zkir` fails closed with
`MIDNIGHT-BACKEND-MODE-UNAVAILABLE` unless the circuit is inside the
currently promoted subset and the official text/map, delegated proof
artifacts, replay input, verifier result, and verified proof-runner
contract all pass. The currently promoted subset is deliberately narrow:
pure hash; scalar, boolean-unary, unsigned-literal, and Boolean-binary
branch-return fixtures; fixed byte equality branch-return including the
first multi-field `Bytes<32>` equality branch; unsigned constant-only
return; Boolean literal constant-only return; field-aligned fixed byte
concat return; fixed
`LENGTH OF` over `PIC X(5)`; exact `OCTET-VECTOR LENGTH 32`
`LENGTH OF`; exact byte-vector and `Uint<64>`
`FUNCTION IDENTITY(...)`; scalar read-only ledger return; byte-vector
read-only ledger return; simple scalar and exact `Bytes<32>` disclosed
ledger writes; qualified group-leaf ledger return; and pure
`EXIT-CIRCUIT` / bare `GOBACK` unit completion. The CLI
exposes this policy through
`--midnight-backend MODE` on `compile`, `batch`, and `watch`; valid
modes are `compact-managed-zkir`, `experimental-direct-handoff`, and
`official-direct-zkir`, with the last mode intentionally limited to the
verified official-direct subset rather than general availability. The manifest also records a
versioned `contractInterface` object with exported circuits, public
inputs, ledger reads/writes, witness callbacks/returns, return
conventions, contract-reject rows, and source-map span rows,
whether proof artifacts are required, the exact proof-requiring Compact
circuit names in `proofCircuits`, a CABOL-owned per-circuit `proofPlan`
for public arguments, witness callbacks, ledger reads/writes, return
types, typed `publicArgBoundaries`, `witnessCallbackBoundaries`,
`ledgerReadBoundaries`, `ledgerWriteBoundaries`, typed `returnBoundary`,
runner-facing `localProofInputs` / `localProofOutputs` templates,
`proofSurface`, `proofArtifactPolicy`, and summary lists for
`provable-zkir`, `impure-witness-runtime`, and `pure-runtime` circuits,
a CABOL-owned `directZkirEligibility` analysis for the current
deterministic direct-emitter subset with `directEmitterAvailable: false`,
`directHandoffStage: experimental-raw-artifact`,
`directHandoffStageAvailable`, `stageAvailability`, per-stage booleans
from `planAvailable` through `rawArtifactAvailable` and
`comparisonAvailable`, `planArtifact`, `boundaryArtifact`, `draftArtifact`,
`wireProgramArtifact`, `encoderInputArtifact`, `rawPreviewArtifact`,
`rawEncoderArtifact`, `rawTextCandidateArtifact`, `rawArtifactArtifact`,
`comparisonArtifact`, eligible/ineligible circuit lists, and reasons
such as `ledger-state` for writes, `witness-callback`,
`disclosure-boundary`, and `witness-storage`, a versioned `abi` object
for exported
entry arguments, return types, witness callbacks, storage declarations,
PIC/USAGE spellings, Compact types, exact `Bytes<N>` widths,
byte-length policy (`max` for ordinary `PIC X(N)`, `exact` for
`OCTET-VECTOR`), boundary kind, unsigned integer minimums, and required
field/data payload flags. Scalar `Field` boundaries also carry
`fieldPayloadKind`, decimal payload shape, range policy, minimum,
maximum, and modulus metadata, while raw-data Field slots stay
distinguishable from scalar fields. The manifest also records `MAP-OF`
key/value boundary metadata and the replay-facing `mapBoundary`
key/value boundary contract, and a
standalone `contract.midnight-abi.json` sidecar with the same
`cabol-midnight-abi-v1` / schema-version-3 boundary contract,
`sourceArtifacts`, `adapterFailurePhases`, `contractInterface`,
declaration ABI, proof-plan rows, and a runner-facing
`inputAdapterContract` for replay/proof tooling. The adapter contract
lists per-circuit entry arguments, ledger snapshots, and witness-return
proof-setup inputs derived from `proofPlan.localProofInputs`, plus the
stable failure phases, diagnostic codes (`MIDNIGHT-SIZE-001` and
`MIDNIGHT-INPUT-001` through `MIDNIGHT-INPUT-004`), and the
case-insensitive, hyphen/underscore-normalized COBOL/Compact name
normalization policy. The
manifest and proof index reference this sidecar through
`midnightAbiArtifact` and `midnightAbiArtifactStatus`, including
presence, byte length, and MD5 digest metadata, and the manifest
`artifacts` map includes `midnightAbi`. The ABI contract is now pinned
by golden fixtures in `test/golden/midnight/`:
`pure_hash_commitment` pins the pure public input/output ABI,
`privacy_bulletin_board` pins the bulletin-board entry, witness,
ledger-snapshot, disclosed-write, rejection, and proof-plan ABI, and
ABI-only `ledger_read_abi` / `map_insert_abi` fixtures pin read-only
ledger snapshots and disclosed `MAP-OF` output metadata.
`dune exec test/test_midnight.exe` compares those full
`contract.midnight-abi.json.golden` files against the backend renderer;
the focused Midnight suite contains 446 tests after the first
witness-backed official-direct replay slice and the bulletin replay
coverage-gate slice. The sidecar is still ABI
metadata only:
it keeps
`officialZkir: false` and `rawZkirEmitted: false`. The manifest also
records expected Compact-managed `compiler/`, `contract/`, `keys/`, and
`zkir/` directories plus the CABOL-owned `direct-zkir/` directory,
generated file lists under those directories,
per-proof-circuit artifact status entries with `present`, `byteLength`,
`nonEmpty`, `contentDigest`, and `digestAlgorithm` fields for `.zkir`,
`.bzkir`, `.prover`, and `.verifier` files, diagnostic counts, and
whether the Compact toolchain was not requested, skipped, missing,
successful, or failed. The current digest algorithm is `md5` from
OCaml's standard `Digest` module; CABOL treats it as a reproducibility
fingerprint for stale-output detection, not as cryptographic artifact
attestation.
Generated Compact now marks circuits with no ledger-state reference,
ledger write, map insert, witness callback, or witness-storage reference
as `export pure circuit`, matching the Compact purity surface used by
managed TypeScript artifacts. Ledger/witness/disclosure circuits such as
the bulletin board remain ordinary `export circuit` declarations. The
direct-ZKIR handoff is now broader than Compact purity: read-only ledger
references may proceed as explicit public proof-boundary inputs, simple
`MOVE source TO ledger-target WITH DISCLOSURE` assignments may proceed
as explicit public ledger-write boundary outputs, and a host callback
that returns into `WITNESS-STORAGE` may proceed when the witness value
is a proof-boundary input. Privacy-validated later witness-storage reads
now stay in the direct handoff as local proof inputs. Ledger map writes,
non-ledger disclosure shapes, witness-tainted callback arguments, and
host callbacks without a typed witness-storage return sink remain
blocked. The proof plan distinguishes ordinary witness-only
runtime circuits from ledger-touching provable circuits:
witness-only circuits are `impure-witness-runtime` and do not require
`.zkir` / key outputs, whereas ledger-touching circuits are
`provable-zkir`.
The official IrSource candidate path now mirrors that witness boundary
as private-input proof metadata: witness callback return wires are
allocated as `witness-callback-return-private-input` proof inputs, their
bit widths are constrained, and they are deliberately not emitted
through `declare_pub_input` or `pi_skip`. The official-text candidate
subset accepts `wire.host-call` for typed callback-return shapes.
Candidate validation rows expose `witnessPrivateInputLowering` with
private binding metadata, `officialTextHostCallOpcodeSupported: true`,
`hostCallLoweringSemantics:
host-call-return-bound-as-private-proof-input-no-irsource-host-call-op-emitted`,
and a proof-boundary-aware status. Runtime-only witness circuits report
`private-input-bound-runtime-only-witness-no-proof-promotion` with
`runtime-only-witness-circuit-not-proof-boundary`; they remain
`impure-witness-runtime` and keep `officialZkir: false`. Provable
circuits where the witness value does not reach a supported proof
boundary report
`private-input-bound-not-connected-to-supported-proof-boundary` with
`witness-private-input-not-connected-to-supported-proof-boundary`.
Provable circuits where a bound witness private input reaches a
supported ledger-output, return-output, or guard-assertion boundary now report
`private-input-bound-proof-semantics-promoted` with no witness-private
promotion blockers. A focused verified official-direct fixture now
compiles `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` through
`FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` into
`MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE`, validates a
redacted `witnessReturns` replay row in `proof-setup`, emits two private
IrSource input chunks with no public-input declarations, validates the
`Bytes<32>` ledger-write proof output, and reaches `officialZkir: true`
only under verified serializer/proof-tool/proof-runner gates. The
generated-property harness now covers the same minimal witness path
from its typed model and positive renderer: `WITNESS-STORAGE`,
`CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`, non-public
`FUNCTION PERSISTENT-HASH(...)` assignment, disclosed
`AUTHOR-PUBLIC-KEY`, a redacted `witnessReturns` replay row, and an
`author_public_key` ledger-write proof-output row are asserted in the
seventy-scenario replay-schema cycle. A generated short
`get_local_witness` replay row now also fails in `proof-setup` before
proof-runner invocation, proving the same ABI-derived witness row path
handles local witness boundary errors without exposing the private value.
The same cycle now includes generated source-level fixed-byte
`STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO JOINED`
ownership for `STRING-FIXED-BYTE-CONCAT-OFFICIAL`: the renderer, parser,
lowerer, ABI-derived two-argument replay input, `wire.expr.bytes-concat`
IrSource candidate, `bytes-concat-output` proof-output row, and
`Bytes<5>` return are all asserted from the generated model.
The same cycle now includes zero-input local constant fixed-byte
`STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO JOINED`
ownership for `PURE-CONSTANT-CONCAT-OFFICIAL.join_values`: the renderer
emits initialized local `PART-A VALUE "AB"` and `PART-B VALUE "CDE"`
working-storage declarations, the parser/lowerer keep the concat intent,
the ABI-derived replay input has no public rows, the fake proof runner
derives the `4142434445` `Bytes<5>` return from
`proofPlan.localProofOutputs`, and raw production replay exactness now
recognizes the contract separately from the public-input
`STRING-FIXED-BYTE-CONCAT-OFFICIAL` fixture.
The same cycle now includes generated source-level fixed-byte
`COMPUTE OUT-LENGTH = LENGTH OF SOURCE-VALUE` ownership for
`PURE-OCTET-LENGTH-OFFICIAL`: the renderer, parser, lowerer,
ABI-derived exact `Bytes<32>` entry-argument replay input,
`wire.expr.length-property` IrSource candidate,
`length-property-output` proof-output row, and `Uint<64>` return value
`32` are asserted from the generated model.
The same cycle now includes generated source-level fixed-byte
`MOVE FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE) TO TAIL-VALUE`
ownership for `PURE-SLICE-OFFICIAL`: the renderer, parser, lowerer,
ABI-derived exact `Bytes<32>` entry-argument replay input,
`wire.expr.slice` IrSource candidate, `slice-output` proof-output row,
`fieldByteWidths: [ 31 ]`, and `Bytes<31>` tail return value are all
asserted from the generated model.
The same cycle now includes generated source-level fixed-byte
`MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE` ownership for
`PURE-FIXED-BYTE-INDEX-OFFICIAL`: the renderer, parser, lowerer,
ABI-derived `Bytes<5>` plus `Uint<64>` entry-argument replay inputs,
`wire.expr.index-access` IrSource candidate, `index-access-output`
proof-output row, `fieldByteWidths: [ 1 ]`, and `Bytes<1>` return value
`02` are all asserted from the generated model.
The same cycle now includes generated source-level fixed-byte
`INSPECT TEXT-DATA REPLACING ALL/FIRST/LEADING SEARCH-BYTE BY
REPLACEMENT-BYTE` ownership for `INSPECT-REPLACING-DIRECT-HANDOFF`,
`INSPECT-REPLACING-FIRST-DIRECT-HANDOFF`, and
`INSPECT-REPLACING-LEADING-DIRECT-HANDOFF`: the renderer, parser,
lowerer, ABI-derived three-row byte-vector entry replay, fixed byte
`test_eq` / `cond_select` / `copy` lowering, and `Bytes<5>` return
proof-output rows are asserted from generated models for all three
replacement modes.
The same cycle now includes generated pure unit-completion ownership for
`PURE-UNIT-EXIT-OFFICIAL` and `PURE-UNIT-GOBACK-OFFICIAL`: the renderers
emit no-argument `ENTRY-POINT RUN` circuits with either `EXIT-CIRCUIT` or
bare `GOBACK`, the parser/lowerer preserve a unit `[]` return for both
source spellings, the official IrSource candidate emits `wire.return-unit`
with zero inputs and zero instructions, replay input has no
entry/ledger/witness rows, and proof-runner validation requires zero
return or ledger outputs.
The generated model/renderer
layer now also owns the full two-entry `PRIVACY-BULLETIN-BOARD` source
shape, including `POST-MESSAGE`, `CLEAR-MESSAGE`, condition-name guards,
authored rejection codes, witness fetch, `FUNCTION PERSISTENT-HASH`, and
six disclosure writes; the incomplete replay-coverage generated scenario
now compiles that rendered source instead of the hand-written golden
while preserving the single-circuit replay input, and the complete
bundle generated scenario compiles the same rendered source while
asserting bundle expansion, complete proof-circuit coverage, proof/
verifier output array digest binding, official-direct promotion, and
release-ineligible comparison-gate facts. The generated
model/renderer/replay matrix now also owns the qualified
`READ-ONLY-LEDGER-GROUP-LEAF` source shape, preserving the grouped
`ACCOUNT-NONCE OF ACCOUNT-STATE` return and proof-runner input-contract
`groupPath` metadata through verified replay. Release-grade bulletin-board
confidence remains MZK-M work, but both real
bulletin-board circuits now reach the IrSource candidate line:
`post_message` emits
`direct-zkir/official-text/post_message.ir-source-v2.zkir` and its
source map with `officialIrSourceJsonCandidateReady: true`, six proof
input chunks, four public declarations for `PASSING-MESSAGE` plus
`BOARD-STATUS`, two private witness chunks for `SECRET-KEY`, one
`persistent_hash`, one guard `assert`, and six ledger-output chunks for
`BOARD-STATUS`, `CURRENT-MESSAGE`, and `AUTHOR-PUBLIC-KEY`. The initial
`IF NOT STATUS-VACANT REJECT-TRANSACTION` path is lowered as an IrSource
assertion and the rejected branch operation is skipped in the source map.
`clear_message` now emits
`direct-zkir/official-text/clear_message.ir-source-v2.zkir` and its
source map with `officialIrSourceJsonCandidateReady: true`, five proof
input chunks, three public declarations for ledger snapshots, two private
witness chunks for `SECRET-KEY`, one `persistent_hash`, two guard
assertions for vacancy and author authorization, and six typed reset
ledger-output chunks. The witness-derived authorization comparison is
classified as a supported guard-assertion proof boundary with
`private-input-bound-proof-semantics-promoted`, while the witness chunks
remain private and are not declared public. A focused verified
official-direct replay fixture now exercises both bulletin-board proof
circuits. Single-circuit `post_message` and `clear_message` replays still
reach trusted proof-runner success for the selected circuit but remain
coverage-gated for the whole contract with
`proofRunnerReplayCoverageStatus: incomplete-proof-circuit-coverage`, one
covered circuit, one missing circuit, canonical coverage names
(`post_message` / `clear_message`), machine phase `replay-coverage`, and
`officialZkir: false`. A versioned
`cabol-midnight-replay-input-bundle` now expands to generated per-circuit
v1 replay files under `direct-zkir/official/replay-inputs/`, validates
the public message, ledger snapshots, redacted witness returns,
guard/ledger-output boundaries, proof-output rows, and verifier-success
outputs for both `post_message` and `clear_message`, records two
proof-runner invocations with complete proof-circuit coverage, and
digest-binds proof/verifier output arrays in the standalone replay
artifact. Under verified serializer/proof-tool/proof-runner pins the
bundle fixture now promotes the bulletin contract through the
official-direct success gate with `officialZkir: true`. The direct
comparison path now also records an explicit
`officialDirectComparisonGate` in the manifest and comparison summary,
with proof-circuit counts, byte-comparison availability, match/mismatch
counts, release-gate satisfaction, and the current advisory promotion
mode. The gate now separates factual byte-comparison status from
release-grade comparison status: copied controlled references,
fake/local Compact-managed references, and official-direct self
references can still report `byte-match`, but they carry
`managedReferenceProvenance`, `managedReferenceTrustStatus`,
`releaseComparisonEligible: false`, release-ineligible match counts, and
`releaseGateSatisfied: false` until independent audited comparison
evidence exists. `Direct_zkir_comparison` can now read managed proof
references from a separate `managedReferenceRoot`, and the normal
compile/batch/watch path exposes this as
`--midnight-managed-reference-root DIR`, so future audited runs do not
need to copy references into the official-direct output tree. External
managed roots are classified before the current compile's toolchain
status, so a separate root remains
`external-reference-root-unverified` instead of inheriting
`compact-managed-toolchain-output` or `official-direct-promoted-output`
provenance from the local output directory. The focused
bulletin fixtures cover both shapes: a standalone comparison uses a
separate managed root, while the bundled official replay seeds controlled
byte-reference evidence and reports two byte matches with no mismatches,
but the release gate remains blocked as
`blocked-release-ineligible-comparison-evidence`.
Serializer, proof-tool, and proof-runner pin validation is also stricter
for public command/library compatibility. Official serializer pins must
declare the selected `zkir` binary, the `mock-compile <candidate>`
validation surface, the
`mock-compile` subcommand, accepted `.zkir` / `.zkir.map.json` / `.json`
inputs, and generated `.zkir` / `.zkir.map.json` outputs. Official
proof-tool pins must declare the selected `zkir` binary, a matching
`--version` probe, and the `compile` surface CABOL invokes, including
official text/source-map/ABI inputs and `.bzkir` / prover / verifier
outputs. Official proof-runner pins must declare the selected
`midnight-proof-runner` binary, a matching `--version` probe, and the
`prove-and-verify` surface, including ABI, proof-index, replay-input,
proof-output, and verification-output placeholders plus trusted proof
artifact input suffixes. Malformed command-surface pins now fail as
`invalid-pin` before version probing or external invocation. Focused
runtime fixtures now prove the selected-looking bad command cases too:
serializer `mock-compile`, proof-tool `compile`, and proof-runner
`prove-and-verify` mismatches all stop before tool version probes and
before validator/proof/prover invocation, while manifests and replay
artifacts record the exact command-surface mismatch blocker. Focused
pin-validation coverage also distinguishes
`validation-command-binary-mismatch`,
`version-probe-command-binary-mismatch`,
`compile-command-binary-mismatch`,
`prove-and-verify-command-binary-mismatch`, and the selected-binary
mismatch blockers for serializer, proof-tool, and proof-runner pins. The
selected external contract gate now also has runtime matrix coverage:
serializer, proof-tool, and proof-runner pins with only a wrong selected
contract name, only a wrong selected contract version, or both wrong all
fail as `invalid-pin`, record the specific selected-name/version
mismatch code in manifests and proof indexes, skip version probes, skip
external invocation, and keep `officialZkir: false`.
Verified selected pins are also bound to the exact external-contract
evidence selected for `MIDNIGHT-ZKIR-V1`, not just the contract
name/version. Serializer command/library pins must match the selected
source URI, source repository ref, content digest, `midnight-zkir` crate
name/version, IrSource format, instruction-set version, and selected
binary name. Proof-tool
and proof-runner pins must match the selected source URI, source
repository ref, content digest, and selected binary name. Wrong
selected-looking evidence now fails as `invalid-pin` with stable
`verified-pin-*-not-selected-*` blockers before it can become trusted.
Focused pin-validation tests now exercise the selected
`official-serializer-library-interface`,
`official-proof-tool-library-interface`, and
`official-proof-runner-library-interface` branches directly. Those
library-interface pins validate as official only with the same selected
evidence and command-surface declarations as their command-contract
siblings, and wrong selected digest/ref evidence remains `invalid-pin`.
Remaining Midnight release work is to replace that controlled reference
fixture with audited real Compact/direct comparison evidence across both
entry points and compatibility with public runner/tool contracts beyond
the fake verified harness.
The manifest now also records `directZkirArtifactStatus` entries for
the CABOL-owned direct plan, boundary, draft, wire-program, encoder-input,
raw-preview, raw-encoder, raw-text candidate, raw-artifact, and comparison
JSON artifacts with presence, size, non-empty, disk content digest,
generated-content digest, digest algorithms, and a
`matchesExpectedContentDigest` boolean. That lets property
replay and direct-emitter experiments verify the exact intermediate
lowering artifacts they are comparing against, while still keeping
`rawZkirEmitted: false`.
It also records a versioned `directZkirHandoffStatus` summary for the
current final handoff stage, `experimental-raw-artifact`. This summary
is derived from the same comparison rows but deliberately does not
require Compact-managed reference artifacts: it reports whether each
direct-eligible circuit has reached draft, wire-program, raw-preview,
raw-encoder, raw-text-candidate, final raw-artifact, sidecar-integrity,
raw-artifact boundary-metadata, and payload-digest-integrity readiness,
and it summarizes raw-artifact rejection/display diagnostic counts.
It also mirrors the final raw-artifact validation aggregates from
`contract.direct-zkir-raw-artifact.json`, including
`rawArtifactStatus`, `directRawArtifactEmitted`,
`directRawArtifactReadyForHandoff`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestsComplete`,
`directRawArtifactPayloadDigestsMatchRawEncoder`,
`directRawArtifactSourceInstructionRefCount`,
`directRawArtifactWireProgramSourceInstructionRefCount`,
`directRawArtifactSourceInstructionRefsComplete`, and
`directRawArtifactSourceInstructionRefsMatchWireProgram`.
Pure circuits can therefore be
`ready-for-experimental-handoff` even when `directZkirComparisonStatus`
is still `waiting-for-managed-runtime-reference`; ineligible circuits
remain `no-direct-eligible-circuits` or carry per-circuit
`directReadyForHandoff: false`.
It also records a compact `directZkirComparisonStatus` manifest summary
pointing at `contract.direct-zkir-comparison.json`, with the comparison
status, `rawZkirEmitted` flag, eligible/proof circuit lists, top-level
`comparisonSummary`, and per-circuit condensed `comparisonResult` rows.
Tooling can therefore discover direct-vs-managed readiness and
match/mismatch outcomes from the primary manifest before loading the
full comparison artifact.
For encoder-ready direct circuits, `generatedArtifacts.directZkir` also
lists `direct-zkir/raw-preview/<circuit>.zkir.preview` text, map, and
program sidecars, and `directZkirRawPreviewFileStatus` records each
sidecar's preview file, line-map file, and structured-program file
presence, size, non-empty state, disk content digest, generated-content
digest, digest algorithms, and disk-vs-generated digest match boolean.
The same ready direct circuits also list
`direct-zkir/raw-encoder/<circuit>.zkir.encoder.json` handoff sidecars,
and `directZkirRawEncoderFileStatus` records each sidecar's presence,
size, non-empty state, disk content digest, generated-content digest,
digest algorithms, and disk-vs-generated digest match boolean.
Ready direct circuits continue through raw-text candidate and final
experimental raw-artifact sidecars; `directZkirRawTextCandidateFileStatus`
and `directZkirRawArtifactFileStatus` record text/map sidecar presence,
size, non-empty state, disk content digest, generated-content digest,
digest algorithms, and disk-vs-generated digest match boolean. The final
raw-artifact file-status rows additionally include `sourceBoundary`,
`rawArtifactBoundaryMetadataPresent`,
`rawArtifactPublicInputBoundaryCount`, and
`rawArtifactReturnBoundaryPresent`, plus
`rawArtifactRejectionPointCount` and
`rawArtifactDisplayDiagnosticCount`. They now also echo the final
raw-artifact payload/source-reference gates as
`rawArtifactPayloadDigestCount`,
`rawArtifactPayloadDigestsComplete`,
`rawArtifactPayloadDigestsMatchPayloads`,
`rawArtifactPayloadDigestsMatchRawEncoder`,
`rawArtifactSourceInstructionRefCount`,
`rawArtifactWireProgramSourceInstructionRefCount`,
`rawArtifactSourceInstructionRefsComplete`,
`rawArtifactWireProgramSourceInstructionRefsComplete`, and
`rawArtifactSourceInstructionRefsMatchWireProgram`, so manifest-only
consumers can check the final handoff sidecars, ABI-boundary gate,
payload/source-ref integrity, and local diagnostic count before
reopening the full raw-artifact or comparison JSON. Circuits blocked
before the relevant stage do not produce
sidecars.
Midnight compile
output is directory-shaped: `--stdout` and `-o -` fail cleanly with
`MIDNIGHT-OUTPUT-001` rather than raising an internal exception.
Toolchain invocation can now use explicit backend parameters for tests/embedding,
`CABOL_MIDNIGHT_COMPACT` for a `compact compile` style command,
`CABOL_MIDNIGHT_COMPACTC` for a `compactc` style command, or automatic
`PATH` discovery; `CABOL_MIDNIGHT_SKIP_COMPACT` still skips invocation
before command discovery. Before invoking the selected main tool command,
CABOL records best-effort `versionProbes` for the Compact
compiler/language/ledger/runtime version contract: `compact` commands are
queried with `compact compile --version`,
`compact compile --language-version`, `compact compile --ledger-version`,
and `compact compile --runtime-version`, while `compactc` commands are
queried with `compactc --version`, `compactc --language-version`,
`compactc --ledger-version`, and `compactc --runtime-version`. Probe
failures are recorded as
`unavailable` metadata instead of turning an otherwise valid artifact
generation into a CABOL failure. A successful language-version probe
below CABOL's generated Compact requirement, currently
`pragma language_version >= 0.23`, fails the managed handoff before
`compact compile` or `compactc` runs because the toolchain cannot be
trusted to compile the generated source surface. Nonzero main
`compact compile` and `compactc` invocations also carry the same
best-effort version probes in their failed toolchain manifests, so stale
compiler or language support remains visible when artifact generation
itself failed.
The main artifact manifest and proof artifact index also expose this
source contract as structured `compactSource` metadata, including the
`contract.compact` path, rendered language pragma, pragma requirement
spelling, and normalized language-version requirement used by the
compatibility check.
They also expose `directZkirBoundaryArtifact` plus an embedded
`directZkirBoundary` object with the same non-official proof-boundary
JSON written to `contract.direct-zkir-boundary.json`, so proof runners
can inspect public inputs, ledger read/write boundaries, witness
callbacks, and return metadata without scraping the full manifest or
reopening the side artifact.
The `proofPlan` itself now also projects those typed boundary rows and a
local proof template, so a proof runner that starts from
`contract.proof-artifacts.json` can inspect the public argument boundary,
ledger read/write boundary, witness callback boundary, return boundary,
phase-specific local inputs (`entryArguments`, `ledgerSnapshots`, and
`witnessReturns`), and proof outputs (`ledgerWrites` and `returnValue`) for
each circuit without first walking the embedded direct-boundary object.
A zero exit code from Compact is not
enough for success: CABOL always verifies that managed compiler metadata and
contract/API artifacts exist at the documented paths:
`compiler/contract-info.json`, `contract/index.js`,
`contract/index.d.ts`, and `contract/index.js.map`, and each required
file must be non-empty. CABOL also parses `compiler/contract-info.json`
and verifies that its keys/string values mention every exported circuit,
observed witness callback, and public ledger field from the lowered IR,
catching stale wrapper outputs or placeholder metadata while remaining
tolerant of Compact schema changes.
When proof artifacts are required, CABOL also verifies that every circuit in
`proofCircuits` has both generated circuit IR files (`.zkir` and
`.bzkir`) under `zkir/` and generated `.prover` / `.verifier` key files
under `keys/`, and every required proof artifact must be non-empty. All
observed paths are recorded in `generatedArtifacts`, the expected
per-circuit proof files are recorded in `proofArtifactStatus`, and CABOL
reports `MIDNIGHT-TOOLCHAIN-FAILED` if a wrapper exits successfully
without producing those required artifacts.
Exported circuits that do not touch ledger state set
`proofArtifactsRequired` to `false`, record `proofCircuits: []`, and may
compile successfully without `zkir/` or `keys/` outputs, even when they
are ordinary witness-callback circuits rather than pure circuits. They
still require the managed `compiler/` and `contract/` files above. The ABI metadata is
the handoff point for local input/proof adapters and property replay:
fixed-width public arguments and witness returns expose
`exactByteLength`, so an overwide value can be rejected as
`MIDNIGHT-SIZE-001` before proof construction rather than being silently
truncated or misclassified as a contract rejection. The Midnight library
now includes an input-adapter validator over the lowered IR: entry-point
public arguments and witness callback returns are checked before proof
construction, with ordinary `PIC X(N)` byte values rejecting overwide
inputs, `OCTET-VECTOR LENGTH N` values requiring exactly `N` bytes,
`Uint<N>` ABI slots accepting only non-negative integer values, and
scalar `Field` slots accepting only decimal strings in the pinned
Compact v1 field range; raw `USAGE DATA` slots retain the non-empty
data-payload path. Complete ledger-state snapshots can also be validated
against `LEDGER-STORAGE`,
and local proof runners can validate only the entry-specific ledger reads
projected into `proofPlan.localProofInputs.ledgerSnapshots`.
Both paths cover `MAP-OF` entries whose keys and values are checked
against their declared byte/integer/data domains before proof
construction.
Focused MZK-B coverage now also exercises read-only per-entry `MAP-OF`
ledger snapshots for missing snapshot rows, duplicate normalized names,
wrong key/value domains, overwide byte keys, negative unsigned map
values, and duplicate map keys, all as `input-adapter` failures rather
than proof or on-chain failures.
The validator has phase-aware entry points for property replay and local
proof tooling: entry arguments and ledger snapshots are classified as
`input-adapter` failures, while witness callback returns are classified
as `proof-setup` failures. Existing plain diagnostic entry points remain
available as a projection of the same checks.
Proof-runner replay validation now consumes those witness-return ABI rows
directly: expected callback rows match by `callbackCompactName` or
`callbackSourceName`, replay names normalize COBOL hyphens and Compact
underscores together, raw witness values are checked against
`returnType` / `returnBoundaryKind` / `returnExactByteLength` /
`returnByteLengthPolicy`, redacted `valueRef` handles are accepted only
for witness returns, and missing, extra, duplicate, wrong-domain,
overwide, or valueless witness rows are local `proof-setup` replay
validation failures before proof generation.
Proof-setup range diagnostics redact the raw private witness value before
the phased diagnostic is returned or serialized: public entry-argument
range errors may still include the supplied public value, but witness
return range errors report only that a supplied private value is outside
the expected range.
The input adapter can now validate directly from ABI JSON as well as
from the lowered IR. `validate_entry_arguments_from_abi`,
`validate_ledger_snapshots_from_abi`, and
`validate_witness_return_from_abi` accept either the full
`contract.midnight-abi.json` object or an extracted `inputAdapterContract`
object and enforce the same missing, unexpected, duplicate, type, size,
range, vector-count, map key/value, and private witness redaction rules
with phase-aware diagnostics. This closes the MZK-B ABI negative
fixture gate: replay/proof tooling no longer needs Compact source text
or lowered IR to validate the local boundary contract. Generated
property replay files and randomized replay scenarios remain future
MZK-P work, but the first generated Midnight replay-schema property now
keeps the proof-runner replay artifact contract, including stable
top-level replay shape status, section-shape status, shape rows, and
normalized verifier-result fields, under the generated property harness
across static readiness, untrusted successful replay, verified successful
replay, verified scalar disclosed-write replay, verified exact
byte-vector disclosed-write replay, verified scalar Field
disclosed-write replay, verified scalar read-only ledger replay, verified
byte-vector read-only ledger replay, verified static vector read-only
ledger replay,
verified fixed-byte constant replay, verified Boolean value constant
replay, verified scalar Field constant replay, verified source-level
constant-only `Uint<64>` arithmetic replay,
verified exact `Bytes<32>` identity replay generated from
`PURE-IDENTITY-OFFICIAL`, verified exact `Bytes<5>` identity replay
generated from `PURE-IDENTITY-BYTES5-OFFICIAL`, verified `Uint<64>`
identity replay generated from `PURE-IDENTITY-UINT-OFFICIAL`,
verified scalar Field identity replay generated from
`FIELD-IDENTITY-OFFICIAL`, verified scalar Boolean identity true/false
replay generated from `BOOLEAN-IDENTITY-OFFICIAL`, scalar ledger snapshot
overflow rejection, byte-vector ledger snapshot exact-width rejection,
scalar Field identity over-modulus
rejection, scalar Field wrong-domain replay rejection, scalar Boolean
identity wrong-domain replay rejection, overwide public-input rejection,
invalid replay JSON, non-object top-level replay JSON, missing required
`entryArguments`, proof-output circuit mismatch, verifier-output circuit
mismatch, schema-valid verifier rejection, verifier success alias
conflict, and non-Boolean verifier success alias rejection. The Field
identity success, over-modulus, and wrong-domain replay cases now compile
the generated canonical `PIC 9(78) USAGE IS COMPUTATIONAL-X` source and
derive replay contract assertions from the generated model contract
instead of the former handwritten `ZK-FIELD-ELEMENT` fixture. The Boolean
identity true/false and wrong-domain replay cases do the same for
canonical `PIC BOOLEAN` source and the generated
`BOOLEAN-IDENTITY-OFFICIAL` contract. The same generated replay-schema
property now pins proof-runner machine diagnostic row identity across
success, untrusted success, input-adapter, proof-output, verification,
verifier-reject, contract-reject, and replay-coverage scenarios, and
requires the manifest and proof-index machine summaries to project the
same rows exactly. Production `cabol replay` now enforces those generated
proof-runner wrapper projections too: wrapper files report
`exactReplay: true` only when the embedded raw replay artifact and both
embedded manifest/proof-index machine summaries agree on status, phase,
code, outcome, diagnostic count, and diagnostic rows. The production
replay validator also recomputes generated invalid-profile
`replayPayload` SHA-256 digests and rejects tampered payload digests.
Production `cabol replay` now also exact-checks generated invalid
map-evidence payloads. `payloadKind: "map-abi-contract"` rebuilds the
canonical `LEDGER-MAP-LOOKUP` ABI, applies the persisted ABI contract
mutation, reruns replay-input validation, and compares the persisted
machine diagnostic row and ABI/evidence digests.
`payloadKind: "map-proof-spoof"` rebuilds the same ABI/replay input,
injects the forbidden proof-semantic section or field from the replay
payload, and requires the adapter to reject it while keeping supplied
proof material redacted. `payloadKind: "map-lookup-fail-closed"`
remains exact for membership-miss, omitted selected-key-row,
missing selected-key boundary, missing map boundary, missing-snapshot,
duplicate-normalized-key, selected-key unfingerprintable, missing map
value, missing selected-value boundary, selected-value boundary mismatch,
selected-value wrong-domain, selected-entry material mismatch, and
malformed membership proof contract cases.
`payloadKind: "map-proof-output"` rebuilds the canonical
`LEDGER-MAP-PROOF-OUTPUT` ABI, proof-runner output contract, and
proof-output artifact, reruns proof-output validation, and compares the
persisted machine diagnostic row and artifact digests for all eight
canonical map output failures: missing `mapLedgerWrites`, missing map
write row, missing/duplicate `writeEventId`, missing key, missing value,
numeric value payload, and duplicate normalized key.
`payloadKind: "direct-emitter"` reruns the official-direct emitter over
the persisted encoder input and compares the blocked status, validation
status, issue reasons, encoder-input digest, and artifact-json machine
diagnostic row.
The current `--count 56` generated invalid replay directory has 122
supported/valid files; production replay reports 86 exact files and 36
generic files, with all generated map ABI contract, map proof-spoof, map
lookup fail-closed, direct-emitter, and map proof-output files
exact-checked.
Production `cabol replay` now exact-checks generated direct-comparison
wrappers too: wrapper files report `exactReplay: true` only when the
embedded raw `contract.direct-zkir-comparison.json` is self-consistent and
`manifest.directZkirComparisonStatus` exactly matches the backend
summary projection recomputed from that raw artifact, including machine
diagnostics and per-circuit projected results. The validator also binds
the wrapper scenario name to the raw comparison state/result/provenance
contract and exact-checks the top-level
`manifest.officialDirectComparisonGate`. It rejects tampered
direct-comparison manifest projections, top-level gate projections, and
scenario names. Raw `contract.direct-zkir-comparison.json` artifacts
from the generated direct-comparison matrix now also report
`exactReplay: true` when the artifact is self-consistent and matches
exactly one known comparison scenario; valid but unknown or ambiguous raw
comparison artifacts remain generic. Raw
`contract.midnight-proof-runner-replay.json` artifacts from the generated
proof-runner matrix now also report `exactReplay: true` when they are
self-consistent and, for generated raw files, carry a
`propertyReplay.scenario` marker that matches the known scenario
expectation. The full generated proof-runner replay directory contains
78 wrappers and 78 raw artifacts; production replay reports 156 exact
files and zero generic entries. Raw artifacts without the generated
scenario marker still use shape-only matching and can remain generic
when redaction leaves duplicate shapes. Production replay rejects
tampered generated wrapper/raw scenario markers instead of downgrading
them to valid generic replays. Raw exact recognition now includes
generated source-level `INSPECT ... TALLYING`, the four
straight-line runtime `STRING` / `UNSTRING` delimiter and pointer
contracts, `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL`,
`PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`,
`PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`,
`PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`, and
`PURE-CONSTANT-CONCAT-OFFICIAL`, plus
`BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, and
`MAP-LEDGER-WRITE`, `PURE-BOOLEAN-BINARY-OFFICIAL`, and
`PURE-FIELD-EQUALITY-OFFICIAL`, `PURE-VECTOR-LENGTH-OFFICIAL`,
`PURE-VECTOR-INCLUDES-OFFICIAL`, `PURE-UINT-VECTOR-INCLUDES-GENERATED`,
`PURE-VECTOR-INDEX-OFFICIAL`, and `PURE-UINT-VECTOR-INDEX-GENERATED`.
The production replay
summary JSON now also carries additive file-count aliases (`supportedFileCount`,
`validFileCount`, `invalidFileCount`, `skippedFileCount`,
`unsupportedFileCount`, and `totalFileCount`) plus `exactReplayCount` and
`genericReplayCount`, so CI and tooling can consume exact/generic replay
coverage without re-scanning the `files` array. Raw proof-runner
self-consistency now
rejects contradictory top-level versus `machineStatus` success, gate, and
promotion fields and inconsistent digest-binding completeness. The
typed generated model
skeleton also exists for PBT-C,
canonical model invariants exist for PBT-D, and the first PBT-E positive
renderer/parser-roundtrip slice is in place for the Cardano scalar,
Midnight pure-hash, Midnight scalar disclosed ledger write, Midnight
exact byte-vector disclosed ledger write, Midnight scalar Field disclosed
ledger write, Midnight exact byte-vector, `Uint<64>`, scalar Field, and
Boolean `FUNCTION IDENTITY` assignment-return, Midnight scalar,
byte-vector, and static vector read-only ledger, Midnight fixed-byte
constant return, and
Midnight Boolean value constant return generated models. The first
deterministic
PBT-F invalid-profile renderer and ABI-boundary scenario slice now exists
as `generated-model-invalid-renderers`: it covers missing/unknown target,
rejected `PLUTUS-UPLC-V3`, old hash `CALL`, implicit witness `USING`,
reversed disclosure, mixed byte/scalar storage sugar, overwide public
entry arguments, overwide ledger snapshots, and overwide witness returns.
The invalid replay-file guard now persists typed ABI-boundary descriptors
for entry arguments, ledger snapshots, witness returns, and map
snapshots, and verifies those descriptors against
`inputAdapterContract` before adapter/proof-setup validation. It also
constructs current invalid scenario replay payload rows and persisted
boundary summaries from the selected ABI row contracts before invoking
the adapter validator; model fixtures only provide deterministic
byte/scalar/duplicate profiles. Replay input rows record the split with
`boundaryContractSource: "inputAdapterContract"` and
`payloadProfileSource: "generatedModel"`, and ordinary ABI row selection
fails on missing or ambiguous names instead of falling back to model
declaration names. The replay assertion rechecks those rows, turning
no-truncation, byte/scalar preservation, witness redaction, unsigned
minimum, and map duplicate-key expectations into generated replay
evidence. The same ABI-row selection discipline now applies to normal
generated proof-runner replay-schema inputs for pure, ledger-read,
ledger-write, group-leaf, witness, exact byte-vector/`Uint<64>`/Field/
Boolean identity, and
bulletin-board bundle scenarios. The stable read-only ledger payloads are
now owned by typed generated scenarios, not only scenario-name replay
tables: scalar success, scalar overflow, byte-vector success, short
byte-vector snapshot, and qualified group-leaf success all render replay
rows from `Generated_model.scenario.inputs` plus the ABI contract. The
same is now true for the disclosed ledger-write replay successes:
scalar `passing_value = 7`, exact byte-vector `passing_key`
(`000102...1f`), and scalar Field `passing_field = 42` live in typed
`Generated_model.scenario` inputs while the ABI contract keeps owning row
names, entry sections, compact types, boundary kinds, and proof-output
ledger-write rows. The
same is now true for the exact `Bytes<32>` identity entry-argument
success/short-input pair, the exact `Bytes<5>` identity entry-argument
success, the `Uint<64>` identity entry-argument
success/negative/overflow trio, the scalar Field identity
success/over-modulus/wrong-domain trio, and the Boolean identity
true/false/wrong-domain trio: replay rows still select names, sections,
and boundary kinds from `inputAdapterContract`, but payload values and
expected local failure phases are typed scenario data. The same is now
true for the witness-hash disclosure replay pair: the 32-byte
`get_local_witness` success payload and the 31-byte proof-setup
short-return failure live in typed `Generated_model.scenario` inputs,
remain marked private, and are rendered through the ABI witness-return
row rather than a scenario-name payload table. The four
straight-line runtime `STRING`/`UNSTRING` delimiter and pointer replay
successes now follow that path as well: delimiter bytes, public sources,
and pointer integers come from `Generated_model.scenario.inputs`, while
the ABI contract remains authoritative for compact names, sections,
types, and boundary kinds. The same model-owned replay discipline now
covers the four current generated map-boundary replay preflight cases and
their generated map-boundary failure artifacts for the current `MAP-OF`
replay families. `Generated_model.map_boundary_replay_case` owns the
source declaration, compact map name, expected key/value boundary kinds,
and canonical two-entry public ledger-snapshot scenario; the harness
still derives the ABI `mapBoundary` rows and runs the adapter checks.
Wrong-domain key/value components, short fixed-byte key/value
components, bad integer/Field ranges, and duplicate selected keys are
serialized as typed `value.mapEntries` ledger snapshots, validated
against ABI `mapBoundary` rows, exact-checked by
`generated-model-invalid-replay-file`, and byte-exact under
`generated-model-invalid-replay-determinism`. The wider invalid replay
directory now contains 122 replay files at `--count 56`, including these
20 generated map-boundary component failures, the fourteen canonical map
lookup fail-closed fixture classes, and the eight generated
map-proof-output schema/event/key/value artifacts. This remains replay
and input-adapter/proof-output hardening only; it does not promote map
lookup membership or read-modify map output semantics.
It also covers the pure-hash public-entry replay payloads:
`successful-replay` and `verified-success` carry the exact 32-byte
`passing_secret`, and `overwide-public-input` carries the one-byte-long
variant that still fails in `input-adapter` with `MIDNIGHT-SIZE-001`.
Proof-output, verifier-output, verifier-reject, and contract-reject
mutation scenarios alias the generated `verified-success` payload; only
their runner mutation expectations remain harness-owned. The same
model-owned replay discipline
now covers the zero-input constant/unit replay scenarios:
`verified-byte-constant-success`,
`verified-boolean-value-constant-success`,
`verified-field-constant-success`,
`verified-uint64-constant-arithmetic-success`,
`verified-unit-exit-success`, and `verified-unit-goback-success` all
carry `inputs = []` in typed `Generated_model.scenario` records, while
their compiled ABI remains the source of contract/circuit metadata and
proof-output rows. The same model-owned replay discipline
now covers the source-level fixed-byte public-entry success family:
`STRING ... DELIMITED BY SIZE` concat, exact `LENGTH OF`, `SLICE-BYTES`,
one-byte indexed read, `INSPECT ... REPLACING` ALL/FIRST/LEADING, and
`INSPECT ... TALLYING` all carry their public replay payloads as typed
`Generated_model.scenario.inputs`; ABI rows still select compact names,
sections, boundary kinds, compact types, and payload shapes. The model
value domain now includes a
decimal-text integer payload for cases such as the `Uint<64>` overflow
string `18446744073709551616`, where using the host OCaml `int` would
lose the actual boundary shape. Richer value generation and expected
proof-output family breadth remain PBT-H work. Positive
proof-runner outputs for the current replay-schema matrix now derive
required return and ledger-write rows from `proofPlan.localProofOutputs`,
and replay
assertions compare `proofRunnerOutputValidation` against
`proofRunnerOutputContract` instead of scenario-name tables; deterministic
model fixtures still provide scalar, byte, Boolean, Field decimal-text,
and wrong-domain adapter payload profiles, and
structured map proof-output row generation is now covered by a generated
replay-schema preflight for disclosed map assignment, `ADD`, and
`SUBTRACT` contracts across declared `BYTESTRING`, `INTEGER`, and `DATA`
map key/value boundary families. The eight preflight rows are now
`Generated_model.map_write_proof_output_case` fixtures, so their case IDs,
target/backend mode, source declaration/rendering text, operation,
read-modify status, promotion policy, key/value domains, boundary kinds,
payload shapes, and redaction policy are validated before source is
rendered. The preflight derives
`mapLedgerWrites` rows from `proofPlan.localProofOutputs`, validates them
against the standalone `proofRunnerOutputContract`, and asserts the
operation/source-operation, read-modify flag, optional operator, declared
key/value boundary kind, redacted payload shape, blocked map-output
semantics, duplicate-key policy, and semantic digest metadata. Read-modify
map rows now type their expected proof-output value by the declared map
element type instead of the intermediate arithmetic expression fallback,
and the generated preflight asserts the bound old-value/evidence status,
required lookup/membership evidence list, synthesized lookup-evidence
binding fields, promotion blocker, and IrSource blocker on the ABI
input contract, output contract row, and redacted validation row.
Broader map proof-output scenario generation, map lookup/update proof
semantics, exact generated scenario/model/ABI/artifact replay beyond
`cabol replay` source diagnostics and the current map-evidence
input-adapter families, shrink integration, and official map-output
promotion remain blocked on MZK-K/MZK-L semantics.
Parser-owned target/disclosure failures now carry machine-readable
parser diagnostic codes (`CABOL-TARGET-MISSING`,
`CABOL-TARGET-UNKNOWN`, `CABOL-TARGET-UNSUPPORTED`, and
`CABOL-DISCLOSURE-DIRECTION`), and LSP parser diagnostics surface those
codes. MZK-P is still blocked on broader positive renderers beyond the
current pure-hash, scalar/exact byte/scalar Field disclosed-write,
exact byte-vector, `Uint<64>`, Field, and Boolean identity
assignment-return, scalar/byte-vector ledger-read, fixed-byte constant,
and Boolean value
constant cases,
broader randomized scenario/ABI value generation, positive scenario
families, exact generated scenario/model/ABI/artifact replay-runner
extraction beyond `cabol replay` source diagnostics and the current
map-evidence input-adapter families, and full
semantic/backend property layers; invalid replay artifact determinism is
now covered by the generated-property harness. The same harness now has
an opt-in `midnight-proof-runner-replay-determinism` guard for the
positive proof-runner replay matrix: it runs the replay-schema generator
twice with the same seed/count into separate directories and compares
normalized wrapper/raw replay JSON, redacting generated temp paths,
commands, and path-derived digest fields. This complements the byte-exact
invalid replay determinism guard; it is intentionally not part of the
default `all` run because it duplicates the expensive proof-runner
replay-schema matrix.
The LSP compile preview path is now target-aware: `cabol.compileToUplc`
rejects `MIDNIGHT-ZKIR-V1` documents with a target diagnostic, while
`cabol.compileToMidnight` returns `backendMode:
experimental-direct-handoff`, the versioned `backendModePolicy` JSON,
rendered Compact, Midnight IR JSON, standalone Midnight ABI JSON,
proof-plan JSON, the direct-ZKIR plan JSON, proof-boundary JSON, draft
instruction JSON, wire-program JSON, encoder-input JSON, the typed
official-direct emitter model JSON, the typed official-direct emitter
map JSON, validator-gated official-text candidate JSON including
deterministic official-text AST metadata,
raw-preview JSON,
in-memory raw-preview map/program sidecars,
raw-encoder JSON and sidecars, raw-text-candidate JSON and text/map
sidecars, direct raw-artifact JSON and artifact/map sidecars, the
direct-ZKIR comparison JSON, and Midnight diagnostics without invoking
Compact or writing ZKIR/key artifacts. The proof-plan preview contains
the same `localProofInputs` / `localProofOutputs` templates as the
filesystem manifest. The ABI preview contains the same
`cabol-midnight-abi-v1` / schema-version-3 `contractInterface`,
`inputAdapterContract`, `declarationAbi`, and `proofPlan` payload that
filesystem compiles write to `contract.midnight-abi.json`. The LSP
response now also carries `midnightPreviewSummary`, a compact
`cabol-lsp-midnight-preview-summary` JSON payload that names the ABI,
proof plan, manifest, diagnostics, direct-ZKIR, proof-artifact index,
proof-runner replay, raw sidecar directories, and official proof
artifact directory; projects backend readiness; records that filesystem
artifacts and official toolchain invocations did not run in preview
mode; exposes preview sidecar counts; and surfaces both diagnostics and
direct-comparison machine diagnostic rows without returning private
values. The success and error response objects both include the same
direct-ZKIR and ABI keys, including `midnightAbi`,
`midnightPreviewSummary`, `proofPlan`, `directZkirBoundary`,
`directZkirOfficialEmitter`, `directZkirOfficialEmitterMap`, and
`directZkirOfficialText`, so editor clients can keep a stable preview
schema while surfacing parse or target errors. The direct-ZKIR
comparison preview now treats generated
sidecars as in-memory artifacts, records `source: "in-memory"` sidecar
status rows, verifies their digests without touching the filesystem, and
now emits top-level `machineDiagnostics` / `machineDiagnosticCount`
parity with the filesystem comparison artifact before waiting for
managed Compact runtime/ZKIR references when those references have not
been generated. Code lenses choose the preview
command from `COMPILER-TARGET`. Direct-emitter unsupported rows now
carry machine-readable `failurePhase: "emitter-unsupported"`,
deterministic `MIDNIGHT-DIRECT-*` diagnostic codes, public redaction
metadata, source locations, target/backend/contract/circuit/artifact
context, and per-reason diagnostic rows in the direct plan readiness
object and per expression/operation `emitterSupport`. Statement
expressions use the statement source location, and parsed child
expressions inherit the parent expression location. The draft and
blocked encoder-input handoff preserve the same emitter-support payload,
so replay and workflow tooling can classify unsupported intrinsics or
opaque expression fallback without parsing `unsupportedReasons` strings
alone.

Remaining Midnight lowerer gaps are still explicit diagnostics rather
than silent miscompiles: `PERFORM VARYING` with private or non-integer
runtime `FROM` / `BY`, private runtime `UNTIL`, body effects outside
the supported set, or private/unsupported runtime-controlled exit
branches; `PERFORM UNTIL` with private runtime conditions, body effects
outside the supported set, static non-termination, or
private/unsupported runtime-controlled exit branches. The supported
bounded dynamic body set is public runtime `IF`, ordinary `EVALUATE`, or
`EVALUATE MATCHING` branches containing guarded ledger disclosure,
disclosed ledger arithmetic updates, including materialized local
`OCCURS` key/source reads, local integer updates, valid local
`SET condition-name TO TRUE` assignments, `MOVE CORRESPONDING` local or
disclosed-ledger group expansion, public `DISPLAY` including
materialized local `OCCURS` reads, local `MOVE` / `SET` / `ADD` /
`SUBTRACT` / `COMPUTE` reads from materialized local `OCCURS` tables,
deterministic Data-destructuring `CALL "data-constr-*"` assignments with
`RETURNING` targets and literal field indexes, exact-width
`STRING ... DELIMITED BY SIZE` local byte assignments, fixed-byte
`UNSTRING` local byte assignments with optional `WITH POINTER`, fixed-byte
`INSPECT TALLYING` local counter assignments, materialized local
`OCCURS` table `INSPECT TALLYING` counter assignments, fixed-byte
`INSPECT REPLACING` local byte assignments, active-guarded
`REJECT-TRANSACTION`, or `EXIT PERFORM`. Map
`PERFORM VARYING ... IN`
still checks the named item before rejecting iteration: working-storage
and witness `MAP-OF` declarations report `MIDNIGHT-MAP-003`, non-map
names report a precise `MIDNIGHT-MAP-004`, and ledger/linkage `MAP-OF`
iteration reports `MIDNIGHT-MAP-004` because the current Compact target
has explicit-key `Map` lookup plus ledger insert but no CABOL-specified
bounded entry materialization model. Unknown-width
`STRING` delimiter scans, bounded-dynamic-loop runtime delimiter or
pointer combinations whose finite prefix/write widths cannot fit the
target or whose target/pointer has no current or deterministic default
local fallback value,
bounded-dynamic-loop `UNSTRING` forms whose target/pointer/counter has
no current or deterministic default local fallback value, unknown-width `UNSTRING`
sources/delimiters, dynamic table-value array modeling for `SEARCH` or
bounded dynamic-loop `OCCURS` reads when table values are not
materializable as static/default values, stable public runtime, or
captured local snapshot expressions, and nested `EXIT PERFORM` with
private or otherwise unsupported runtime exit control.
Checked-in Midnight goldens now pin the privacy bulletin board's CABOL
source, Midnight IR JSON, and generated Compact source under
`test/golden/midnight/privacy_bulletin_board/`, plus a pure deterministic
hash commitment circuit under `test/golden/midnight/pure_hash_commitment/`.
The pure-circuit golden has no ledger storage, witness callback, or
disclosure write, so it is the first stable comparison fixture for a
later direct raw-ZKIR emitter. The manifest now marks its `commit`
circuit as direct-ZKIR eligible, and witness-only callback sink circuits
can also be direct-ZKIR eligible as `impure-witness-runtime` handoff
rows. The privacy bulletin-board `post_message` and `clear_message`
circuits now reach the experimental direct raw-artifact handoff as
proof-required circuits with witness callback, ledger read, ledger
write, and local proof input/output boundary metadata. When
Compact-managed `.zkir` / `.bzkir` files plus prover/verifier keys are
present, the direct comparison layer can compare both bulletin proof
circuits against the managed text `.zkir` references; otherwise it waits
for managed proof ZKIR references. Read-only ledger circuits and simple
disclosed ledger-write circuits may also be direct-ZKIR eligible when
their ledger reads/writes are represented as public proof-boundary
inputs/outputs.
CABOL also emits `contract.direct-zkir-plan.json`, a
plan-only JSON operation graph for eligible direct circuits that records
top-level candidate and emitter-readiness aggregates:
`eligibleCircuits` / `eligibleCircuitCount` retain the
direct-eligibility result, while
`emitterReadyCircuits`, `emitterReadyCircuitCount`,
`emitterBlockedCircuits`, and `emitterBlockedCircuitCount` distinguish
which candidates are actually ready for the current raw-emitter
subset. This matters for pure but unsupported expressions such as unknown
function calls: they remain eligible candidates, but are explicitly
emitter-blocked before raw-preview or raw-encoder handoff.
The plan also records
public inputs, working constants, a per-circuit value table with
public-input / constant / working roles, storage, Compact types, and
constant payloads, assignment/return operations with stable operation
IDs, flattened `operationOrder`, a flat `operationTable`, branch child
IDs for `if` operations, expression-ID reads, explicit value read/write
edges, a typed `valueFlow` table keyed by operation ID with
role/storage/type/constant metadata for value reads and writes,
per-operation and per-expression emitter-support metadata, a per-circuit
`emitterReadiness` summary listing supported / unsupported operation and
expression IDs for the planned raw-emitter subset, expression
dependencies, a per-circuit expression order, a
complete expression table with stable expression IDs and explicit
child-expression IDs, structured expression nodes for references,
literals, fixed-width `pad(N, "...")` byte literals, and
typed `Bytes[...]` concatenations including empty `Bytes[]`, bounded
`slice<N>(expr, offset)` byte slices, finite conditional
`condition ? then : else` expressions,
unary boolean negation `!(expr)`, deterministic `data_constr_*` helper
calls, `map.lookup(key)` expressions, `persistent-hash`, top-level
`binary-op` nodes for arithmetic, comparison, and boolean operators
emitted by CABOL, including left/right operand types, node-specific
argument / component / source / condition / then / else / operand / map
/ key / left / right expression IDs, unary operand types, and
conditional condition/branch types. Nested child payloads inside
expression nodes and operation payloads are shallow expression references
(`id`, source, Compact text, and type) rather than recursively embedded
expression-table rows; the expression table remains the authoritative
graph. This keeps runtime-pointer `STRING` plans from ballooning while
preserving explicit child IDs for draft/wire/raw handoff stages.
Skipped circuits now include a
structured `blockedPlan` instead of only a reason list: the blocked plan
keeps the same values, expression table, operation table, value-flow
edges, and `emitterReadiness` summary, but marks the circuit ineligible
and records stable blocker reasons. Unsupported effect operations are
represented explicitly as typed `map-insert` or disclosure assignment
rows with blocker reasons such as `ledger-state` and
`disclosure-boundary`, so future raw-ZKIR work can target concrete
missing boundaries rather than opaque skipped names. Witness callbacks
are also represented explicitly as typed `host-call` rows; the
operation shape is now structurally supported by the experimental
direct emitter. A callback whose return is a witness-storage sink can be
direct-eligible, and privacy-validated later reads of that witness value
remain local proof inputs instead of `witness-storage` blockers.
Unsupported callback shapes still block with `witness-callback`.
Non-disclosure `map-insert` rows and disclosed
ledger map writes are now supported by the experimental direct handoff
through the raw-artifact stage; non-disclosed ledger map writes and
invalid disclosure shapes remain blocked by ledger/disclosure boundary
reasons rather than by the map operation shape alone. Pure
`REJECT-TRANSACTION CODE` statements are
represented as supported direct `reject` operations with code/reason
payloads, and public `DISPLAY` statements are represented as supported
direct `display` diagnostic/no-op operations with message-expression
payloads.
The plan sets
`rawZkirEmitted: false`; direct
raw-ZKIR emission remains deferred behind Compact-generated reference
artifacts. CABOL also writes `contract.direct-zkir-boundary.json`, a
proof-boundary artifact for every exported Midnight circuit, including
circuits that are not eligible for the current direct-emitter
subset. It records public argument boundaries, ledger-state and
witness-storage declarations, proof-required circuit names, direct
eligible circuit names, per-circuit ledger reads/writes, witness
callbacks, disclosure moves, rejection points, display diagnostics,
return boundary metadata, and the same direct ineligibility reasons used
by the plan. This is the first direct-ZKIR-owned artifact shaped around
the public/private proof boundary rather than the pure expression
encoder path; it still keeps `rawZkirEmitted: false` and
`directEmitterAvailable: false`. CABOL also writes
`contract.direct-zkir-draft.json`, a
draft-only instruction artifact derived from the direct plan for
eligible direct circuits and from each skipped circuit's `blockedPlan`.
It records `draftOnly: true`, `rawZkirEmitted: false`,
the source plan name, topological `expressionEvaluationOrder`,
`expressionInstructionOrder`, normalized expression instructions for
references/literals/fixed-width padded byte literals/binary
ops/typed byte concatenations including empty vectors/bounded byte
slices/finite conditionals/unary boolean negation/deterministic
`data_constr_*` helper calls/map lookups/`persistent-hash`, plus
generic Compact-style `function-call` rows that preserve function names,
argument expression IDs, argument types, and known cryptographic result
types such as `sha_256(source_value : Bytes<32>) : Bytes<32>`.
The intentionally narrow generic no-op helper `identity<T>(x)` is also
direct-ready when it has exactly one argument and the argument type is
exactly `T`, for supported direct scalar/byte domains such as
`Boolean`, `Uint<64>`, `Field`, and `Bytes<N>`. Known typed
cryptographic function calls proceed through the supported direct
handoff path only when their arity matches the known signature;
malformed known calls such as `sha_256(a, b)` stay structured but block
with `unsupported-function-call-arity`; known calls with non-byte
arguments, or mismatched identity arguments such as
`identity<Bytes<28>>(x : Bytes<32>)`, block with
`unsupported-function-call-argument-type`, while arbitrary function
calls remain blocked with `unsupported-function-call`. The official
IrSource candidate layer is stricter than the typed handoff: known
cryptographic helper rows such as `sha_256(...)` and BLS12-381 helper
rows remain deferred with
`official-irsource-crypto-helper-semantics-not-pinned:<name>` until the
official helper semantics are pinned, while arbitrary non-identity calls
keep `official-irsource-function-call-unsupported:<name>`.
At source level, COBOL-85-style `FUNCTION SHA-256(...)`, `SHA2-256`,
`SHA3-256`, `BLAKE2B-256`, `BLAKE2B-224`, `KECCAK-256`, and the
ed25519/ECDSA/Schnorr verifier families now lower with exact result
types and pre-handoff diagnostics: malformed signatures report
`MIDNIGHT-INTRINSIC-002`, and wrong assignment result widths report
`MIDNIGHT-TYPE-001`. Source-level direct-handoff coverage now includes
`FUNCTION IDENTITY(...)` as a type-inferred no-op checked copy that
renders to the internal `identity<T>(x)` direct expression,
the `FUNCTION SHA2-256(...)`, `FUNCTION SHA3-256(...)`, and
`FUNCTION KECCAK-256(...)` aliases, `FUNCTION BLAKE2B-224(...)`
assigned to `OCTET-VECTOR LENGTH 28`, and bare Boolean verifier
conditions, including
`IF NOT FUNCTION VERIFY-ED25519(PK, MSG, SIG) ...`,
`VERIFY-ECDSA-SECP256K1-SIGNATURE(...)`, and
`VERIFY-SCHNORR-SECP256K1(...)`, flowing through the direct plan and
experimental direct raw-artifact handoff. Pure
source-level fixed-byte `INSPECT ... TALLYING` over public linkage bytes
now reaches the same handoff path: the Compact bounded-slice count
expression is represented as direct `slice`, `conditional`, and
`binary-op` expression rows and packages into the experimental direct
raw-artifact stage without falling back to opaque Compact text.
Source-level pure `SEARCH` and `SEARCH ALL` over statically counted
local `OCCURS` tables also reach the final handoff as unrolled direct
`branch`, `assign`, `return`, and `binary-op` rows without emitting raw
Compact array access. The Midnight IR now records source-level synthetic
search indexes, and the direct plan models explicit `SEARCH ... VARYING
name`, declared `INDEXED BY` names, and compiler-default `<table>-IDX`
names as synthetic `occurs-index` working `Uint<64>` values.
The fixed pure branch-selection subset for those SEARCH shapes now also
reaches official IrSource readiness by recursively lowering nested branch
trees into `cond_select` rows for selected working assignment results;
dynamic SEARCH table materialization remains source-shape blocked.
Source-level `LENGTH OF` over fixed public bytes also reaches the
experimental direct raw-artifact stage as a typed `length-property`
expression with the receiver's exact `Bytes<N>` type. Source-level
fixed-byte indexed reads now reach the same path: `PIC X(N)` /
`Bytes<N>` source operands read with CABOL's 1-based `NAME(index)`
syntax lower through a public range guard plus zero-based Compact
`Bytes<N>[Uint<64>]` access, and the direct handoff preserves the
structured `index-access`, assignment, branch, rejection, and return
rows without falling back to opaque Compact text. The exact public
`OCTET-VECTOR LENGTH N` one-byte indexed-read fixture now also promotes
through official IrSource and verified replay. Source-level
`LINKAGE SECTION` elementary `OCCURS N TIMES` declarations now lower as
public `Vector<T>` circuit arguments, while `WORKING-STORAGE OCCURS`
keeps the materialized local table model. This lets source conditions
such as `ALLOWED-KEYS CONTAINS ACCOUNT-KEY` lower to
`allowed_keys.includes(account_key)` with a direct `includes-call`
expression row, typed `Vector<Bytes<N>>` receiver metadata, matching
needle type checks, and raw-artifact-ready branch/reject/return rows.
For static `Vector<Bytes<N>>` receivers with matching `Bytes<N>` needles
and static `Vector<Uint<64>>` receivers with matching `Uint<64>`
needles, that row now also reaches the official IrSource success subset
in return/return and one-return/one-reject authorization branch shapes:
vector elements and the needle are scalarized into fixed-byte or 8-byte
integer chunks, each element comparison is field-wise, the result is
bound as a Boolean `includes-call-output`, and the reject authorization
arm lowers to an official assertion.
Source arithmetic such as `LENGTH OF ALLOWED-KEYS` renders as
`allowed_keys.length` and reaches the same direct handoff as a typed
`length-property` row over `Vector<Bytes<N>>`.
Source reads such as `ALLOWED-KEYS(INPUT-IDX)` also lower through this
public vector path: CABOL's 1-based index is guarded with
`OCCURS-INDEX-RANGE`, Compact receives a zero-based `Vector<T>[index]`
read, and the direct handoff preserves typed `index-access`,
assignment, branch, rejection, and return rows without falling back to
opaque Compact text. For static `Vector<Bytes<N>>` and
`Vector<Uint<64>>` receivers with a `Uint<64>` index, that row now also
reaches the official IrSource success subset: the public vector is
scalarized into repeated fixed-byte or 8-byte integer chunks, the index
is range-asserted, element selection is emitted as field-wise `test_eq`
/ `cond_select` muxes, and the selected value is bound as an
`index-access-output`. Source-generated
`(input_idx - 1)` is recognized only as CABOL's one-based index adapter;
general unsigned subtraction remains outside this promotion. Verified
official-direct lifecycle promotion now covers the source-level vector
indexed-read fixture, and malformed replay inputs with a negative
`input_idx` fail in the input adapter before proof generation.
The proof-boundary metadata records the vector kind, element type, and
`OCCURS` count, and the local input adapter validates supplied vector
arguments recursively, including exact occurrence count and element
width. Separately, source-level `GOBACK RETURNING OCCURS(runtime-index)`
over statically materialized local `WORKING-STORAGE OCCURS` tables now
reaches verified official-direct replay promotion through finite
`conditional` selection, range assertions, and a scalar return output;
this is local table materialization, not public `Vector<T>` scalarization.
Source-level
exact-width `STRING ... DELIMITED BY SIZE` now reaches the same handoff
as direct `bytes-concat` plus padded byte literals. Source-level
fixed-width runtime `STRING ... DELIMITED BY operand` now reaches the
same handoff when the target width determines the required first
delimiter position: the plan preserves the delimiter guard as `slice`,
`binary-op`, `unary-op`, branch/reject, assignment, and return rows
through the final experimental raw-artifact stage. Source-level
runtime `STRING ... WITH POINTER` over public pointer inputs now reaches
the same handoff as guarded pointer/delimiter finite selection with
`conditional`, `slice`, `binary-op`, `unary-op`, assignment, reject, and
return rows while keeping the direct-plan JSON compact and allowing the
filesystem compile path to package the full direct artifact set without
re-rendering the direct chain for every sidecar and manifest check.
Runtime `STRING ... WITH POINTER` now also reaches official IrSource
promotion for the bounded straight-line fixed-width subset. The emitter
preserves byte-exact concat partitions when needed and canonicalizes
constant conditional arms so pointer-selected branches have compatible
IrSource field layouts. Dynamic-loop pointer forms remain blocked by the
dynamic source-shape blockers.
Source-level
fixed-width runtime `UNSTRING ... DELIMITED BY ...` followed by byte
reconstruction reaches it as guarded `slice`, `binary-op`, `reject`, and
`bytes-concat` rows. Runtime `UNSTRING ... WITH POINTER` now promotes
for the bounded straight-line fixed-width split/reconstruction subset,
including byte-exact concat result partitions such as `[1, 2]`. Both
promoted delimiter-only and bounded pointer runtime forms now have
generated model/renderer/parser-lowerer/replay ownership in addition to
focused backend coverage. Source-level fixed-byte
`INSPECT ... REPLACING` over
public linkage bytes also reaches the handoff as bounded `slice`,
`conditional`, `binary-op`, and `bytes-concat` rows.
Source-level ordinary `EVALUATE` over public values now reaches the same
handoff path for pure circuits with literal `WHEN`, `WHEN ... THRU ...`
range branches, comparison `WHEN` branches, and `WHEN OTHER` fallback.
Range branches lower through Compact as parenthesized boolean expressions
such as `(mode_in >= 2 && mode_in <= 4)`; the direct plan now splits
those by operator precedence so `&&` owns the two comparison children,
instead of misclassifying the right comparison as an operand and blocking
the enclosing `IF`.
Source-level statically bounded `PERFORM VARYING` and `PERFORM UNTIL`
over public/local integer state now reach the same handoff path for pure
circuits after Compact unrolling: the direct plan sees ordinary local
assignment rows, typed `binary-op` additions, and the final `return`,
with no opaque Compact expression fallback.
Source-level `GOBACK RETURNING OCCURS(runtime-index)` over materialized
local `OCCURS` tables now reaches the same handoff path for pure
circuits: the public range check is preserved as a branch plus
`OCCURS-INDEX-RANGE` rejection, and the selected value is preserved as a
finite `conditional` expression feeding the direct `return`.
Source-level `IF OCCURS(runtime-index) = value` over materialized local
`OCCURS` tables now reaches the same handoff path for pure circuits: the
range guard and explicit rejection remain structured, the branch
condition keeps the finite table-selection `conditional` plus comparison
`binary-op`, and each branch assignment feeds the direct `return`.
Source-level arithmetic statements over materialized local `OCCURS`
tables now reach the same handoff path for both COMPUTE-from-table and
ADD-from-table forms: the public index range guard remains a branch plus
`OCCURS-INDEX-RANGE` rejection, the table read remains a finite
`conditional`, the arithmetic stays a typed `binary-op`, and the
assignment plus public return value are accepted by the experimental
direct raw-artifact stage without Compact fallback.
Source-level dynamic-index writes into materialized local
`WORKING-STORAGE OCCURS` tables now also reach the experimental direct
raw-artifact stage for pure circuits. The lowerer materializes one
per-slot snapshot assignment, the direct plan recognizes those
compiler-generated `<table>__occurs_<slot>_snapshot_<n>` names as typed
synthetic `occurs-snapshot` working values, and later dynamic reads of
the updated table remain structured `conditional` expressions over those
snapshot bindings instead of falling back to Compact text or blocking as
unknown assignment targets.
`persistentHash<T>(value)` expressions are direct-ready only when the
type-argument count matches the argument count, at least one argument is
present, every type argument is fixed `Bytes<N>`, and every argument has
exactly the matching fixed byte type. Quoted Compact byte literals are
typed by decoded payload width, so `"domain"` is `Bytes<6>` rather than
an assumed `Bytes<32>` and can satisfy a
`persistentHash<[Bytes<6>, Bytes<32>]>` argument check. The same decoded
literal value and exact expression type are preserved through
`draft.expr.bytes-literal`, `wire.expr.bytes-literal`,
`encode.expr.bytes-literal`, preview payload summaries, and raw-text
candidate rows, then copied into the final experimental direct
raw-artifact rows and map sidecars with payload digest checks. Malformed hashes
block with
`unsupported-persistent-hash-arity`,
`unsupported-persistent-hash-type-argument`, or
`unsupported-persistent-hash-argument-type`. Fixed-width
`pad(N, "...")` byte literals are direct-ready only when `N >= 0` and
the payload length is at most `N`; malformed padded literals block with
`unsupported-pad-bytes-width` or
`unsupported-pad-bytes-payload-width`. The official IrSource writer now
also rechecks the required `literalWidth` payload against the output
`Bytes<N>` type and fails closed with
`official-irsource-pad-bytes-literal-width-mismatch` when they diverge.
`Bytes[...]` concatenations are direct-ready only when every spread
component has a fixed `Bytes<N>` type; empty `Bytes[]` remains ready,
while malformed concatenations block with
`unsupported-bytes-concat-component-shape` for non-spread component
items or `unsupported-bytes-concat-component-type` for spread components
whose type is not fixed bytes.
When the concat result is checked against a fixed-width target, exactly
one component may receive the remaining width from the target context.
That component can be a direct `data_constr_field_bytes(...)` extraction
or another expression that becomes fixed-width after recursive target
typing, such as a conditional whose branch extracts a Data byte field.
The rule remains deliberately narrow: two unknown components, a negative
remaining width, or an expression that cannot prove the requested
`Bytes<N>` type still block direct emission instead of guessing.
Bounded slices are direct-ready only for fixed byte sources and
non-negative literal ranges inside the source width; malformed slices
stay structured but block with `unsupported-slice-call-shape`,
`unsupported-slice-width-shape`, `unsupported-slice-dynamic-offset`,
`unsupported-slice-offset-shape`, `unsupported-slice-source-type`,
`unsupported-slice-width`, `unsupported-slice-offset`, or
`unsupported-slice-bounds`. A syntactically complete slice call followed
by an outer index or binary operator is not itself malformed; the parent
expression owns the outer shape and the slice remains a typed child.
Map lookups are direct-ready only when the receiver is a declared
`MAP-OF` value and the key type matches the declared map key type;
otherwise they stay structured but block with
`unsupported-map-lookup-receiver` or `unsupported-map-lookup-key-type`.
The declared key type is also a target-typing context for nested byte
expressions, so a `MAP-OF BYTESTRING` lookup key can preserve a
fixed-width `Bytes<32>` concat around `data_constr_field_bytes(...)`
rather than defaulting the helper to `Bytes<32>` before the concat width
is known.
Collection helper expressions are direct-ready only for their typed
collection domains: `.length` accepts fixed `Bytes<N>` and `Vector<T>`,
`.includes(value)` accepts `Vector<T>` with a matching `T` value, and
indexed reads accept `Vector<T>[Uint<64>]` or fixed
`Bytes<N>[Uint<64>]`. Malformed collection helpers stay structured but
block with `unsupported-length-receiver-type`,
`unsupported-includes-receiver-type`,
`unsupported-includes-needle-type`,
`unsupported-index-access-receiver-type`, or
`unsupported-index-access-index-type`.
The official IrSource subset is narrower than this direct-handoff
surface: vector length over static public vectors, static
`Vector<Bytes<N>>.includes(Bytes<N>)` /
`Vector<Uint<64>>.includes(Uint<64>)` /
`Vector<Field>.includes(Field)` /
source-level `PIC BOOLEAN` `Vector<Boolean>.includes(Boolean)`, and static
`Vector<Bytes<N>>[Uint<64>]` /
`Vector<Uint<64>>[Uint<64>]` /
`Vector<Field>[Uint<64>]` /
source-level `PIC BOOLEAN` `Vector<Boolean>[Uint<64>]` reads are
promoted. Direct static public `Vector<Bytes<N>>`, `Vector<Uint<64>>`,
`Vector<Field>`, and source-level `PIC BOOLEAN` `Vector<Boolean>`
returns now emit candidate-ready IrSource text/map rows by scalarizing
the counted public vector into repeated fixed-byte, 8-byte integer,
native 32-byte Field, or one-bit Boolean fields and emitting one return
output per scalarized field, and the straight `GOBACK RETURNING
ALLOWED-KEYS` public byte-vector fixture plus the straight `GOBACK
RETURNING NUMBERS` integer-vector fixture plus the straight `GOBACK
RETURNING FIELD-VALUES` Field-vector fixture plus the source-level
`PIC BOOLEAN` `Vector<Boolean>` return fixture now have
verified proof-runner replay promotion with `returnOccursCount` /
`occursCount` metadata on the return boundary. Packed
public-input byte-split slices for fixed public bytes are also promoted
for the one-byte and first multi-byte static cases, including
`SLICE-BYTES(1, 1, SOURCE-VALUE)` and `SLICE-BYTES(2, 2,
SOURCE-VALUE)`, and runtime public fixed-byte one-byte indexed reads are
promoted. Public fixed-byte concat is promoted for byte-split-only
layouts such as `Bytes<2> + Bytes<3> -> Bytes<5>` carried as
`[1, 1, 1, 1, 1]`, and local/literal fixed-byte concat is promoted only
when every component is compile-time fixed bytes and the concat can fold
to one constant `Bytes<N>` output, such as `"AB" || "CDE" -> "ABCDE"`.
Mixed constant/public fixed-byte concat now also promotes when the
public runtime components are already byte-split and the remaining
components are compile-time fixed bytes, such as `"AB" || PART-B`.
Copy-only local chains such as `FUNCTION IDENTITY(PART-A)` followed by
`MOVE ... TO LEFT-COPY` may also preserve a public byte-split layout into
concat when every downstream consumer is byte-split safe. Dynamic/private
slices, true byte packing, non-copy local packed concat requiring runtime
recombination, Data vectors, nested/private/dynamic vectors, broader
Field scalarization, broader vector returns, and general vector
scalarization still fail closed.
For `.includes(value)`, the receiver's `Vector<T>` element type is a
target-typing context for the needle. That lets vector membership guards
use narrowed byte-field extractions such as
`allowed_fragments.includes(data_constr_field_bytes(raw, 0))` when
`allowed_fragments` is `Vector<Bytes<N>>`.
Operator expressions are direct-ready only for their typed operand
domains: unary `!` requires `Boolean`, conditionals require a `Boolean`
condition and matching branch types, boolean binary operators require
two `Boolean` operands, arithmetic and ordering operators require two
`Uint<64>` operands, and equality operators require equal `Boolean`,
`Uint<64>`, `Field`, or fixed `Bytes<N>` operands. Malformed operator
expressions stay structured but block with
`unsupported-unary-operand-type`,
`unsupported-conditional-condition-type`,
`unsupported-conditional-branch-type`,
`unsupported-binary-boolean-operand-type`,
`unsupported-binary-numeric-operand-type`,
`unsupported-binary-equality-operand-type`, or
`unsupported-binary-operator`.
The official IrSource scalar binary subset is stricter than raw
direct-handoff readiness. Boolean `&&` / `||`, scalar equality /
inequality, and unsigned comparisons now check payload-vs-wire type
consistency before emission; equality requires matching promoted scalar
types and a Boolean result, comparisons require matching unsigned
operands and a Boolean result, and all Boolean results must occupy a
single IrSource field. Malformed rows block with explicit
`official-irsource-binary-op-*` reasons instead of emitting a
best-effort `test_eq` / `less_than` over merely same-width fields.
Native scalar Field equality is included only for public
`COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` operands and emits `test_eq`
plus `not` for inequality over the one-slot `[32]` Field layout; raw
`USAGE DATA` fields remain blocked.
Literal-only `Uint<64>` arithmetic operators (`add` / `+`, `subtract` /
`-`, `multiply` / `*`, and `divide` / `/`) now fold to exact immediate
rows when both operands are compile-time uint literals and the result
fits the unsigned 64-bit range. Underflow, overflow, and divide-by-zero
fail with dedicated constant-arithmetic blockers. The first verified
official-direct replay fixture for that row family uses synthetic
Midnight IR to preserve a `wire.expr.binary-op` `add` over two
`wire.expr.uint-literal` producers, emits
`binary-op-constant-fold-output`, and validates the folded scalar return
boundary under the proof runner, including the structured proof-output
status, expected return count, observed return count, and circuit match.
Parsed source-level `COMPUTE RESULT-VALUE = 1 + 2` folds before direct
emission to a zero-input `wire.expr.uint-literal` /
`uint-literal-output` path and now has verified replay evidence for the
resulting `load_imm` return.
Runtime/nonconstant
`Uint<64>` arithmetic still fails closed with
`official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:<op>`
instead of the generic binary-op fallback outside the narrow
guard-pinned small positive literal-delta add/subtract paths.
The increment path now has generated model, positive-renderer,
parser/lowerer-intent, replay-schema, replay-file, and replay-determinism
coverage for `IDX-RANGE` / `idx=2` returning `3`; the decrement path now
has the same generated model, positive-renderer, parser/lowerer-intent,
replay-schema, replay-file, replay-determinism, and production exact raw
replay coverage for `IDX-RANGE` / `idx=2` returning `1`, plus focused
Midnight source coverage for `idx` constrained to `1..3` returning
`idx - 1` and a wide-range fail-closed fixture. A focused 2026-07-08
emitter follow-up generalizes the same finite mux to positive literal
deltas, with source and generated replay coverage for `IDX + 2`,
`2 + IDX`, and `IDX - 2` under `idx` constrained to `2..4`. The generated
property matrix owns `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL` and
`PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL` with `idx=4` returning
`6`, plus `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL` with `idx=2`
returning `0`, including ABI-derived public `idx : Uint<64>` replay
rows, proof-output return rows, replay determinism, and production
wrapper/raw exactness. Broader bounded unsigned overflow/range semantics
remain unpinned. The
compiler-generated `(index - 1)` shape for source `OCCURS` reads remains
a separately admitted subtract adapter; ordinary runtime subtraction is
limited to that adapter and the guard-pinned positive literal-delta shape.
Bounded increment promotion is limited to compiler-known counters and the
guard-pinned positive literal-delta shape.
Internal target-typing hints now recurse through already-supported
operator nodes before readiness is checked. A fixed-width byte equality
such as `data_constr_field_bytes(raw, 0) != expected` therefore keeps
its inferred `Bytes<N>` helper type when it appears under `!`, `&&`,
`||`, or inside a conditional guard expression, rather than only when it
is the top-level `IF` condition. This propagation does not make unknown
operator families ready; malformed operands still report the same
operator-specific blockers.
Deterministic `data_constr_*` helper calls are direct-ready only for
their validated source-lowering shapes; wrong arity blocks with
`unsupported-data-constr-call-arity`, wrong subject/index types block
with `unsupported-data-constr-argument-type`, and nonliteral or negative
field indexes block with `unsupported-data-constr-field-index`. Byte
field extraction also requires an explicit fixed-width context; an
uncontextualized `data_constr_field_bytes(...)` expression, for example
as a bare `.length` receiver, remains structured but blocks with
`unsupported-data-constr-byte-width-context` instead of assuming
`Bytes<32>`. The direct plan now carries target-type hints for
source-lowered `data_constr_field_bytes(...)` expressions, so byte field
extraction into `PIC X(N)` / `Bytes<N>` storage keeps the target width
through plan, draft, wire, encoder, raw-text, and experimental direct
raw-artifact handoff. Source-level coverage includes pure
`EVALUATE MATCHING` tag dispatch returning a `Bytes<2>` extracted field.
The draft also records operation `instructionOrder`, normalized draft opcodes such as
`draft.assign-expression` and `draft.return-expression`, source
operation IDs, expression-read IDs, typed value reads/writes, a
deterministic `wireTable`, expression child input wires, value
dependency wires, collection/byte operand type metadata, assignment
source expression input wires, assignment target value output wires,
return expression input wires, per-instruction expression/value input
wire IDs, per-instruction value output wire IDs, and aggregate
input/output wire IDs. Skipped circuits stay in `skippedCircuits`, but
now include a
`blockedDraft` object with `draftReady: false`, the same deterministic
wire/instruction tables, direct `draft.reject` rows for supported pure
rejection assertions, typed `draft.host-call` rows for witness/host
callbacks, and typed `draft.map-insert` rows for map writes.
Read-only ledger-state references now remain draft-ready because they
are public proof-boundary inputs. Non-disclosure map inserts and
disclosed ledger map inserts can now be draft-ready; map inserts that
write ledger state without disclosure or disclose to non-ledger maps keep
the circuit blocked through `emitterReadiness` reasons such as
`ledger-state` or `disclosure-boundary`. Operation rows are now
type-gated as well:
local assignments require a known target and exact source/target type
equality, `IF` conditions must be `Boolean`, value returns must match
the expression, statement, and circuit return types, unit returns require
`[]`, and non-disclosure map inserts require a declared `MAP-OF`
receiver plus matching key/value types. Malformed operations stay
structured but block with `unsupported-assignment-target`,
`unsupported-assignment-type`, `unsupported-if-condition-type`,
`unsupported-return-value-type`, `unsupported-return-circuit-type`,
`unsupported-return-unit-circuit-type`,
`unsupported-map-insert-receiver`, `unsupported-map-insert-key-type`, or
`unsupported-map-insert-value-type`. Host calls are structurally
supported operation rows. A callback returning into witness storage is
eligible as a proof-setup input, and later privacy-validated
witness-storage reads remain in the direct handoff as local proof input
wires. Callbacks with witness-tainted arguments and callbacks without a
typed return sink still keep the circuit out of the direct handoff. This
is an
emitter-shaped comparison artifact, not official Midnight ZKIR. CABOL
also writes `contract.direct-zkir-wire-program.json`, an internal
wire-program artifact derived from draft-ready direct circuits and blocked
drafts for skipped-circuit diagnostics. It records
`artifactKind: cabol-internal-wire-program`, `officialZkir: false`,
`rawZkirEmitted: false`, emitted `wireProgramCircuits`, skipped
circuits, blocked skipped-circuit `blockedWireProgram` rows when
available, each ready circuit's typed `wireTable`, public-input /
ledger-read / witness-callback argument / witness-callback return /
constant / working wire groups, witness-storage wire rows, return wire IDs,
expression and operation instruction orders, and normalized wire opcodes
such as
`wire.expr.persistent-hash`, `wire.expr.function-call`,
`wire.assign`, `wire.return`, `wire.host-call`, and `wire.map-insert`
while retaining each source
draft instruction. The artifact now records
top-level and per-circuit `wireValidation` objects with
`readyForEncoder`, `supportedWireOpcodes`, `resolvedWireReferences`,
instruction counts, `unsupportedWireOpcodes`, and
`unknownWireReferences`; a draft-ready circuit with any
`wire.unsupported:*` opcode or `wire-unknown:*` reference now reports
the specific aggregate status
`blocked-by-wire-unsupported-opcodes`,
`blocked-by-wire-unresolved-references`, or
`blocked-by-wire-unsupported-opcodes-and-unresolved-references`, with
`direct-wire-unsupported-draft-opcode` /
`direct-wire-unresolved-reference` failure codes and top-level row
counts. `blocked-by-wire-validation` remains only the fallback status
for a blocked validation state without one of those known row families.
This moves CABOL closer to a direct
emitter without claiming official Midnight ZKIR or replacing
Compact-generated `.zkir` / `.bzkir` artifacts. CABOL
also writes
`contract.direct-zkir-encoder-input.json`, a normalized encoder-facing
handoff derived from the validated internal wire program. It strips
source draft instruction bodies while keeping compact
`sourceInstructionRef` pointers back to
`contract.direct-zkir-wire-program.json`. Each pointer carries the
source instruction ID plus an md5 digest of the original full
`sourceInstruction` object, so downstream direct emitters can verify the
handoff without embedding debug-heavy instruction bodies. The artifact
also records ordered wires, public-input / ledger-read / constant /
working wire IDs, witness-callback argument wire IDs,
witness-callback return wire IDs, witness-storage wire rows, return wire
IDs, normalized wire opcodes, input/output wire IDs, and
expression/operation identity metadata.
Skipped circuits with blocked wire programs now also carry
`blockedEncoderInput` rows marked `blockedForRawEncoder: true`; these
rows normalize the same instructions and payloads for comparison/replay,
but they do not enter `encoderInputCircuits` and do not trigger raw
sidecar emission. Each normalized instruction may now carry an
`encoderPayload` object containing the opcode-specific data needed by a
future raw encoder: hash type arguments and argument/input wires,
reference source wires, assignment target/type metadata, return
expression/type metadata, literal/operator payloads, slice bounds,
branch condition expression input wires plus operation IDs, data-constr
call argument types/payloads, map-lookup map/key types and payloads,
length/includes receiver and
needle types, binary operand types, unary operand types, conditional
child types, indexed receiver/index types and payloads, bytes-concat
component types, generic function-call names and argument types/wires,
display message expression input wires, assignment source expression
input wires, assignment target value output wires, return expression
input wires, host-call targets/argument expression input wires/returning
value output wires, map-insert key/value expression IDs plus resolved
key/value expression input wire IDs and disclosure metadata, and common
expression/value dependency wire IDs.
Unknown generic function calls assigned into a typed target now retain the
contextual result type in the direct plan/encoder path while still
failing closed under `unsupported-function-call`; the generated-property
harness has a focused `poseidon_hash(source_value)` fixture that checks
the structured `wire.expr.function-call` opcode, function name, argument
expression/input-wire IDs, output wire ID/type, stable
`MIDNIGHT-DIRECT-UNSUPPORTED-FUNCTION-CALL` diagnostic, absence of
`compact-expression-fallback`, and `rawZkirEmitted: false`. Opaque
compact-expression rows that are not recognized as references, literals,
function calls, map lookups, data-constr calls, byte operations, vector
operations, conditionals, or binary/unary operators now fail closed under
the named `unsupported-compact-expression-shape` blocker and stable
`MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE` diagnostic rather
than recording a generic fallback marker; the focused
`source_value::opaque` generated fixture asserts the plan and
encoder-input projections.
The full `sourceInstruction` debug body remains in the wire-program
artifact; later handoff layers carry only the compact reference.
It also records top-level and per-circuit `encoderInputValidation`
objects with `readyForRawEncoder`, known-wire and supported-opcode
booleans, `payloadsComplete`, instruction/wire counts, and explicit
unknown-wire / unsupported-opcode / `missingPayloadFields` lists. Ready
circuits appear in
`encoderInputCircuits`; the artifact remains non-official and keeps
`officialZkir: false` and `rawZkirEmitted: false`.
CABOL also writes
`contract.direct-zkir-raw-preview.json`, an experimental text-preview
artifact derived from the validated encoder input. It emits deterministic
preview text only for circuits whose encoder-input validation reports
`readyForRawEncoder: true` as top-level raw-preview circuits; read-only
ledger circuits can now reach this stage and the preview text includes a
`ledger-reads [...]` boundary line. Simple disclosed ledger-write
circuits can now reach this stage too, with preview text that includes
`ledger-writes [...]` boundary lines and final experimental raw-artifact
metadata for the ledger-write proof output. The official IrSource
candidate now emits `output` rows for scalarized ledger-write assignment
fields and records `ledger-write` output metadata in the candidate map;
proof-runner output contracts and scoped structured ledger-write output
validation are also present for scalar, exact fixed-byte, and
straight-line scalar Field disclosed-write replay. The `DISCLOSE source
TO target` alias path now has focused direct-handoff coverage for scalar
and exact `Bytes<32>` writes.
Configured fake-Compact byte-reference comparison fixtures now also cover
that subset as comparison-plumbing evidence, and verified
official-direct promotion now covers canonical scalar, exact `Bytes<32>`,
and straight-line scalar Field `MOVE ... WITH DISCLOSURE` fixtures.
Independent
real-Compact semantic comparison, branch/path runtime write semantics,
and promoted map-output semantics remain MZK-L work, but path-sensitive
non-map ledger writes now preserve branch-arm path metadata, selected
same-target-set exhaustive public `IF` writes promote with field-wise
`cond_select` ledger outputs for `Uint`/`Boolean`/native scalar Field
targets and exact fixed-byte target sets, and
unsupported path-sensitive non-map writes fail closed under
`block-path-sensitive-ledger-writes-v1` before proof-runner invocation.
Disclosed
`MAP-OF` insert events now have a structured
`map-ledger-write` contract with stable `writeEventId`, compact
`mapWrite`, `localProofOutputs.mapLedgerWrites`, and
`proofRunnerOutputContract.mapLedgerWrites` rows. Proof-output validation
now validates the `mapLedgerWrites` section by `writeEventId` plus
key/value payload shape while keeping map writes separate from scalar
`ledgerWrites`. The rows now also classify plain assignment versus
disclosed `ADD`/`SUBTRACT` read-modify-write operations and fail closed
for duplicate normalized map output keys. Read-modify rows carry explicit
old-value/evidence requirements and blockers for `mapLookupEvidence`,
`map-lookup-selected-value-proof-input`, `map-lookup-membership-proof`,
and `map-lookup-selected-value-membership-binding`. Plain assignment insert rows now
use `promoted-map-output-insert-v1` and
`accept-structured-map-insert-outputs-v1`; read-modify-write map updates
still fail closed under `blocked-map-output-semantics-not-lowered` rather
than promoted to official map update semantics.
Straight-line distinct-leaf `MOVE CORRESPONDING ... WITH DISCLOSURE`
group writes now have verified official-direct promotion evidence beyond
the earlier direct-handoff ordering checks: the proof-output contract and
redacted validation rows preserve ordered `ledger_dst_beta`,
`ledger_dst_alpha` ledger-write outputs in the manifest, proof index, and
standalone replay artifact. Repeated disclosed writes are preserved as
ordered `ledgerWriteEvents` metadata with scalar same-field duplicates
rejected before proof-runner invocation rather than promoted official
semantics.
Witness-callback circuits whose callbacks have typed witness-storage
return sinks can now reach this stage as well. The full privacy bulletin
board reaches raw-preview,
raw-encoder, raw-text candidate, and final experimental raw-artifact
handoff for both `post_message` and `clear_message`; when the Compact
toolchain is not invoked or proof artifacts are absent, comparison still
waits for managed proof ZKIR references instead of claiming byte
equivalence.
The artifact records `rawPreviewEmitted`, `rawPreviewCircuits`,
top-level `rawPreviewValidation`, per-circuit wire/instruction counts,
`rawPreviewPath`, `rawPreviewNonEmpty`, `rawPreviewByteLength`,
`rawPreviewDigest`, `digestAlgorithm`, `rawPreviewProgramValidation`,
top-level `rawPreviewProgramComplete`, `rawPreviewProgram`, and the
preview text for ready direct circuits. `rawPreviewProgram` is a
machine-readable per-instruction stream with line numbers,
`previewOpcode`, input/output wire IDs, payload summaries, and the
compact `encoderPayload`; rows also carry an
`encoderPayloadDigest` / `encoderPayloadDigestAlgorithm` pair so
comparison tooling can detect opcode-payload drift without diffing the
full nested JSON. `rawPreviewProgramValidation` records the
expected instruction count, actual program row count, required-field
coverage, line-number alignment, encoder-payload presence, payload
summary presence, and any missing row fields, so a later raw encoder can
fail on structured metadata drift before consuming preview rows. Preview
instruction lines use that same
encoder-input payload to append deterministic operation summaries such as
`persistent-hash<...>(...) -> wire`, `assign target:type = expr`, and
`return type expr`, so the sidecar is closer to a raw-encoder stream than
a generic wire dump while still remaining non-official. The top-level
`rawPreviewFiles` list records the sidecar paths written under
`direct-zkir/raw-preview/`. Ready rows also carry `rawPreviewMapPath`,
`rawPreviewProgramPath`, top-level `rawPreviewMapFiles`, and top-level
`rawPreviewProgramFiles`. The JSON line-map sidecars map preview lines
back to wire IDs, instruction IDs, and payload summaries; the structured
program sidecars contain the standalone `rawPreviewProgram` stream.
Ineligible or blocked circuits keep null `rawPreviewPath`,
`rawPreviewMapPath`, and `rawPreviewProgramPath` values, do not create
sidecars, and may expose `blockedRawPreview` rows marked
`blockedForRawPreview: true` for comparison/replay. Those blocked rows
can include deterministic preview text and structured program rows, but
they do not enter `rawPreviewCircuits`, do not set `rawPreviewEmitted`,
and do not create sidecar files. The artifact still keeps `officialZkir: false` and
`rawZkirEmitted: false`. This is a direct-emitter boundary for ready
direct circuits, not an official Midnight `.zkir` replacement.
CABOL also writes
`contract.direct-zkir-raw-encoder.json`, an experimental machine-facing
handoff derived from the validated structured raw-preview program. It
emits canonical `rawEncoderProgram` rows only when a circuit's preview
program is complete, line-aligned, carries encoder payloads and payload
summaries, and uses supported preview opcodes. Each row preserves the
instruction ID, source preview line, wire opcode, preview opcode,
canonical `encoderOpcode` such as `encode.expr.persistent-hash` and
blocked `encode.expr.function-call`, input/output wire IDs, payload
summary, compact `encoderPayload`, and the same payload digest pair.
Ready circuits also get
`direct-zkir/raw-encoder/<circuit>.zkir.encoder.json` sidecars. The
artifact records `rawEncoderValidation`, per-circuit
`rawEncoderValidation`, `rawEncoderFiles`, and
`rawEncoderCircuits`. Skipped circuits with `blockedRawPreview` rows now
also carry `blockedRawEncoder` rows marked `blockedForRawEncoder: true`;
these rows preserve the same canonical `rawEncoderProgram` sequence for
comparison/replay, but they do not enter `rawEncoderCircuits`, do not set
`rawEncoderEmitted`, and do not create raw-encoder sidecars. Per-circuit raw-encoder validation now checks
opcode-specific `encoderPayload` fields as well as generic row-field
coverage, exposing `rawEncoderPayloadsComplete` and
`missingEncoderPayloadFields` before a circuit can be marked
`readyForRawEncoding`; it remains experimental and keeps
`officialZkir: false` and `rawZkirEmitted: false`.
CABOL also writes
`contract.direct-zkir-raw-text.json`, an experimental textual
candidate generated from the validated raw-encoder rows for ready direct
circuits. Ready circuits get
`direct-zkir/raw-text/<circuit>.zkir.candidate` sidecars with a
deterministic header (`experimental=true`, `official-zkir=false`,
`raw-zkir-emitted=false`), the source raw-encoder artifact name, and
one normalized instruction line per `rawEncoderProgram` row. They also
	get `direct-zkir/raw-text/<circuit>.zkir.candidate.map.json` sidecars
	that map candidate lines back to the raw-encoder row, source preview
	line, opcodes, wire IDs, payload summary, payload digest metadata, and
	the structured `encoderPayload` body. The artifact records
`rawTextCandidateValidation`, `rawTextCandidateFiles`,
`rawTextCandidateMapFiles`, `rawTextCandidateCircuits`, per-circuit
line/byte counts, md5 digest metadata, and the candidate text for ready
circuits. Its validation requires the source raw-encoder payloads to be
complete and carries `missingEncoderPayloadFields` forward so raw-text
readiness failures can distinguish malformed encoder payloads from text
rendering failures. Skipped circuits with `blockedRawEncoder` rows now
also carry `blockedRawTextCandidate` rows marked
`blockedForRawTextCandidate: true`; these rows preserve the deterministic
text candidate and raw-encoder source rows for comparison/replay, but
their candidate/map paths remain null, they do not enter
`rawTextCandidateCircuits`, and they do not create raw-text sidecars.
This is a compiler-development text candidate only; it keeps
`officialZkir: false` and `rawZkirEmitted: false` and is not submitted
or treated as Compact/Midnight `.zkir`.
CABOL also writes
`contract.direct-zkir-raw-artifact.json`, an experimental final
direct-emitter handoff for ready direct circuits. It copies each validated
raw text candidate to
`direct-zkir/raw-artifact/<circuit>.zkir.experimental`, writes a
`direct-zkir/raw-artifact/<circuit>.zkir.experimental.map.json`
sidecar, and records `directRawArtifactValidation`,
`directRawArtifactFiles`, `directRawArtifactMapFiles`,
`directRawArtifactCircuits`, byte/line counts, digest metadata, and
`directRawArtifactMatchesCandidateDigest`. The raw-encoder, raw-text
candidate, and final raw-artifact rows now carry the circuit's
`publicInputWireIds`, `publicInputWires`, `ledgerReadWireIds`,
`ledgerReadWires`, `ledgerWriteWireIds`, `ledgerWriteWires`,
`witnessCallbackArgumentWireIds`, `witnessCallbackArgumentWires`,
`witnessCallbackReturnWireIds`, `witnessCallbackReturnWires`,
`witnessStorageWires`, `returnWireIds`, and `returnWires`; the wire rows preserve
source/Compact names, type, storage role, and expression metadata from
the normalized wire table.
Final raw-artifact rows and their map sidecars also carry
`sourceBoundary`, `publicInputBoundaries`, `ledgerReadBoundaries`,
`ledgerWriteBoundaries`, `witnessCallbacks`, `proofRequired`,
`proofSurface`, `proofArtifactPolicy`, `returnBoundary`,
`localProofInputs`, and `localProofOutputs`, copied or derived from
`contract.direct-zkir-boundary.json`, so a consumer of the final
experimental handoff can recover boundary wires, ABI declaration shape,
proof/runtime classification, and the phase-qualified proof-runner
templates without reopening the boundary, proof-plan, raw-preview, or
encoder-input artifacts. They also carry boundary `rejectionPoints`,
`rejectionPointCount`, `displayDiagnostics`, and
`displayDiagnosticCount`, preserving local proof-failure and diagnostic
metadata alongside the exact experimental handoff artifact. The final
raw-artifact validation records
`directRawArtifactBoundaryMetadataPresent` and requires wire IDs, wire
rows, public-input, ledger-read, and ledger-write boundary declarations,
`witnessCallbacks`, proof-surface fields, `localProofInputs`,
`localProofOutputs`, witness callback wire-group fields, witness storage
wire rows, and return boundary metadata.
The direct comparison artifact, manifest handoff summary, and embedded
comparison summary now project that boundary footprint as
`rawArtifactProofRequired`, `rawArtifactProofSurface`,
`rawArtifactProofArtifactPolicy`,
`rawArtifactPublicInputBoundaryCount`,
`rawArtifactLedgerReadBoundaryCount`,
`rawArtifactLedgerWriteBoundaryCount`,
`rawArtifactWitnessCallbackCount`,
`rawArtifactWitnessCallbackArgumentWireCount`,
`rawArtifactWitnessCallbackReturnWireCount`,
`rawArtifactWitnessStorageWireCount`, and
`rawArtifactLocalProofEntryArgumentCount`,
`rawArtifactLocalProofLedgerSnapshotCount`,
`rawArtifactLocalProofWitnessReturnCount`,
`rawArtifactLocalProofLedgerWriteCount`, plus
`rawArtifactLocalProofReturnValuePresentCount` in aggregate summaries
and `rawArtifactLocalProofReturnValuePresent` in per-circuit rows, and
`rawArtifactReturnBoundaryPresentCount`, including blocked witness
circuits. The handoff summary also counts
`rawArtifactProvableZkirCircuitCount`,
`rawArtifactPureRuntimeCircuitCount`, and
`rawArtifactImpureWitnessRuntimeCircuitCount`, so proof-runner tooling
can triage proof vs runtime handoff shape without walking every embedded
raw-artifact row.
Per-circuit rows and the final map sidecar now also expose
`directRawArtifactPayloadDigestExpectedCount`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestsComplete`, and
`directRawArtifactPayloadDigestSequence`, derived from instruction
line-mapping rows. The top-level `directRawArtifactValidation` aggregates
those same counts across circuits with
`directRawArtifactPayloadDigestExpectedCount`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestCompleteCircuitCount`, and
`directRawArtifactPayloadDigestsComplete`. It also aggregates whether
the final candidate-map payload digests still match their carried
`encoderPayload` bodies with
`directRawArtifactPayloadDigestPayloadMatchCircuitCount` and
`directRawArtifactPayloadDigestsMatchPayloads`, and whether
the final candidate-map payload digest sequence still matches the source
raw-encoder rows with
`directRawArtifactPayloadDigestRawEncoderMatchCircuitCount` and
`directRawArtifactPayloadDigestsMatchRawEncoder`. The same top-level
validation now aggregates final boundary metadata and source-instruction
reference integrity with
`directRawArtifactBoundaryMetadataCompleteCircuitCount`,
`directRawArtifactBoundaryMetadataPresent`,
`directRawArtifactSourceInstructionRefCount`,
`directRawArtifactWireProgramSourceInstructionRefCount`,
`directRawArtifactSourceInstructionRefCompleteCircuitCount`,
`directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount`,
`directRawArtifactSourceInstructionRefsComplete`,
`directRawArtifactSourceInstructionRefWireMatchCircuitCount`, and
`directRawArtifactSourceInstructionRefsMatchWireProgram`. The final map
sidecar preserves the raw-text candidate map's `lineMappings`, including
instruction rows, source preview lines, opcodes, wire IDs, payload
summaries, and payload digest metadata; direct raw-artifact validation
also requires the source candidate map and complete line mappings for
every nonblank final artifact line before a circuit is marked ready. The
validation records the computed artifact line count, the candidate
line-mapping count, and
`sourceRawTextCandidateLineMappingsCoverArtifact`; incomplete line maps
block `readyForDirectRawArtifact`. Raw-artifact readiness also requires
line-map rows to carry `line`/`kind`, row kinds to match the final text
layout, and instruction rows to preserve sequence, source-preview line,
	instruction ID, opcodes, input/output wire IDs, complete
	`sourceInstructionRef` metadata, payload summary, payload digest, and
	payload digest algorithm, plus the structured `encoderPayload` object.
Malformed map shape is reported through
`sourceRawTextCandidateLineMappingFieldsComplete`,
`sourceRawTextCandidateLineMappingKindsComplete`,
`sourceRawTextCandidateInstructionMappingsComplete`,
`sourceRawTextCandidateSourceInstructionRefsComplete`, and detailed
missing/mismatched row arrays; missing source-instruction refs or
payload digest rows also block readiness through the corresponding
validation booleans. Generated raw-artifact rows also require those
candidate-map `sourceInstructionRef` fingerprints to match the current
wire-program `sourceInstruction` fingerprints before
`readyForDirectRawArtifact` can become true, exposing
`wireProgramSourceInstructionRefsRequired`,
`wireProgramSourceInstructionRefsComplete`,
`sourceRawTextCandidateSourceInstructionRefCount`,
`wireProgramSourceInstructionRefCount`,
`sourceRawTextCandidateSourceInstructionRefsMatchWireProgram`, and both
fingerprint sequences in `directRawArtifactValidation`. The same
generated path requires the candidate-map payload digest sequence to
match the source raw-encoder program's payload digest sequence, exposing
`rawEncoderPayloadDigestsRequired`, `rawEncoderPayloadDigestsComplete`,
	`rawEncoderPayloadDigestCount`,
	`sourceRawTextCandidatePayloadDigestsMatchRawEncoder`, and
	`rawEncoderPayloadDigestSequence`. It also recomputes each instruction
	row's md5 digest from the carried `encoderPayload` object and blocks
	`readyForDirectRawArtifact` unless every digest matches the payload body.
It keeps `officialZkir: false` and
`rawZkirEmitted: false`; the point is to give
the future official raw emitter one stable final handoff artifact rather
than to claim Compact/Midnight `.zkir` compatibility.
Skipped circuits with `blockedRawTextCandidate` rows now also carry
`blockedDirectRawArtifact` diagnostics marked
`blockedForDirectRawArtifact: true`. Those diagnostics copy the
candidate text into the final raw-artifact shape and derive the
candidate line map in memory (`sourceRawTextCandidateMapSource:
derived-blocked-row`), but the direct raw-artifact path and map path stay
null, the rows do not enter `directRawArtifactCircuits`, and no
raw-artifact sidecars are written for skipped proof-boundary circuits.
Regression coverage now drives the non-hash pure expression opcode
families supported by this path -- bounded byte slices,
`Bytes[...]` concatenation, finite conditionals, unary boolean
negation, binary operators, map lookups, `.length` property reads,
`.includes(...)` method calls, indexed `receiver[index]` reads, and
deterministic `data_constr_*` calls -- through wire-program validation,
encoder-input payload validation, raw preview, raw encoder, raw text
candidate sidecars, and the final raw-artifact sidecar. Source-level
pure `IF` branches now also run through the final raw-artifact sidecar
as `branch` rows with condition and child-operation payload metadata.
Pure `REJECT-TRANSACTION CODE` statements run through the same path as
`reject` rows, preserving structured code and reason payloads in
encoder input, raw preview, raw text, and final raw-artifact maps.
Public `DISPLAY` statements run through as `display` rows, preserving
message-expression payloads plus the resolved message input wire while
remaining circuit no-ops.
The same direct artifact path covers pure `EXIT-CIRCUIT` / bare
`GOBACK` unit returns through `return-unit` draft, wire, encoder,
raw-text, and final experimental raw-artifact rows, including source
line-map payload summaries. The official IrSource candidate for the same
shape is the empty v2.1 program with zero proof inputs and empty
instruction/source-map rows, and the official-direct lifecycle now
promotes both source spellings through verified replay with zero proof
outputs.
CABOL also writes
`contract.direct-zkir-comparison.json`, a reference-comparison handoff
that connects each direct-eligible circuit's plan/draft/wire-program /
encoder-input/raw-preview/raw-encoder/raw-text-candidate/raw-artifact
readiness to Compact-managed reference artifacts with presence, byte-length,
non-empty, content-digest, and digest-algorithm status. It now carries
`boundaryArtifact`, `rawPreviewArtifact`, per-circuit `rawEncoderArtifact`,
`rawTextCandidateArtifact`, `rawArtifactArtifact`, `directWireProgram`,
`directEncoderInput`, `directRawPreview`, `directBoundary`, `directRawEncoder`,
`directRawTextCandidate`, `directRawArtifact`,
`directRawPreviewSidecar`, `directRawPreviewMapSidecar`,
`directRawPreviewProgramSidecar`, `directRawEncoderSidecar`,
`directRawTextCandidateSidecar`, `directRawTextCandidateMapSidecar`,
`directRawArtifactSidecar`, `directRawArtifactMapSidecar`,
`rawPreviewFiles`,
`rawPreviewMapFiles`, `rawPreviewProgramFiles`, `rawEncoderFiles`, and
`rawTextCandidateFiles`, `rawTextCandidateMapFiles`, `rawArtifactFiles`,
`rawArtifactMapFiles`,
`wireProgramReady`, `readyForEncoder`, `rawPreviewReady`,
`rawPreviewSidecarMatchesDigest`, `rawPreviewMapSidecarMatchesDigest`,
`rawPreviewProgramSidecarMatchesDigest`, `rawEncoderReady`,
`rawEncoderSidecarMatchesDigest`, `rawEncoderPayloadsComplete`,
`rawTextCandidateReady`, `rawTextCandidateSidecarMatchesDigest`, and
`rawTextCandidateMapSidecarMatchesDigest`, `rawArtifactReady`,
`rawArtifactSidecarMatchesDigest`, `rawArtifactMapSidecarMatchesDigest`,
`rawArtifactRejectionPointCount`,
`rawArtifactDisplayDiagnosticCount`, plus aggregate
`directSidecarsMatchDigests` validation fields. It now also checks the
per-instruction payload digest chain across the raw-preview program,
raw-encoder program, raw-text candidate source rows, and final
raw-artifact instruction mappings, reporting per-stage
expected/count/complete/sequence fields plus
`rawPreviewPayloadDigestsMatchPayloads`,
`rawEncoderPayloadDigestsMatchPayloads`,
`rawTextCandidatePayloadDigestsMatchPayloads`,
`rawArtifactPayloadDigestsMatchPayloads`,
`directPayloadDigestsComplete`, `directPayloadDigestsMatch`,
`directPayloadDigestsMatchPayloads`, and
`directPayloadDigestIntegrity`. The raw-preview and raw-encoder rows
still carry the structured `encoderPayload`, and the raw-text and
raw-artifact line mappings now preserve it as well, so the comparison
recomputes those payload digests across the full direct handoff chain.
The comparison summary and the primary manifest's compact
`directZkirComparisonStatus` / `directZkirHandoffStatus` summaries also
carry per-stage payload-body match booleans and counts, so LSP clients
and replay tools can identify the exact failing handoff stage without
opening the full comparison artifact. The comparison now performs the same
cross-stage check for `sourceInstructionRef` fingerprints; wire-program
rows carry those fingerprints next to the full `sourceInstruction` body, so
the backend can validate and package direct artifacts from pre-rendered
JSON rows instead of repeatedly serializing and hashing the same draft
payloads. It reports per-stage
expected/count/complete/sequence fields plus
`directSourceInstructionRefsComplete`,
`directSourceInstructionRefsMatch`, and
`directSourceInstructionRefsMatchWireProgram`, and
`directSourceInstructionRefIntegrity`; the top-level summary counts
digest and source-ref completeness, cross-stage match, wire-program
match, and integrity rows. It will report a wire-validation status before
comparing managed references if the wire program is not encoder-ready:
`blocked-by-wire-unsupported-opcodes`,
`blocked-by-wire-unresolved-references`,
`blocked-by-wire-unsupported-opcodes-and-unresolved-references`, or the
fallback `blocked-by-wire-validation`; otherwise it reports
`blocked-by-raw-preview-readiness` if the validated encoder input cannot
produce preview text, or `blocked-by-raw-encoder-readiness` if preview
rows cannot be canonicalized for the raw encoder, or
`blocked-by-raw-text-candidate-readiness` if the encoder rows cannot be
rendered into the deterministic text candidate, or
`blocked-by-direct-raw-artifact-readiness` if the text candidate cannot
be packaged as the final experimental direct raw artifact, or
`blocked-by-direct-sidecar-integrity` if any ready direct sidecar on
disk is missing or its digest differs from the generated content, or
`blocked-by-direct-payload-digest-integrity` if those sidecars are
present but the per-instruction payload digests do not match their
carried payload objects or do not remain complete and identical through
the direct handoff chain, or
`blocked-by-direct-source-instruction-ref-integrity` if the original
source instruction fingerprints are missing or drift across the direct
handoff chain or no longer match the wire-program `sourceInstruction`
bodies they claim to reference.
Proof-requiring
circuits use
`referenceKind: proof-zkir` and track `zkir/<circuit>.zkir`,
`zkir/<circuit>.bzkir`, and keys. Proof references are available only
when the text ZKIR, binary ZKIR, prover key, and verifier key are all
present and non-empty; this prevents byte-comparison readiness from
ignoring missing proof keys. Non-proof runtime references use
`referenceKind: pure-runtime` for pure circuits and
`referenceKind: impure-witness-runtime` for witness-only ordinary
circuits, both tracking `compiler/contract-info.json`,
`contract/index.js`, `contract/index.d.ts`, and
`contract/index.js.map`. The content digest pins the exact
Compact-managed reference bytes available for comparison/replay while
`rawZkirEmitted` remains `false`. Comparison rows now also identify the
comparison surface with `comparisonKind`, `directArtifactKind`,
`managedReferenceKind`, `requiredForProof`,
`byteComparisonAvailable`, and `runtimeComparisonAvailable`. When both
an experimental direct raw artifact and a Compact-managed text `.zkir`
reference are available for a proof-reference row, CABOL records
`directRawArtifactDigestForComparison`,
`managedTextZkirDigestForComparison`, and
`directRawArtifactMatchesManagedTextZkir`; row-level
`comparisonResult` reports `byte-match`, `byte-mismatch`,
`byte-comparison-unavailable`, `runtime-reference-ready`,
`runtime-reference-unavailable`, or `skipped-ineligible`, and top-level
`comparisonSummary` counts byte matches/mismatches plus runtime-ready
rows. Rows also carry `managedReferenceProvenance`,
`managedReferenceTrustStatus`, `managedReferenceReleaseEligible`,
`releaseComparisonEligible`, and `releaseComparisonBlockers`; the
summary counts release-eligible byte matches separately from controlled,
Compact-managed, and official-direct self-reference byte matches. Pure
runtime rows report runtime comparison availability without
claiming byte equality against JavaScript runtime output. Its states are
`no-direct-eligible-circuits`,
`waiting-for-managed-runtime-reference`,
`waiting-for-managed-zkir-reference`, `blocked-by-draft-readiness`,
`blocked-by-wire-unsupported-opcodes`,
`blocked-by-wire-unresolved-references`,
`blocked-by-wire-unsupported-opcodes-and-unresolved-references`,
`blocked-by-wire-validation`, `blocked-by-raw-preview-readiness`,
`blocked-by-raw-encoder-readiness`,
`blocked-by-raw-text-candidate-readiness`,
`blocked-by-direct-raw-artifact-readiness`,
`blocked-by-direct-sidecar-integrity`,
`blocked-by-direct-payload-digest-integrity`,
`blocked-by-direct-source-instruction-ref-integrity`,
`ready-for-runtime-comparison`, and `ready-for-byte-comparison`;
missing runtime references for direct circuits block runtime comparison
but do not make Compact-managed compilation fail. Skipped comparison
rows now also report whether a blocked direct plan is present and expose
the blocked plan's readiness counts plus blocked draft, wire-program,
encoder-input, raw-preview, raw-encoder, and raw-text-candidate
diagnostics plus blocked final direct raw-artifact diagnostics, while remaining
`comparisonState: skipped-ineligible`.
The same comparison artifact now emits `machineDiagnostics` at both
per-circuit and top-level scope, with `machineDiagnosticCount` projected
through the direct-comparison manifest summary; the LSP in-memory
comparison preview uses the same top-level machine fields. Those rows use
`phase: "comparison"`, stable `MIDNIGHT-COMPARISON-*` codes,
`locationKind: "direct-zkir-comparison-circuit"`, and
`redactionStatus: "public-artifact-metadata-only"` for missing managed
references, byte mismatches, direct readiness blockers, sidecar/payload
digest integrity blockers, source-reference integrity blockers, and
skipped ineligible circuits.
The generated direct-comparison property now exercises the same
comparison-state contract over the three already promoted disclosed-write
fixture families: scalar `set_value/current_value`, exact
`Bytes<32>` `set_key/ledger_key`, and scalar Field
`set_field/current_field`. For each fixture it covers missing managed
proof references, Compact-managed byte mismatches, and copied byte
matches. Replay output includes both generated wrappers and raw
`contract.direct-zkir-comparison.json` artifacts; production
`cabol replay` exact-recognizes all 18 files by matching the wrapper
scenario or raw circuit compact name plus the
state/result/provenance/count contract.
This remains comparison-plumbing evidence only: independent audited
real-Compact semantic comparison is still open.
The emitted `diagnostics.json` artifact now preserves the legacy
`diagnostics` array and adds `machineDiagnostics` plus
`machineDiagnosticCount` for non-info diagnostics. Compiler/lowerer
diagnostics carry `phase: "compile"` and `failurePhase: "compile"` with
target, backend mode, source location, `diagnostics.json` artifact path,
stable code, severity, public redaction status, and human message;
backend-mode configuration and toolchain-prefixed diagnostics are
classified as `configuration` and `external-tool` respectively.
Official proof-runner replay input validation now emits structured
`machineDiagnostics` and `machineDiagnosticCount` rows alongside the
legacy `failures` strings. These diagnostics carry
`target: "MIDNIGHT-ZKIR-V1"`, `backendMode: "official-direct-zkir"`,
phase/code, a replay-validation location with replay artifact path,
contract, circuit, section, and row name where available, and
`redactionStatus: "replay-input-payload-redacted"`. Public entry and
ledger replay failures remain `input-adapter`; witness-return failures
remain `proof-setup`, and no replay payload bytes are echoed in the new
rows.
The standalone `contract.midnight-proof-runner-replay.json` artifact now
also carries top-level `machineDiagnostics` and `machineDiagnosticCount`
derived from the same failure list as `machineStatus`. The rows classify
proof-generation invocation failures, proof-output validation failures,
verification-output schema failures, observed `contract-reject`, true
`verifier-reject`, replay coverage, and blocked tool/artifact states with
target, backend mode, phase, code, artifact location, contract, status,
outcome, replay input path, proof-output metadata, verification-output
metadata, redaction status, and human message. Observed
contract-reject rows carry `diagnosticKind: "observed-contract-reject"`,
`observedFailure: true`, and the authored `contractRejectCode`, keeping
them distinct from static declared interface rows. The existing
`machineStatus` shape remains compatible; path-suffixed failure families
use stable code values there, with the full raw failure string retained
in the runner failure list and each diagnostic row's `location.failure`.
The manifest and proof artifact index now also expose
`officialDirectProofRunnerMachine`, an additive summary object containing
the replay artifact name plus the same proof-runner `machineStatus`,
`machineDiagnostics`, and `machineDiagnosticCount`. This lets manifest
and proof-index consumers classify runner replay failures without opening
the standalone replay artifact, while preserving the existing redacted
runner JSON and keeping stale official proof artifact lifecycle
diagnostics isolated under `officialDirectProofArtifacts`.
LSP `midnightPreviewSummary` now carries a preview-only
`officialDirectProofRunnerMachine` object with not-run status and empty
diagnostics, and `midnightPreviewSummary.officialProofRunnerReplay`
carries the matching navigation contract for editors: the
`officialDirectProofRunnerMachine` field name, the manifest/proof-index
artifact names, and the machine status/diagnostics/count JSON paths,
still with no filesystem writes and no official toolchain invocation in
preview mode.
The same preview summary now also carries
`officialDirectText.mapLookupEvidenceLoweringSummary` when map lookup
candidate evidence exists, matching the manifest/proof-index and CLI
summary projection while keeping replay payloads and map entries
redacted. A 2026-07-08 parity guard now pins the newly staged
selected-value membership hash assertion fields in both the CLI and LSP
summaries:
`selectedValueMembershipBindingHashAssertionBound`,
`selectedValueMembershipBindingHashAssertionOpcode`,
`selectedValueMembershipBindingHashAlgorithm`,
`selectedValueMembershipBindingHashBindingStatus`,
`selectedValueMembershipBindingHashAlignmentStatus`,
`selectedValueMembershipBindingHashDependsOn`, and
`selectedValueMembershipBindingAssertionFailureCode`. It also now
carries CLI-parity `artifactNavigation` plus preview-only
`artifactStatus` rows, so editor clients can use the same top-level
artifact keys as the CLI summary while still seeing explicit
no-write/no-tool status.
The `contractInterface` object embedded in the standalone ABI, manifest,
and proof artifact index now also carries contract-reject
`machineDiagnostics` at both whole-contract and per-circuit scope, and
each legacy `rejections[]` entry carries its own one-row machine
projection. These are declared rejection points, not observed replay
failures, so the rows explicitly state diagnostic kind
`declared-contract-reject-point`, observation status
`declared-not-observed`, and `observedFailure: false` alongside
`phase: "contract-reject"`, stable `MIDNIGHT-CONTRACT-REJECT` code,
the user-authored `contractRejectCode`, source span, ABI artifact path,
public redaction status, and human message.
The `officialDirectProofArtifacts` summary embedded in both
`contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
now also carries `machineStatus`, `machineDiagnostics`, and
`machineDiagnosticCount` for stale official proof/source-map artifacts.
Those rows use `phase: "artifact-lifecycle"`, stable
`stale-official-artifacts-present` / `stale-official-proof-artifact`
codes, public artifact locations under `direct-zkir/official/`, and
`redactionStatus: "public-artifact-metadata-only"` so CLI, manifest, and
proof-index consumers do not have to parse stale artifact prose or path
suffixes.


## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author, script purpose |
| ENVIRONMENT DIVISION | DONE | SELECT UTXO-REFERENCE, SCRIPT-HASH (parse only) |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X, A), edit chars (Z, *, $, +, -, comma, period, /, B, 0, P) — edit chars are documentation-only at runtime (UPLC has no formatted output). |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| FIELD-INDEX | DONE | Explicit txInfo field position override (named or integer) |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE |
| IF / ELSE | DONE | Nested conditionals |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation |
| PERFORM VARYING | DONE | Static loop unrolling plus bounded public-runtime FROM / BY / UNTIL unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM UNTIL | DONE | Static loop unrolling plus bounded public-runtime condition unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance (preferred idiom for validator success) |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | Return to caller; supports RETURNING clause for explicit values |
| VALIDATE SIGNATURE | DONE | Bounded NullList/HeadList/EqualsData scan when txInfo.signatories is declared with `FIELD-INDEX SIGNATORIES OCCURS n TIMES`; recursive `PListContains` fallback otherwise; V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Occurrence counting via recursive list traversal |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## Environment Division

| Feature | Status | Notes |
|---------|--------|-------|
| SELECT UTXO-REFERENCE | DONE | Creates TxOutRef Data constant (Constr 0 [B hash, I index]); Blaster selected-UTxO helpers use the same decoded binary hash bytes. |
| SELECT SCRIPT-HASH | DONE | Binds the named identifier to `B hash_bytes` Data; comparable via PEqualsData against script hashes (GAP-M10) |
| LENGTH OF / LENGTH-OF | DONE | Arithmetic atom; lowers to PListLength on a list-valued identifier via `transform_v3_helpers.with_iter_list` (GAP-M11) |
| CALL "value-of-output-asset" | DONE | Indexed output Value lookup: N, policy, name → Integer amount. Literal `"" ""` uses the direct lovelace lookup; other assets use declared output `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index (GAP-M12, AMM Stage-2). |
| CALL "value-of-input-asset" | DONE | Indexed resolved-input Value lookup: N, policy, name → Integer amount over `txInfo.inputs[N].resolved.value`. Literal `"" ""` uses the direct lovelace lookup; other assets use declared input `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index. |
| ASSERT OUTPUT N AT SCRIPT-HASH | DONE | Verifies output's payment credential is a ScriptCredential hashing to the SELECT SCRIPT-HASH binding (GAP-M13, AMM Stage-2). |
| ASSERT OUTPUT N HAS-DATUM FROM record REPLACING ... | DONE | Expands record leaves, applies explicit replacements, builds the corresponding Constr inline, and compares against the output's inline datum (GAP-M14 follow-up, AMM Stage-2). Syntax decision recorded 2026-06-05: this is the settled datum-replacement spelling. Update 2026-06-14: bare `REPLACING FIELD` is accepted as shorthand for `REPLACING FIELD BY FIELD` across assertions and Blaster theorem datum-from predicates. |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via `add_locations_enhanced.ml`. `build_split_loc_map` returns (decl, use) maps so the source-map layer can prefer use-site positions over declarations (GAP-L10, 2026-05-17/18) |
| CPS well-formedness validator | DONE | `cps_validator.ml` runs between optimize and codegen. Catches free TVars (with the original CABOL identifier still in scope) AND free continuations (default-on as of 2026-05-19, after CondCompare / CondContains / CondIn / CondIdentifier / PERFORM VARYING transforms were closed under the cont-binding invariant). Codegen TPrimApp fallback removed — unbound conts now fail loudly. |
| Transform error handling | DONE | Descriptive error messages |
| Loop accumulator threading | DONE | Mutated vars threaded through fix combinator |
| Array element assignment | DONE | Static + dynamic index via ListUpdate / fix combinator (GAP-H9) |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | Including VByteString for raw bytes |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons, MkNilData |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData, IData, BData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with positional role fallback |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts CurrencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 43 test cases with reference maps |
| Use-site precision | DONE | Procedure-level identifier uses resolve to use-site (GAP-L10, 2026-05-17). V3-preamble-only LINKAGE bindings now attribute to the entry paragraph (2026-05-18 follow-up). |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| `cabol cip171` | DONE | Emits CIP-0171 source-verification manifest JSON for uplx metadata encoding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |

## Test Coverage

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 146 | .cabol source files in test/contracts/ (all compile) |
| Golden UPLC | 54 | Reference output files in test/golden/ |
| Golden source maps | 43 | Reference .uplc.map files in test/golden/sourcemaps/ |
| Example contracts | 46 | examples/*/*.cabol — all compile after the 2026-05-19 sweep |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 49 | End-to-end UPLC evaluation via pluc (ASSERTs, AMM Stage-1/2 swap math, multi-asset value lookup, script-hash address check) |
| O3 correctness tests | 49 | Optimized contracts accept/reject parity (includes overflow-safe fold check) |
| CIP-57 blueprint tests | 53 | Blueprint generation + CBOR round-trip per contract |
| CIP-0171 manifest test | 1 | Manifest JSON validation + optional uplx encode/inspect compatibility |
| Cross-language equivalence | 15 | CABOL-vs-Aiken via QCheck + `aiken uplc eval` (non-blocking in CI), including targeted vesting, multisig, and NFT minting accept/reject regimes |
| Property-based tests | 5 | QCheck over the corpus: determinism, optimized-compilation determinism (O1/O2/O3), totality |
| Cost-profile baseline | 28 | bench/baseline.txt scenarios |
| LSP tests | 22 | 12 build-only smoke + 10 OUnit2 assertion-based regression suites |
| Unit tests | 55 | OUnit2 test cases across modules |
