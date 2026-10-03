# WORK ORDER — Lane S-C (residual fragment additive combinators (substrate))

Stage W2 (P1). Worktree `/Users/angerman/Projects/zw3rk/cabol-sc-gap01`,
branch `family/sc-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Unlock the substrate follow-ups the W1 lanes recorded as ACL-blocked: V-P (value predicates cannot compose with legacy fragment legs in one program), V-A (new predicates do not mix with older CONTEXT legs — needs a leaf-fragment constructor), R-K (strict payload comparisons >=/> need a bound-vs-bound integer compare), R-P (CountUnique thresholds, RP-REPORT §5). One substrate lane, additive-only, so each language wires its own consumers afterwards.

## Design constraints (controller-set)

1. **Scope**: exactly `src/backend/residual_sc_fragment.ml` + `.mli`,
   additive-only — new exported combinators mirroring the existing
   structure (R-P's just-landed `with_redeemer_tag`, commit 56ca3bacd on
   family/rp-gap01, is the shape precedent). No changes to existing
   combinator behavior or signatures.
2. **Minimum set** (semantics fixed; names/shape to fit the module):
   - a leaf-fragment constructor that lets a language-lowered predicate
     leg compose with legacy fragment legs in one program body (the
     V-P/V-A mixing wall);
   - `bound_int_at_least`-style bound-vs-bound integer comparison
     (>=; plus a strict > variant) for R-K payload compares and R-P
     thresholds;
   - audit the three W1 lane reports (read-only, on the W1 branches or
     via the controller's merged copies) for any further combinator they
     name, and either implement it or record why not.
3. **Consumers are NOT yours**: no src/<language>/ wiring; each language
   consumes the combinators in its own lane/revise round. Expose a clean
   mli and document each combinator's contract for the FE lanes.
4. **Tests**: substrate-level value tests (concrete accept/reject through
   the evaluator) in a NEW test file under `test/backend/`; existing test
   files untouched. Div-by-zero-style fail-closed conventions follow the
   module's existing idioms.
5. **Additive-only** per COMMON-LAWS; locked-fixture route behavior
   unchanged.

## ACL (write only)

- `src/backend/residual_sc_fragment.ml` + `src/backend/residual_sc_fragment.mli`
- `test/backend/` (a NEW test file only)
- `lode/language-family/gap-closure-2026-10-03/lanes/SC-REPORT.md`

## Exemplars to study first

- `src/backend/residual_sc_fragment.ml` — the module itself; study
  `with_redeemer_field` and `with_redeemer_tag` (on family/rp-gap01) as the
  additive shape precedent.
- The three W1 reports naming blocked combinators: V-P, V-A, R-K lane
  reports on their branches (or the controller's merged copies once the W1
  wave merges).

## Definition of done

Per COMMON-LAWS plus: each new combinator has a value-level substrate test (concrete accept + reject), a one-line contract doc in the mli, and a report table mapping combinator → blocked W1 follow-up it unblocks. REGISTER PROPOSAL amends the record via a new SC entry in your report (controller files it). Do NOT edit
register files yourself.
