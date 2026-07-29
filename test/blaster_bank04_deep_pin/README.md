# bank-04 deep-pin Valid pattern (Opus B)

Shipped proof path for residual-heavy banks:

1. `PinnedConversion.lean` — structure-concrete conversion (script credentials,
   lovelaceValue, redeemer Constr, PubKey attacker).
2. `PreparedDeep.lean` — `#prep_uplc ... bank04DeepPinnedSpendingInputs`.
3. `PropSpecDeep.lean` — residual ↔ model Iff (no axiom); goal Valid via
   `rw prop_spec; blaster` on model.
4. `TheoremsDeep.lean` — product theorem wrapper.
5. `PropSpecDeepNC.lean` — opaque residual alone Falsified (not Valid).

Evidence (implementer SCRATCH): bank-04-census.txt, propspec-deep-lake2.log,
theorems-deep-build.log, theorems-deep-nc.log.

Replay in a generated bank-04 blaster project with prep-CEK enabled:
`lake build CabolBlaster.TheoremsDeep`
