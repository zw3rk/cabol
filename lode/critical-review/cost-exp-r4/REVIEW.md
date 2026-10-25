verdict: ACCEPT (both experiments)
reviewer: gpt-6.1-sol (codex CLI)

Independent review of the two kept experiments of cost loop run 4 (baseline r8 = 93fe731d1): adabasic-const-bind-once (c983b55aa) and a4g-validity-one-compare (42869721d), merged for review on family/cost-exp/r4-review (e61dfcb69). Authors: muse loop workers. Probes: scratchpad/takeover/codex/eq/costexp-r4-probes/ (audit_evidence.py, replay_kept.py, paired_probe.py, validate_maps.py).

**adabasic-const-bind-once — ACCEPT.** At [basic_core_residual.ml:815](/Users/angerman/Projects/zw3rk/cabol-costexp-r4/src/adabasic/basic_core_residual.ml:815), `let_` binds the partial application’s value. Applying `contains` to the key and signatories returns a callback lambda; it performs no walk, decode, or check. Reached leaves and short-circuit order remain unchanged.

**a4g-validity-one-compare — ACCEPT.** The nested CPS operand is legal and evaluates exactly one selected endpoint branch before comparison. Closure validation, strictness, infinities, and rejection order remain unchanged. Unused fresh names introduce no phantom map entries.

**BLOCKING:** None.

**NONBLOCKING — pre-existing finite-endpoint arity tolerance.** [basic_validity_end_residual.ml:348](/Users/angerman/Projects/zw3rk/cabol-costexp-r4/src/adabasic/basic_validity_end_residual.ml:348) reads the first finite field without checking for surplus fields; the shared lower path does likewise at [residual_sc_fragment.ml:6193](/Users/angerman/Projects/zw3rk/cabol-costexp-r4/src/backend/residual_sc_fragment.ml:6193). For `REQUIRE Ctx.ValidityEnd <= Close`, `Close=9000`, upper bound `Constr 0 [Constr 1 [I 9000, I 2], Constr 0 []]`, baseline and head both **accept**. This is unchanged by either experiment.

Evidence, with `$R` the worktree and `$P` the designated probe directory; commands ran through `direnv exec "$R" env TMPDIR="$P"`:

- `python3 "$P/audit_evidence.py"`: zero accepting-fee increases; all **8,963 guard rows** and five locked FC01 matrices unchanged per experiment.
- `python3 "$P/replay_kept.py"`: **83 pairs** reproduced verdict, rejection kind, CPU, and memory.
- `python3 "$P/paired_probe.py"`: **395 pairs, zero verdict/rejection-kind differences**. Exit 1 reflects 16 expected-rejection assertions exposing the unchanged arity tolerance above. `A OR (B AND B)` with signatories `[A, I 99]` accepted on both; wrong-purpose and bad-spent-reference cases retained explicit rejection.
- `python3 "$P/validate_maps.py"`: **28 maps**, 30,734 segments checked; names unique and referenced, coordinates in bounds.

The bounded four-compiler build passed. Repository Git status remained clean.