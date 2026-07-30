# bank-09 deep-pin Valid pattern

**Status:** pattern-closed only (preferred first Obligations→model refinement
candidate). **Not** product-closed / Make-wired.

1. PinnedConversion — twin-bank structure-concrete (2 bank ins, ASCII policy asset A)
2. PreparedDeep — #prep_uplc bank09DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ model Iff (model: `0 ≤ balAfter`; native_decide TCB possible)
4. TheoremsDeep — pattern wrapper via `rw prop_spec; exact h` (no blasterProven)
5. PropSpecDeepNC — opaque counterexample (¬ residual at balAfter = -1)
6. **Refinement.lean** — pattern residual↔model Iff re-exports (not product-close alone)
7. **Lift.lean** — **hyps→model** from generated `Obligations` (**proved**).  
   **OPEN:** `pinned_to_original` / universal lift over pin field delta — required
   before Make product-wire (anti-fake-close in `scripts/blaster_status.py`).

Product Obligations source hyps include `LE 0 account_balance_after` — same fact
as the deep model. Registry: `make blaster-status` keeps bank-09 pattern-closed
until universal lift + Valid product receipt land.

Replay: `lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean`  
Lift: `lake build CabolBlaster.Lift`
