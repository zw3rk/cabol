# Review — `src/kernel/spending.{mli,ml}` (+ `rejection.mli`)

Scope: KERN-002a spending-purpose view. Focus areas — `of_purpose`
gate, stub quality, `Rejection` category choice, equality helpers.

## Summary

A small, clean, well-documented slice: pure host types for the
spending ScriptInfo arm, a purpose gate, and structural equality. The
code reads well and the `.mli` is unusually thorough (layout reminder,
stub contract, gating semantics). There are no correctness bugs in
what is shipped; the concerns are about how the stub signals
"unfilled" downstream and whether `Rejection.Phase1` is the honest
category for a wrong-purpose ScriptContext.

## Strengths

- **Exhaustive or-pattern in `of_purpose` (`spending.ml:43-47`).** The
  non-`Spending` arms are enumerated explicitly rather than collapsed
  into a `_` catch-all. This is the right call: when
  `Script_context.purpose` gains a variant, the OCaml exhaustiveness
  checker will flag this match and force a deliberate decision rather
  than silently routing the new arm to the error path.
- **Actionable mismatch message (`spending.ml:34-38`).** The error
  interpolates `Script_context.purpose_to_string purpose`, so a
  fixture wired to the wrong purpose sees *which* purpose it got, not
  just that it was wrong.
- **Pure, allocation-light, no Data decode.** The slice respects its
  stated boundary (`spending.ml:2-3`): no chain-byte / Plutus `Data`
  decode creeps in. Clean separation for a later decode slice.
- **`option_equal` is kept internal** (not in the `.mli`). The public
  surface exposes exactly the three equality functions callers need.
- **Equality delegates to nominal equalities** (`Types.Tx_id.equal`,
  `Value.equal`, `Types.Datum_hash.equal`) rather than re-deriving —
  so equality semantics stay owned by the type that defines them.

## Issues

1. **Stub `Ok` is indistinguishable from a real empty view
   (`spending.ml:28-32`, documented at `spending.mli:72-74`).**
   `of_purpose Spending` returns `Ok stub_view` with an empty `Tx_id`
   (`of_string ""`) and `index 0`. The `.mli` honestly documents this
   as a placeholder callers must overwrite via `make`, but nothing
   enforces it: a caller that forgets to fill fields gets a
   well-typed, silently-wrong view with no sentinel. Two cheap
   mitigations worth considering for the slice or its successor:
   (a) make `own_ref` an `out_ref option` inside the stub path so
   "unfilled" is represented in the type; or (b) keep the stub but
   add a debug/test-only invariant. At minimum, verify
   `Types.Tx_id.of_string ""` does not raise on an empty hex string
   (it is assumed valid here).

2. **`Rejection.Phase1` is a debatable category for wrong-purpose
   (`spending.ml:34-36`, justified at `spending.mli:22-23` and
   `rejection.mli:20-21`).** On real Cardano, the ledger dispatches a
   script's purpose from *where* its hash appears (inputs → spending,
   mint field → minting, …); by the time a script sees a
   `ScriptContext`, the purpose is correct by construction. A
   wrong-purpose `ScriptContext` is therefore a *host-side wiring /
   fixture error*, not an on-chain phase-1 ledger failure. Calling it
   `Phase1` (whose own docstring lists "structural / context decode
   failures … purpose mismatch at the ledger boundary") is internally
   consistent with `rejection.mli`, but if these rejections are meant
   to mirror on-chain outcomes for C01–C03 fixtures, the label will
   mislead anyone reading the rejection as an on-chain phase. Either
   (a) narrow the `Phase1` docstring to clarify this is host/fixture
   wiring, or (b) consider `Other "HOST_WIRING"` / a future dedicated
   category. Not blocking, but worth a deliberate decision.

3. **`option_equal` reinvents `Option.equal` (`spending.ml:53-57`).**
   `Stdlib.Option.equal` (since 4.08) is exactly this. The local
   version is correct and readable, but it is one more hand-rolled
   helper to maintain. Trivial — mention only for consistency with
   the rest of the kernel's stdlib usage.

4. **`equal` naming (`spending.mli:87`).** Exposing `equal` (rather
   than `spending_view_equal`) alongside `out_ref_equal` /
   `output_equal` is slightly asymmetric. The `.mli` prose calls it
   "Structural equality on [spending_view]," which is clear, but a
   caller dotting `Spending.equal` against `Spending.out_ref_equal`
   reads unevenly. Cosmetic.

## Verdict

**Ship-ready as a stub slice.** The gate is correct and
exhaustiveness-safe, equality is sound, and the documentation is
exemplary. The two substantive items — (1) the stub blending into the
`Ok` path with no type-level sentinel, and (2) the `Phase1` category
stretching its docstring to cover host-side purpose mismatches — are
worth a follow-up note rather than a blocker. Recommend at least
confirming `Types.Tx_id.of_string ""` is safe and recording the
`Phase1` semantics decision somewhere durable before the decode slice
starts producing real views through this gate.
