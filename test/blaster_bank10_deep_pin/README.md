# bank-10 deep-pin — pattern-closed (non-vacuous model)

**Status:** pattern-closed only. Model is **non-vacuous**:
`negativeBal < 0` (second account balance leaf from the transfer defect
theorem). Product residual is CEK Halt under pin **∧** model, so
`prop_spec` is a sound Iff without a `True` placeholder.

Do **not** claim product-closed until Obligations→model→universal lift
wires generated `CabolBlaster.Theorems` (anti-fake-close).

1. PinnedConversion — transfer structure (1 bank + 2 accounts, ASCII policy A)
2. PreparedDeep — #prep_uplc bank10DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ model (`negativeBal < 0`); sat/unsat witnesses
4. TheoremsDeep — pattern wrapper via `rw prop_spec; exact h` (not product-closed)
5. PropSpecDeepNC — defect point residual accepted at negativeBal = −100

Replay: `lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean`

See `lode/STATE.md` / `lode/GAPS.md` for residual matrix vocabulary.
