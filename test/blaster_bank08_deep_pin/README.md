# bank-08 deep-pin Valid pattern

1. PinnedConversion — 1 bank + 1 account (minimal residual path)
2. PreparedDeep — #prep_uplc fuel 10000
3. PropSpecDeep — residual ↔ conservation ∧ non-neg (no axiom)
4. TheoremsDeep — Valid via rw prop_spec; blaster
5. PropSpecDeepNC — ¬ residual under broken conservation

Replay: lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean
