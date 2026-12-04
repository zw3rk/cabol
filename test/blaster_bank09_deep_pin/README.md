# bank-09 deep-pin Valid pattern

**Status:** pattern-closed only (preferred first Obligations→model refinement
candidate). **Not** product-closed / Make-wired.

1. PinnedConversion — twin-bank structure-concrete (2 bank ins, ASCII policy asset A);
   exports `bank09DeepPinnedCtx` + `bank09DeepPinnedSpendingInputs` (= spendingInputs pin)
2. PreparedDeep — second `#prep_uplc bank09DeepPinnedSpendingInputs` fuel 10000
   (pattern residualization only; co-host with product prep hangs — exit 134)
3. **PreparedComposed** — single-prep composition (2026-08-03; **productized
   2026-08-08**): product residual at `bank09DeepPinnedCtx` **without** second
   `#prep_uplc`. Bridge `composed.prop = product.prop (pinCtx)` is `delta`/`rfl`.
   **This is the canonical product-side deep-pin composition path (A1).**
   Rebuild proven green under hard wall-clock via the substrate specialized-CEK
   fast path (`BLASTER_LAKE_PREP_CEK=1`): the fuel-10000 product prep (job 302)
   completes in <1s (was unreachable—cliff 600→800), full A1 closure rebuilds
   cold in ~2.5min, `Build completed successfully (304 jobs)`. See
   `lode/critical-review/bank09-a1-productize-2026-08-08/`. Bridge theorems are
   axiom-clean (no `sorry`/`blasterProven`; only Lean's standard 3 axioms).
   Free-leaf Halt stays **hard-deferred** (wave-6 U3″ 2026-08-08: measured no-go
   — see `lode/critical-review/bank09-freeleaf-2026-08-08/`; deep prep crashes
   `exit 134` at fuel=10000 under CEK, fuel cliff ≤2000 build / ≥4000 crash, and
   the proof fails at elaborating fuels).
4. PropSpecDeep — residual ↔ model Iff (model: `0 ≤ balAfter`; native_decide TCB possible);
   uses second-prep `applied_bank_09_deep` (not composed)
5. TheoremsDeep — pattern wrapper via `rw prop_spec; exact h` (no blasterProven)
6. PropSpecDeepNC — opaque counterexample (¬ residual at balAfter = -1)
7. **Refinement.lean** — pattern residual↔model Iff re-exports (not product-close alone);
   also hyps→model leaf (`0 ≤ balAfter`) from Obligations-shaped facts.
8. **Lift.lean** — **removed (2026-07-31)**. Prior theatrical
   `bank09_pinned_to_original` re-exported product Theorems with residual=model
   identity and unused `_hPin`. Anti-fake-close rejects that pattern.
   **OPEN:** real `pinned_to_original` / universal lift — residual congruence
   between symbolic `applied_bank_09_…defect.prop ctx` and pin residual under
   hyps (pin hyp used). Required before Make product-wire.
   Composition unblocks definitional pin-side of the bridge; free-leaf product
   residual at pin still OPEN (O5.1 hang).
9. **LiftObs.lean** — Approach 3 **O1 GREEN**: pure observation extraction
   (counts + model leaf) from Obligations hyps. Feeds O5.
10. **LiftKernel.lean** — Approach 3 **O4 GREEN**: product residual at closed
    `bank09CanonCtx` via blaster@120 (blasterProven; product SMT role only).
11. **LiftEq.lean** — Approach 3 **O5.2 GREEN**: deep pin Term list =
    `spendingInputs` pin ctx (`rfl`). Not Halt transfer.

Product Obligations source hyps include `LE 0 account_balance_after` — same fact
as the deep model. Registry: `make blaster-status` keeps bank-09 pattern-closed
until real universal lift + Valid product receipt land (not Isolation A alone).

Product theorem type to match (exact interface from generated Obligations):
`hypotheses ctx → isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx)`.

Diagnostic replay (still bounded; larger stack is not a success criterion):
`lake env lean --tstack=65520 CabolBlaster/PreparedDeep.lean`. Wave-7 avoided
the default-stack exit 134 but timed out at both 120s and 300s. The subsequent
explicit CEK worklist trampoline also removed exit 134 and compiled against the
pinned dependency, but a fresh fuel-10000 `PreparedDeep` still timed out at
900s (exit 124). Free-leaf is machine-locked as `hard-deferred-by-proof`; reopen
only for a materially different residual abstraction/proof cutpoint.
