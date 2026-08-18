# Karda examples

Array-language fixtures for the **Karda** frontend
(`cabol.karda` / `src/karda/`).

Karda is an **APL/K/q-inspired on-chain array language**. A program is a
composition of vector legs over the `ScriptContext`; each leg asks a
whole-array question rather than looping over rows.

## The tabular dialect is retired (R5)

The old line-oriented `TABLE` / `ROW` / `SCHEMA` / `THRESHOLD` /
`CONSTRAINT` dialect **is not Karda** and is no longer accepted by any public
route — library, CLI, or examples. A tabular source is rejected at its first
significant tabular token with the stable located diagnostic:

```
KARD-E1008
```

A SQL-like table language (**CardaSQL**) is separate future work in its own
package. It is deliberately not implemented here, and there is no
compatibility mode, warning-only path, or environment flag that restores the
dialect.

`ASSERT <value> IN SIGNERS` is Karda **vector** syntax and remains valid; it
is not a tabular assertion.

## Surface

One leg per line. Blank lines and `#`, `%`, `//` comments are ignored, and
comment or string contents never affect the language route.

```
ASSERT <value> IN SIGNERS      membership of a value in the signatories vector
SIGNER <value>                 signer membership leg
SIGNER-COUNT <n> OF <v> …      at least n distinct members of a fixed set
VALID-LOWER >= <n>             lower bound of the validity interval
PAID-TO <value> >= <n>         address-filtered fold over output values
```

Legs compose into **one** residual UPLC program. Summation is written `+/`
in canonical array syntax — there is no `SUM(col)` form.

## Files

| File | What it shows |
|------|----------------|
| `array_showcase.karda` | Multi-leg composition: signer membership + validity lower bound + paid-to fold |
| `array_showcase_malformed.karda` | **Compile-negative.** A broken array program keeps its own located array diagnostic, never `KARD-E1008` |
| `vault_s3_residual_sc.karda` | Vault stage S3 residual `ScriptContext`, multi-leg vector identity |
| `vault_s3_cancel.karda` | Vault cancel path: custodian signer membership |
| `vector_paid_to.karda` | Single address-filtered paid fold (`valuePaidTo`) |
| `vault_fixture_residual.karda` | Same paid fold stamped `[FIXTURE-RESIDUAL]` |

Every file above except the malformed mate compiles to residual UPLC via
`make examples-karda`.

```sh
karda compile examples/karda/array_showcase.karda -o /tmp/showcase.uplc
karda eval    examples/karda/array_showcase.karda
karda cost    examples/karda/array_showcase.karda
```

`compile`, `eval`, and `cost` share one fail-closed source boundary: all three
reject a retired tabular source identically, with the source path, line, and
column, and write no artifacts.

## Scope and honesty

- The **outcome is decided on chain.** The host builds a residual; it never
  folds the answer itself and then emits a constant.
- `Array_core` holds the bulk host algebra (map / filter / group / scan / join
  and the recursive and multi-column residual kernels). Those are **package
  APIs exercised by `make test-karda`**, not surface syntax — no `.karda`
  keyword selects them.
- Karda is **not** a relational engine. There is no `SELECT`, `JOIN`, or
  `GROUP BY` in the language, and no unbounded recursion on the surface.
- FC00 (always-accept) is written `&/ ()` — the and-reduction of an empty
  guard vector, which is vacuously true (the K identity `&/() = 1`). It is
  stated explicitly rather than implied: an empty or comment-only source still
  fails closed, so accepting can never happen by omission. `&/ ()` constrains
  nothing, so it cannot be combined with a guard leg in either order.
- FC00 imposes **no condition of its own**, but it is not unconditional: it
  carries the S-02 purpose gate like every other ScriptContext-consuming
  route, so it accepts a Spending ScriptContext and refuses a Minting,
  Rewarding, Certifying, Voting, or Proposing one. Its `[RESIDUAL-SC]` stamp
  is therefore literal — the program reads the context and decides on-chain.
  (Before the 2026-08-18 gate this route really did read nothing, and the
  stamp needed a caveat here. It no longer does.)
