# WORK ORDER — Lane V-A (adabasic value/payment predicates)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-va-gap01`,
branch `family/va-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the adabasic half of the **value/multi-asset access** gap class
(gap-closure census `../census-stage0.json`: adabasic 85 limitation-bullet hits; ABA-20 register rows
"Value/payment predicates — pre-lock only, gap"). Give the locked adabasic
surface sanctioned typed value predicates in REQUIRE position.

## Design constraints (controller-set)

1. **Style**: the locked surface is linear `REQUIRE` statements over typed
   context projections (`Ctx.Signers`, `Ctx.ValidityStart`) and decoded
   datum locals (ABA-07..ABA-15). New forms are typed **predicate
   builtins inside REQUIRE**, e.g. shaped like
   `REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Datum.Policy, Datum.Name, Datum.Min)` —
   UPPERCASE underscore builtin names as the pre-lock set spelled them
   (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST` were the pre-lock names;
   reuse those exact names where semantics match, extend the family where
   they do not). One condition per REQUIRE (ABA-10). No loops (ABA-13
   stays closed), no new statement kinds.
2. **Minimum predicate set** (semantics fixed; spellings to fit):
   - output-side: total (cs,tn) paid to a pubkey-hash datum field across
     outputs `>=` datum bound; lovelace-only variant;
   - script-side: total (cs,tn) paid to the running script's own outputs
     `>=` bound (this needs the own-script credential — if it is not
     reachable without lane I-* substrate, ship the pubkey variant +
     an explicit own-script finding instead of an approximation);
   - input-side: total (cs,tn) spent across inputs `>=` bound;
   - mint-side: (cs,tn) minted `>=` bound (spending-context view);
   - presence: at least one output to a party carrying any (cs,tn).
3. **Typed operands**: arguments are datum-field reads, `Ctx` projections
   where sanctioned, or `Integer` literals. Wrong types reject with
   located diagnostics at the REQUIRE (house law: exact positions).
4. **Fail-closed**: malformed value structure rejects; absent asset = 0
   quantity where the predicate is a `>=` bound (document per-predicate).
5. **Route reality**: adabasic's route rejects the locked fixture
   (pre-lock surface). Your forms must parse via
   `dune exec adabasic -- parse` additively — mirror how `Ctx.Signers`
   membership and `SELECT CASE REDEEMER` are implemented
   (src/adabasic syntax/check modules; the implementation spells the
   validity projection `Validity_starts_at_or_after` — see
   `src/adabasic/basic_fc01_residual.ml` and grep that spelling).

## ACL (write only)

- `src/adabasic/`
- `test/adabasic/`
- `lode/language-family/gap-closure-2026-10-03/lanes/VA-REPORT.md`

## Exemplars to study first

- `src/adabasic/syntax_*.ml`, `basic_check*.ml` — where REQUIRE operands
  and typed projections are parsed/checked.
- `test/adabasic/` parse/check tests for existing REQUIRE forms.
- `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
  ABA-20 register.

## Definition of done

Per COMMON-LAWS plus: each predicate has (a) parse-positive test on a
minimal fixture-shaped file (`CONTRACT`/`TARGET`/`USES`/`VALIDATOR`
skeleton), (b) a check/lowering semantic test on a concrete case, (c) a
located diagnostic test (wrong arity/type). REGISTER PROPOSAL flips the
ABA-20 "Value/payment predicates" row to the sanctioned list. Do NOT edit
register files yourself.
