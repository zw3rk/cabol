# bank-10 deep-pin — pattern-placeholder (vacuous model)

**Status:** pattern-closed only as a **pattern placeholder**. The model is
`True` (identity / vacuous) — residual success under the pin does not encode a
non-trivial security property. Do **not** treat bank-10 as a first candidate
for Obligations→model product refinement or product-close.

1. PinnedConversion — transfer structure (1 bank + 2 accounts, ASCII policy A)
2. PreparedDeep — #prep_uplc bank10DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ **True** (vacuous model; bank conservation
   identity after pin, no non-trivial leaf constraint)
4. TheoremsDeep — pattern wrapper via `rw prop_spec; exact h` (not product-closed)
5. PropSpecDeepNC — negative second balance accepted (exploit characterization)

Replay: `lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean`

See `lode/STATE.md` / `lode/GAPS.md` for the residual matrix vocabulary.
