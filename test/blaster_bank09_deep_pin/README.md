# bank-09 deep-pin Valid pattern

**Status:** pattern-closed only (preferred first Obligations→model refinement
candidate). **Not** product-closed / Make-wired.

1. PinnedConversion — twin-bank structure-concrete (2 bank ins, ASCII policy asset A)
2. PreparedDeep — #prep_uplc bank09DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ model Iff (model: `0 ≤ balAfter`; native_decide TCB possible)
4. TheoremsDeep — pattern wrapper via `rw prop_spec; exact h` (no blasterProven)
5. PropSpecDeepNC — opaque counterexample (¬ residual at balAfter = -1)
6. **Refinement.lean** — kernel refinement: residual success under pin implies model
   (and Iff re-export); pure `0 ≤ balAfter` ↔ model bridge for future Obligations wiring

Product Obligations source hyps include `LE 0 account_balance_after` — same fact
as the deep model. See `lode/BLASTER_PIN_AUDIT.md`.

Replay: `lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean`
Refinement: `lake env lean --tstack=1048576 CabolBlaster/Refinement.lean`
