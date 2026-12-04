# WO GEN-3 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

`family_policy_impl` paid fold and validity bound require
`Integer_literal` on the right-hand side. A well-typed binding that
stands for that integer must work:

```
need: 40
floor: 1000
…
payout_ok: lovelace_sum >= need
unlocked: tx`validity`from >= floor
```

`resolve` already follows names. Use it for the threshold/deadline
operand. Binding names stay free (GEN-1). Datum fields stay first-use
(GEN-2).

1. `need: 40` then `lovelace_sum >= need` is the paid minimum.
2. `floor: 1000` then `tx.validity.from >= floor` is the validity bound.
3. Literal `>= 40` / `>= 1000` still compile.
4. `x: 1; require x >= 1` with **no** Cardano primitive still fail-closes
   KARD-E2213. Do not invent always-accept from a tautology.

## Tests

- − renamed signer+paid+validity using `need` / `floor` bindings compiles
  and evals (same as GEN-1 `renamed_signer_paid` but 40 and 1000 are
  bindings, not literals).
- + existing literal 40 / 1000 examples still compile.
- + `x: 1; require["t"] x >= 1` still KARD-E2213.
- − unknown name on the right of `>=` still fail-closes.

Focused dune tests + commit.
