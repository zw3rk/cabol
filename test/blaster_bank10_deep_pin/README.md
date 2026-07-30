# bank-10 deep-pin Valid pattern

1. PinnedConversion — transfer structure (1 bank + 2 accounts, ASCII policy A)
2. PreparedDeep — #prep_uplc bank10DeepPinnedSpendingInputs fuel 10000
3. PropSpecDeep — residual ↔ True (bank conservation identity after pin)
4. TheoremsDeep — Valid via rw prop_spec; exact h
5. PropSpecDeepNC — negative second balance accepted (exploit characterization)

Replay: lake env lean --tstack=1048576 CabolBlaster/TheoremsDeep.lean
