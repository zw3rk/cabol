# bank-08 deep-pin Valid pattern

1. PinnedConversion — 1 bank + 1 account (minimal residual path)
2. PreparedDeep — #prep_uplc fuel 10000
3. PropSpecDeep — residual ↔ conservation ∧ non-neg (no sorry/product axiom on Iff (native_decide TCB possible))
4. TheoremsDeep — Valid via rw prop_spec; exact h
5. PropSpecDeepNC — ¬ residual under broken conservation

Replay: lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean

## Status (2026-07-30)

**pattern-closed only** — not product-closed. Make product gates still prove
generated `CabolBlaster.Theorems`, not this deep-pin tree.

Pin is deliberately narrower than the full CABOL VERIFICATION DIVISION
antecedent where noted (bank-05: empty reference inputs; bank-08: one account
input vs two in the source theorem). Do not claim this pattern closes the
generated source obligation without a kernel-checked refinement theorem.
