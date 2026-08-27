# Karda examples

Array-language fixtures for the **Karda** frontend (`cabol.karda` /
`src/karda/`).  The **product surface is canonical array syntax** — immutable
bindings, typed projections, `&/` / `|/` reductions, and `require` guards.
Family FC ports compile through that route.

## Vector-leg sugar (same residual IR)

Several examples use **vector-leg sugar** — one leg per line — that lowers to
the same ScriptContext residual builders as canonical array code:

```
ASSERT <value> IN SIGNERS      membership in signatories
SIGNER <value>                 signer membership leg
SIGNER-COUNT <n> OF <v> …      at-least-n authorized set
VALID-LOWER >= <n>             validity interval lower bound
PAID-TO <value> >= <n>         address-filtered fold over output values
&/ ()                          vacuous accept (FC00), with purpose gate
```

Summation in canonical form is `+/`; there is no `SUM(col)` surface.  Vector
sugar is not a second compile pipeline — `karda compile` always enters
`Surface.compile_auto`.

## The tabular dialect is retired (R5)

The old line-oriented `TABLE` / `ROW` / `SCHEMA` / `THRESHOLD` /
`CONSTRAINT` dialect **is not Karda** and is no longer accepted by any public
route.  Rejection is always the stable located diagnostic `KARD-E1008`.

## Files

| File | What it shows |
|------|----------------|
| `array_showcase.karda` | Canonical-style multi-leg composition via vector sugar |
| `array_showcase_malformed.karda` | **Compile-negative** array diagnostic (never `KARD-E1008`) |
| `shared_paid_to.karda` / `vector_paid_to.karda` | Same PAID-TO policy in shared + vector sugar form |
| `shared_signer.karda`, `shared_signer_count.karda`, `shared_valid_from.karda` | Cross-language shared policies |
| `vault_s3_residual_sc.karda`, `vault_s3_cancel.karda`, `vault_fixture_residual.karda` | Vault residual ScriptContext legs |

Every file above except the malformed mate compiles via `make examples-karda`.

```sh
karda compile examples/karda/array_showcase.karda -o /tmp/showcase.uplc
karda eval    examples/karda/array_showcase.karda   # teaching ScriptContext fixture
karda cost    examples/karda/array_showcase.karda   # same fixture for pluc
```

`compile`, `eval`, and `cost` share one fail-closed source boundary (tabular
sources rejected identically).  `eval` / `cost` never treat dummy `Unit` as a
business decision; they use teaching fixtures or report
`[RESIDUAL-SC:NO-BUSINESS-DECISION]`.

## Scope

- Outcome is decided **on chain** by the residual walk; the host never folds
  the answer and emits a constant.
- `Array_core` host algebra (map / filter / group / …) is exercised by
  `make test-karda`, not by `.karda` keywords.
- Karda is **not** a relational engine — no `SELECT`, `JOIN`, or `GROUP BY`.
