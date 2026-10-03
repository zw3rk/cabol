# WORK ORDER — Lane R-L (cardalog redeemer-payload clause heads)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-rl-gap01`,
branch `family/rl-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the cardalog half of the **redeemer payload binding** gap (gap-closure census `../census-stage0.json`:
cardalog 85 limitation-bullet hits; CLG-15 register row
"redeemer-pattern clause heads — locked fixture ignores the redeemer;
only tag-dispatch over pre-lock relations is attested"). Let the exported
entry's clause head pattern-match the redeemer's constructor and bind its
payload fields, as checked schema patterns.

## Design constraints (controller-set)

1. **Style**: the locked entry is `export_validator(claim/1)` + a
   schema-checked clause head over `script_context(TxInfo, Redeemer,
   spending_script(TxOutRef, just(Datum)))` (CLG-03/CLG-04). The new form
   constrains the Redeemer position with schema constructors — e.g.
   `claim(script_context(TxInfo, constr_redeemer(1, [Choice]),
   spending_script(_TxOutRef, just(vesting_datum(B, D)))))` — where
   `constr_redeemer(Tag, Fields)` (or an imported schema equivalent —
   name to fit `tx_redeemer_constr/1`'s family) binds the tag and
   enumerates fields positionally with typed schema terms (document each
   field type term). Fields bind as ordinary variables for later grounded
   use; `_`-prefixed ignores follow CLG-05.
2. **Semantics**: tag mismatch = ordinary clause failure (CLG-03: a
   failing head lets the next clause try — multi-arm dispatch is
   alternative clauses); wrong field arity/type fails the schema check
   with a located diagnostic; non-Constr redeemer fails the pattern.
   Payload variables are ground before any comparison consumes them
   (CLG-07 law).
3. **The tag-fact ladder stays sanctioned** (CLG-08/CLG-09): your form is
   the *additional* in-head option for payload-bearing redeemers; the
   family rule "separate programs when a leg pattern-matches redeemer
   payload" is superseded ONLY as an option — record that in the REGISTER
   PROPOSAL.
4. **Route**: forms must check via `dune exec cardalog -- check`
   additively (locked fixture still rejects as recorded). Mirror how
   `tx_redeemer_constr/1` and the head schema checks are implemented
   (`src/cardalog/cardano_relations.ml`, `checked.ml`).

## ACL (write only)

- `src/cardalog/`
- `test/cardalog/`
- `lode/language-family/gap-closure-2026-10-03/lanes/RL-REPORT.md`

## Exemplars to study first

- `grep -rn "tx_redeemer_constr\|script_context" src/cardalog/*.ml | head -20`.
- `test/cardalog/` schema/head check tests.
- `sections/cardalog.md` CLG-03..CLG-09, CLG-15 register.

## Definition of done

Per COMMON-LAWS plus: (a) check-positive test per head shape (tag-only,
tag+one Int field, tag+bytes field, ignore-variable fields), (b) semantic
test asserting the bound fields reach a body comparison on a concrete
case, (c) located diagnostic tests (field arity mismatch, unground
arithmetic with a bound field, malformed redeemer), (d) regression that
`_Redeemer`-ignoring heads behave identically. REGISTER PROPOSAL amends
the CLG-15 row. Do NOT edit register files yourself.
