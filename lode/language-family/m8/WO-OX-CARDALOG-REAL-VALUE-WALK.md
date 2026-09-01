# WORK ORDER — CardaLog / replace legacy teaching-Value walk

**Lane:** `cardalog`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-real-value-walk-r1`
**Branch:** `family/cardalog-real-value-walk-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`
**Test target:** `make test-cardalog`
**Planning base:** `f1153f91`; re-pin the reviewed lane tip before dispatch
**Dispatch state:** blocked until the user approves removal of teaching-shape acceptance

## Goal

Replace the remaining teaching-Value output walk in
`src/cardalog/relcore.ml` with fail-closed traversal of the real Plutus V3
Value shape, `Map CurrencySymbol (Map TokenName Integer)`. Keep CardaLog's
host-saturation and bounded-residual architecture unchanged.

## Acceptance (must all hold)

1. Compile exactly one retained artifact through the exported
   `Cabol_cardalog.Relcore.compile_residual_sc_outputs_sum` path. Evaluate that
   same artifact repeatedly with
   `Cabol_backend.Eval_reference.evaluate_validator_with_data` against default
   real `Map_ada` ScriptContext values. At threshold 10, output quantities
   `[6; 4]` accept and `[2; 1]` reject. Separately smoke-test the exported
   `Relcore.eval_residual_sc_outputs_sum` convenience function, which recompiles
   internally, so it cannot remain broken behind the same-artifact proof.
2. Mutate one ADA quantity on the same artifact and require the opposite
   verdict. Well-formed unrelated assets before and after the ADA entry do not
   change the ADA sum. Duplicate outputs keep the existing list/bag behavior;
   do not inherit beneficiary filtering or Set deduplication from a different
   shared residual helper.
3. Require exact evaluation classification. The old `Constr 0 [I lovelace]`
   teaching Value and each relevant malformed shape are actual
   `Eval_reference.Failure`, never `Unsupported`, non-Unit success, Boolean
   collapse, or an exception: non-Map outer Value; non-Map ADA inner value;
   non-bytes currency/token key; non-integer ADA quantity; wrong TxOut tag or
   arity. Do not overconstrain an unrelated asset branch that the walk
   deliberately skips in full.
4. Pin structural evidence for two nested `unMapData` walks, byte-key equality,
   `unBData`, and `unIData`, with no teaching-Value `unConstrData` in the Value
   decoding subgraph. The full artifact legitimately retains `unConstrData`
   for ScriptContext, TxInfo, and TxOut. Keep the recursive output-list walk
   O(1) in generated artifact size and preserve the public function's “sum
   every output” semantics.
5. Remove the legacy walk or make it unreachable from the exported CardaLog
   path. Remove the test's `Teaching_constr` positive opt-in and update stale
   lane comments/audit statements. This is an observable correction to an
   exported library path. Do not dispatch until the user confirms that the old
   teaching-shape acceptance may be removed; a middle-manager cannot grant
   that authority.
6. Tests call the named shipped compile/evaluate entry points. Do not reproduce
   compiler/evaluator logic in tests.
7. Run the exact bounded gate below. Commit when green.

```sh
timeout 600 nix develop -c dune build test/cardalog/test_cardalog.exe
timeout 600 nix develop -c dune exec test/cardalog/test_cardalog.exe
timeout 600 nix develop -c dune exec test/backend/test_residual_sc_fragment.exe
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-portfolio
git diff --check
```

## Non-goals

- General on-chain Datalog, L-C3D, LSP, or external audit work
- Changes to shared kernel/backend/substrate code
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the green command/output, commit hash, changed paths, and one-line notes
for any honest residual or blocker.
