# WORK ORDER — Lane R-K (karda redeemer dispatch/payload binding)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-rk-gap01`,
branch `family/rk-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the karda half of the **redeemer payload binding** gap (gap-closure census
`../census-stage0.json`: karda 27 limitation-bullet hits; karda register KRD-15(4) "in-policy constructor dispatch — pre-lock
route only"; karda redeemer-blind `0b`/`1b` bodies are the recorded
workaround). Give the locked karda surface a sanctioned in-policy
constructor dispatch with payload binds, so multi-field redeemers
(indices, amounts, choices) are readable in one validator.

## Design constraints (controller-set)

1. **Style**: karda's locked grammar has `require`, backtick symbols,
   checked `tx[...]` views, `constrType` declarations, and
   `spendingValidator`/`exportValidator` extensions (KRD-14). The
   pre-lock route spelled dispatch `on Tag: … other: reject "…"`
   (KRD-15(4) cites it). Design the locked form in the surface's own
   idiom — a sanctioned `on`-dispatch (or equivalent backtick-keyed
   dispatch view) inside `spendingValidator`, with per-arm tag match +
   typed payload binds (Integer/ByteArray/bytes-views; document types).
   If you conclude `on` cannot be made checked-safe, the alternative is a
   redeemer checked view (e.g. `tx[`redeemer;`tag]`,
   `tx[`redeemer;`int(0)]`) mirroring the validity-view idiom — pick ONE
   carrier, implement it fully, and record why the other was rejected.
2. **Semantics**: unknown tag → the sanctioned `other:`/fallback arm
   rejects (fail-closed, `reject "…"` message); field index out of range
   or type mismatch rejects; non-Constr redeemer rejects. Payload binds
   are consumable by `require` comparisons and views (the attested
   operator set only — the KRD-15 preamble's set stays closed).
3. **Separate-artifacts idiom unchanged**: the family rule "separate
   artifacts per decision path" remains valid; your form is an
   *additional* sanctioned option, not a replacement (record this in the
   REGISTER PROPOSAL).
4. **Route**: forms must check via `dune exec karda -- check` additively
   (locked fixture still rejects as recorded). Mirror how
   `spendingValidator` and `tx[`validity;`from]` are parsed/checked.

## ACL (write only)

- `src/karda/`
- `test/karda/`
- `lode/language-family/gap-closure-2026-10-03/lanes/RK-REPORT.md`

## Exemplars to study first

- `grep -rn "spendingValidator\|constr_case\|constr_dispatch" src/karda/*.ml | head -20`
  — the locked extension grammar and existing dispatch machinery
  (`constr_case.ml`, `constr_dispatch.ml` exist; check whether they are
  wired to the locked route or pre-lock only).
- `test/karda/` check tests + audit goldens.
- `sections/karda.md` KRD-14/KRD-15 register.

## Definition of done

Per COMMON-LAWS plus: (a) check-positive test per dispatch shape (tag
match, payload bind, fallback arm), (b) semantic test asserting lowering
on a concrete two-arm Constr redeemer, (c) located diagnostic tests
(unknown tag without fallback, out-of-range field, type mismatch),
(d) regression that redeemer-blind locked bodies behave identically.
REGISTER PROPOSAL amends KRD-15(4) with the sanctioned dispatch form. Do
NOT edit register files yourself.
