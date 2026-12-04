# API Review — `Kernel.Value` (KERN-005, Slice 3)

**Reviewer:** GLM-5.2 (wave1, R2)
**Scope:** `src/kernel/value.mli`, `src/kernel/value.ml`
**Reference spec:** `lode/language-family/m2/VALUE-TEST-MATRIX.md`
**Verdict up front:** **Approve with follow-ups.** No in-scope correctness bugs. One representation question (negative lovelace) must be confirmed against `Types.Lovelace` before this can be called fully sound.

---

## Summary

`Kernel.Value` is a sparse multi-asset Value algebra: an explicit `lovelace`
field plus a `Map` from `asset_class` to `Z.t` quantities, with a strict
normal-form invariant (zero-quantity asset entries are omitted by every
producer). The API is small (12 functions + the `Asset_class` helper module),
pure throughout, and unusually well documented — the lovelace-encoding design
choice and its divergence from the Plutus Data convention are recorded in the
`.mli` header, which is exactly where a new reader needs them.

The implementation is a faithful, compact realization of the interface. The
test matrix's 8 rows are all satisfiable by the code as written. The main gaps
are (a) one latent assumption about negative lovelace that depends on
`Types.Lovelace.of_z`, and (b) a set of observation/iteration APIs
(`to_list`, `fold`, `pp`) that downstream slices (KERN-003 Data encoding,
CABOL `PERFORM VARYING … IN VALUE`, and the project-wide "good error
messages" goal) will need and that are conspicuously absent here.

---

## Strengths

1. **Normal-form invariant is real and enforced.** Every producer (`zero`,
   `of_lovelace`, `singleton`, `add`, `scale`, `negate`, `normalize`) yields a
   value with no zero-quantity asset entries. Because `type t` is abstract and
   no constructor is exposed, *every* reachable `t` is normalized. This makes
   the "Structural equality on normal forms" contract on `equal` airtight
   without `equal` needing to normalize internally — a defensible, efficient
   choice. (`value.ml:51` `add`, `value.ml:119` `equal`.)

2. **Lovelace encoding decision is documented at the declaration site.** The
   `.mli` header (lines 7–21) explains *why* lovelace is a dedicated field
   rather than the empty-policy/empty-name sentinel, and explicitly promises
   that the on-chain Data layer (later KERN-003) will reconcile the two
   conventions. This pre-empts the most likely future "is this a bug?"
   question.

3. **`leq` handles the negative-quantity corner correctly.** The b-only-key
   loop (`value.ml:109–114`) does *not* short-circuit to `true` when a key is
   absent from `a`; it re-checks `0 ≤ b[k]`, which is false when `b[k] < 0`.
   The inline comment even calls out why. This is exactly the subtlety the
   matrix's "Notes for the implementer" warned about, and it's handled right.

4. **`contains` has honest, directional documentation.** `contains available
   required = leq required available` is a one-liner that could be an alias,
   but the `.mli` spells out the script-facing reading ("does the output
   contain at least this obligation?"). Good for C01-style checks; the naming
   makes argument-order mistakes unlikely.

5. **Pure, allocation-reasonable, deterministic iteration order.** `Map.Make
   (Asset_class)` gives reproducible enumeration, which matters for on-chain
   Data encoding later. `scale`'s factor-1 fast path returns the value
   unshared-but-immutable, which is safe.

6. **No `Data`/encoding leakage in this slice.** Consistent with the brief's
   "no Plutus Data encoding in this slice."

---

## Issues

### High

**H1 — Negative lovelace representability is unconfirmed.**
`negate` negates the lovelace component (`value.ml:79–80`, `Z.neg
v.lovelace`), and the spec explicitly endorses this: matrix row 7 asserts
`negate {lovelace=7; …} = {lovelace=-7; …}`. The `lovelace` accessor
(`value.ml:87–88`) then calls `Types.Lovelace.of_z v.lovelace`. **If
`Lovelace.t` is a non-negative wrapper and `of_z (-5)` raises or clamps, then
`lovelace (negate (of_lovelace 5))` is a latent runtime fault** in a function
the `.mli` advertises as total. The `.mli` is careful to say "quantities may
be negative" (about assets) but is silent on whether lovelace may be negative
— yet `negate` forces it to be.

This is the single most important thing to verify before calling this module
sound. Two acceptable resolutions:
- Confirm `Lovelace.t` is a `Z.t`-backed type that admits negatives (then add
  one line to the `.mli` normal-form section: "lovelace may be negative after
  `negate`"), **or**
- If `Lovelace.t` is non-negative, `negate`'s contract is internally
  inconsistent and must be narrowed (e.g. `negate` is only defined on Values
  with non-negative lovelace, raising otherwise) — which would contradict the
  spec row 7.

`Types` was out of scope for this review, so this is flagged, not confirmed.

### Medium

**M1 — No enumeration / iteration API.** There is no `to_list`, `fold`,
`to_associated_list`, or `assets` accessor. The only way to observe a Value's
non-ADA contents is `get` per `asset_class`. This will block:
- KERN-003 Value→Data encoding (needs ordered `(policy, name, qty)` triples),
- any future CABOL `PERFORM VARYING … IN VALUE` / `FOR EACH … IN VALUE`,
- size/width predicates.

The deterministic `Asset_class.compare` ordering is already in place, so the
groundwork is done — only the public iterator is missing. Likely deferred by
intent; call it out so it doesn't become a surprise.

**M2 — No pretty-printer / `to_string`.** Memory directive #5 ("high quality,
location-pointing error messages") and #6 ("compilation errors must be easy to
understand and act upon") both require rendering a Value when a check fails —
e.g. "output Value … does not cover obligation …". With no `pp`, callers must
hand-roll formatting and will inevitably produce inconsistent diagnostics.
This is a quality-of-life gap that bites at the compiler-error layer, not a
correctness bug.

**M3 — No `sub`.** Subtraction is conventionally part of a Value algebra and
the spec uses difference/mint/burn contexts (`negate` + `add` composes it).
`sub a b = add a (negate b)` is trivial but its absence will be re-derived in
every caller; a one-line addition with a docstring would pay for itself.

### Low

**L1 — Dead defensive branches given the invariant.**
- In `scale` (`value.ml:73–74`): once `factor ≠ 0` and `factor ≠ 1` are
  excluded, and given every stored `q ≠ 0`, the product `q * f` is provably
  non-zero, so `if Z.equal s Z.zero then acc` is unreachable.
- In `negate` (`value.ml:82–83`): `drop_zero_assets` after `Z.neg` is likewise
  redundant.

Harmless and arguably good defensive practice, but if the invariant is ever
weakened these become load-bearing silently. Either keep them with a comment
tying them to the invariant, or drop them.

**L2 — `get` duplicates `qty`.** `get` (`value.ml:90–93`) re-implements
`find_opt` logic that `qty` (`value.ml:96–99`) already encapsulates. `get`
could be `Types.Token_amount.of_z (qty v ac)`. Minor DRY.

**L3 — `Asset_class.equal` is not derived from `compare`.** Defined
independently (`value.ml:22–24`) rather than `compare a b = 0`. Both are
correct today; deriving would eliminate one place to stay consistent if the
field comparisons ever change.

**L4 — `equal`'s "on normal forms" phrasing.** The contract is sound because
all producers normalize, but a reader of the `.mli` alone doesn't see that
guarantee attached to `equal`. The normal-form section says "results are
always normalized," which covers it — a one-line back-reference from `equal`'s
docstring ("callers need not normalize; all values are born normalized")
would make it self-contained.

---

## Missing tests

The matrix's 8 rows cover the happy paths well. Relative to the matrix and the
implemented API, the following are absent and worth adding (several fall out
of the issues above):

- **Negative lovelace round-trip (pairs with H1):** `lovelace (negate
  (of_lovelace 5))` equals `-5` (or raises, if H1 resolves that way). Not in
  the matrix; the single most important missing assertion.
- **`leq` with a negative b-only key:** `leq zero (singleton A (-1)) = false`
  — the exact case the implementation comments on but no row pins.
- **`scale` by a negative factor:** `scale (singleton A 4) (-2)` → `get A =
  -8`. The `.mli` promises sign-flip; no row tests it.
- **`contains` directionality:** `contains (of_lovelace 10) (of_lovelace 5)`
  is `true`; the reverse is `false`. Matrix row 6 tests `leq`, not `contains`.
- **Identity laws:** `add v zero = v`, `add zero v = v`, `negate (negate v) =
  v`, `scale v 1 = v`, `equal (singleton A 0) zero`.
- **`equal` is map-order independent:** `equal (add v1 v2) (add v2 v1)`
  (row 3 asserts commutativity of `add`, not `equal` on the results).
- **`get` on a lovelace-only Value** returns 0 for *any* asset class,
  including the empty-policy/empty-name class (the documented non-aliasing).
- **Big-integer sanity:** one row with quantities past `int64` range to
  confirm `Z.t` end-to-end (no overflow).
- **`normalize` idempotency** as an explicit row (matrix row 5 mentions it;
  promote to its own assertion).
- **`Asset_class.compare`/`equal` consistency:** `compare a b = 0 ⇔ equal a b`.

---

## Verdict

**Approve with follow-ups.** The module is clean, the invariant is honestly
maintained, and the spec matrix is satisfiable as written. There are no
correctness defects within what can be verified from `value.mli`/`value.ml`
alone.

Before declaring the slice fully sound, **resolve H1**: confirm whether
`Types.Lovelace.of_z` accepts negatives, and either document that lovelace may
go negative after `negate` or narrow `negate`'s contract. File M1/M2 (and
ideally M3) as near-term follow-ups — they will be required by the Data
encoding, CABOL iteration, and error-reporting workstreams respectively. L1–L4
are polish; pick them up opportunistically.

The test matrix is good for its purpose (pinning behaviour pre-implementation);
the gaps above are the natural next layer of property/edge tests, not a
criticism of the existing matrix.
