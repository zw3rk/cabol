# bank-05 deep-pin Valid pattern

1. PinnedConversion — structure-concrete (ASCII policy + binary script hashes)
2. PreparedDeep — #prep_uplc bank05DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ model Iff (no axiom)
4. TheoremsDeep — product wrapper Valid via rw prop_spec; blaster
5. PropSpecDeepNC — opaque counterexample (¬ residual at fakeBal=1)

Replay: lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean
