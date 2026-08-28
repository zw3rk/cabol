# Karda legacy vector-leg examples (historical)

These samples use **vector-leg sugar** (`ASSERT`, `VALID-LOWER`, `PAID-TO` one
line per leg). They lower to the same residual IR as canonical array syntax but
are kept here for teaching reference only — they are **not** built by
`make examples-karda`.

Product examples at the repo root use canonical array bindings. The only
vector-leg surface still used in the **family** corpus is FC05 claim
(`PAID-TO`), because canonical array has no `paid_to` projection yet.
