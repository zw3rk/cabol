# Value algebra — unit-test matrix (Slice 3, KERN-005)

Concrete cases for `Kernel.Value`. Each row gives `name`, `inputs`,
and `expected`. These are *spec* cases, not OCaml; they pin behaviour
before implementation. Amounts are integers; asset classes are shown
as `(policy, name)` pairs, `""` meaning the empty bytestring.

## Design choice (recorded here so tests are unambiguous)

`Value` carries lovelace in a **dedicated first-class field**, kept
separate from the multi-asset map:

```
type t = { lovelace : Lovelace.t; assets : (asset_class * Token_amount.t) list }
```

Rationale: lovelace appears in essentially every script and deserves
O(1) access without a sentinel policy. The empty-policy/empty-name
asset class is *not* a synonym for lovelace — `get` of `{ "", "" }`
reads the asset map only and returns 0 for a lovelace-only value.
`normalize` drops zero-amount asset entries and may leave lovelace
at any value (lovelace 0 is allowed; it is not elided, since scripts
often test `lovelace v = 0`).

## Asset classes used below

- `A = ("aa", "TKN_A")`
- `B = ("bb", "TKN_B")`

## Matrix

| # | Name | Inputs | Expected |
|---|------|--------|----------|
| 1 | `zero_is_empty` | — | `zero = { lovelace = 0; assets = [] }`; `normalize zero = zero`; `equal zero zero = true`; `lovelace zero = 0`; `get zero A = 0`; `get zero B = 0` |
| 2 | `of_lovelace_roundtrips` | `of_lovelace 5_000_000` | `lovelace … = 5_000_000`; `assets … = []`; `get … A = 0` (lovelace is not reachable via asset `get`); `equal (of_lovelace 0) zero = true` |
| 3 | `add_commutative_multasset` | `v1 = singleton A 10`, `v2 = singleton B 3` | `add v1 v2 = add v2 v1`; result `lovelace = 0`, `get … A = 10`, `get … B = 3`; `leq v1 (add v1 v2) = true` (componentwise: A 10≤10, B 0≤3) |
| 4 | `add_merges_same_class` | `singleton A 4` + `singleton A 6` | `get … A = 10`, `lovelace = 0`; also `singleton A 4` + `singleton A (-4)` → `get … A = 0` AND after `normalize` the entry is dropped (`assets = []`) |
| 5 | `normalize_drops_zeros` | un-normalized `{ lovelace = 0; assets = [(A, 0); (B, 7); (A, 0)] }` | `normalize … = { lovelace = 0; assets = [(B, 7)] }` (order otherwise preserved/stable; duplicates of A at 0 collapse to nothing); `normalize` is idempotent (`normalize (normalize v) = normalize v`) |
| 6 | `leq_componentwise` | `big = { lovelace = 100; assets = [(A, 5); (B, 2)] }`, `small = { lovelace = 100; assets = [(A, 5); (B, 1)] }` | `leq small big = true`; `leq big small = false` (B: 2 ≰ 1); `leq big big = true`; `equal big big = true`; `leq v zero` only when `v = zero` (positive-amount invariant) |
| 7 | `negate_then_add_is_zero` | `v = { lovelace = 7; assets = [(A, 9); (B, -2)] }` | `negate v = { lovelace = -7; assets = [(A, -9); (B, 2)] }`; `add v (negate v)` normalizes to `zero`; `negate zero = zero`; `scale v 0` normalizes to `zero` |
| 8 | `scale_and_lovelace_independent` | `v = of_lovelace 1_000_000` (no assets), `k = 3` | `scale v 3 = of_lovelace 3_000_000` (lovelace scaled, assets untouched/empty); `scale (singleton A 4) 3` → `get … A = 12`, `lovelace = 0`; `lovelace (of_lovelace 42) = 42` (lovelace accessor ignores asset map) |

## Notes for the implementer

- `equal` should compare the *normalized* form, so `{ assets = [(A, 0)] }`
  must `equal zero` after normalization. Decide and document whether
  `equal` normalizes internally (recommended) or requires callers to
  normalize first.
- `leq` is componentwise over the union of asset classes present in
  either operand; classes absent from an operand count as amount 0.
- Negative amounts are legal internally (needed for `negate`); a
  separate "all amounts non-negative" predicate can live in a later
  slice if a script-facing invariant is wanted.
- Order/stability of `assets` after `normalize` is unspecified by the
  brief; tests above assert presence/absence and amounts, not list
  order, except where a stable order simplifies equality (row 5).
