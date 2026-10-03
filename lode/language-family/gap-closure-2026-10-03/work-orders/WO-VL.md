# WORK ORDER — Lane V-L (cardalog value relations)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-vl-gap01`,
branch `family/vl-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the cardalog half of the **value/multi-asset access** gap class
(gap-closure census `../census-stage0.json`: cardalog 57 limitation-bullet hits; CLG-15 register row
"no input/own-output/value relations"). Extend the imported
`cardano_plutus_v3` relation set with bounded value relations, following
the `tx_output/2` precedent (pkh+lovelace only today).

## Design constraints (controller-set)

1. **Style**: checked imported relations with fixed modes/determinism
   (CLG-06, CLG-12): ground-first calls, enumerations explicitly bounded
   via `traversal_bound/2` (CLG-13), arithmetic only after grounding
   (CLG-07). Lowercase snake relation names; no aggregates beyond
   `count/2`/`sum/3` (CLG-11 caveat stands unless you also implement their
   checked lowering — if you do, document it as part of this lane).
2. **Minimum relation set** (semantics fixed; arities to fit):
   - `tx_output_value(TxInfo, Party, Cs, Tn, Qty)` — per-output asset
     quantity enumeration (nondet, bounded) OR summed view — choose ONE
     semantic per relation name and document the mode declaration;
   - lovelace variant `tx_output_lovelace(TxInfo, Party, Amount)`;
   - summed per-asset totals as det relations (e.g.
     `sum_output_asset(TxInfo, Party, Cs, Tn, Total)`) usable as
     `sum/3` inputs;
   - input-side mirror (`tx_input_value/…`, `sum_input_asset/…`);
   - mint-side `tx_mint(TxInfo, Cs, Tn, Qty)` (spending-context view of
     the mint field);
   - own-script party: if `script` as a Party needs own-identity substrate
     that does not exist yet, ship pubkey-keyed forms + explicit finding
     (lane I-*), never an approximation.
3. **Modes/determinism directives** per CLG-12 for every new relation;
   traversal bounds per CLG-13 where a relation enumerates.
4. **Fail-closed**: malformed value structure fails the relation (ordinary
   clause failure is rejection — CLG-03); absent asset = 0 for summed
   forms. Document per relation.
5. **Route reality**: cardalog's `check` rejects the locked fixture today.
   New relations must check additively in the schema/relations modules —
   mirror `tx_output/2` and `tx_signer/2` (`src/cardalog/cardano_relations.ml`).

## ACL (write only)

- `src/cardalog/`
- `test/cardalog/`
- `lode/language-family/gap-closure-2026-10-03/lanes/VL-REPORT.md`

## Exemplars to study first

- `src/cardalog/cardano_relations.ml*`, `checked.ml*`, `fact_catalog.ml*`
  — how imported relations, their checks, and bounds are implemented.
- `test/cardalog/` relation check tests.
- `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
  CLG-06..CLG-15.

## Definition of done

Per COMMON-LAWS plus: each relation has (a) a check-positive test on a
minimal locked-module file, (b) a semantic test asserting the resolved
facts/lowering on a concrete case, (c) a located diagnostic test (unground
arithmetic, unknown relation, bad bound). REGISTER PROPOSAL amends the
CLG-15 row with the sanctioned relation list. Do NOT edit register files
yourself.
