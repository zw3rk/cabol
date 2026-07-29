# bank-07 deep-pin Valid pattern

1. PinnedConversion — structure-concrete + free balance leaves
2. PreparedDeep — #prep_uplc fuel 10000
3. PropSpecDeep — residual ↔ model Iff (no axiom)
4. TheoremsDeep — Valid via rw prop_spec; blaster
5. PropSpecDeepNC — ¬ residual under broken conservation

Replay: lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean
