# Verdict: PASS-SOURCE-CANDIDATE

The repaired three-commit S-02 candidate passes source, architecture, correctness, and gate review. The original capture defect is closed. This is not approval to integrate these commits alone.

## Reserved-hole repair

The repair is minimal and complete:

- The marker is defined before validation at [residual_sc_fragment.ml:57](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:57).
- `validate_context` rejects exactly `__a4g_script_info_gate_hole` with `A4G-E-CONTEXT` at [residual_sc_fragment.ml:87](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:87).
- Other validation rules are unchanged.
- Wrapper constructors validate through `builder` before producing a decoder term.
- `with_decoded_context` validates before allocating the decoder or invoking the callback at [residual_sc_fragment.ml:1142](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:1142).
- Direct `dispatch_redeemer_int` validates before site, branch, or term processing at [residual_sc_fragment.ml:1308](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:1308).

The test at [test_residual_sc_fragment.ml:397](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/test/backend/test_residual_sc_fragment.ml:397) covers the exact marker through wrapper, decoded, and direct entry paths. It also proves that the decoded callback is not invoked. Both near markers compile and evaluate as `Success Unit` through all three routes.

The pre-fix red evidence is real: the wrapper path accepted the exact marker. The repaired suite now rejects it with the controlled error.

## Gate and control flow

The closed gate at [residual_sc_fragment.ml:429](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:429) implements the frozen architecture:

- Exactly three outer `HeadList` operations.
- Exactly three outer `TailList` operations and a final `NullList`.
- Extraction of TxInfo, redeemer, and ScriptInfo.
- One `UnConstrData` for ScriptInfo.
- Tag equality against `P.ScriptInfo.spending_tag`, which is 1.
- Two ScriptInfo tails and a final `NullList`.
- Callback invocation only from the accepted tag-and-arity branch.

Short outer lists, non-Constr ScriptInfo, tag 0, and arities 0, 1, and 3 reach evaluator failure. Canonical tag 1/arity 2 retains positive and negative business outcomes.

Every route first checks ScriptContext tag 0, then calls the gate over already-unconstrained fields, then validates TxInfo tag 0/arity 16 before business logic:

- Wrapper: [residual_sc_fragment.ml:703](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:703)
- Decoded callback: [residual_sc_fragment.ml:1229](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:1229)
- Direct dispatch: [residual_sc_fragment.ml:1486](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:1486)

Direct-dispatch redeemer threading remains lexically valid. The identity continuations preserve the existing generated binders while consuming the TxInfo and redeemer selected by the gate.

## Capture, shadow, and finalization audit

No remaining capture, miss, or shadow defect was found.

- `has_free_gate` respects `TLet`, continuation parameters, and encoded lambda binders across every CPS constructor.
- Term and continuation namespaces remain separate.
- `census_names` includes term variables, binders, continuation names, parameters, and uses.
- Deterministic `aN` allocation avoids the complete term census and public evidence names.
- `substitution_is_safe` guards the replacement binder.
- Substitution changes only free marker occurrences.
- Finalization adds one outer `TLet` only when a free hole exists at [residual_sc_fragment.ml:3071](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:3071).

Because `fragment` and `decoded_context` are abstract, `context_var` was the public route by which a legitimate free term edge could alias the marker. Exact-name validation closes that route. Generated binders cannot spell the marker, and site/scope names are encoded or remain metadata.

Normal finalized routes have no free exact marker. They contain one closed gate with exact calls:

- Composed M8: 3
- Decoded callback: 1
- Direct Claim/Cancel: 5

The combined `a0` context and `a1` public-site control passes. Gate binders avoid both. Identical private-name construction histories allocate distinct peer names without deduplication. Private gate names are absent from location and use evidence. `fragment.generated_names` is abstract; the tests use the strongest public equivalent, while construction makes leakage impossible because gate names are allocated only after the fragment metadata exists.

## Test-strength review

The tests are substantive:

- Strict classification accepts only `Success Unit`; only actual `Failure` satisfies rejection.
- The full malformed table runs through wrapper, decoded, direct, and composed routes.
- Effective live mutants prove that tag 0, one-field, three-field, and early-callback gates would be detected.
- Removing a real call leaves a free marker, fails the structural contract, and fails compilation.
- The restored 3A checks retain output, valid-range, signatory, callback-boundary, no-early-unwrapping, no-list-length, and no-`TSelect` protections.
- Exact public location/evidence expectations remain intact.
- CPS, pretty UPLC, compact UPLC, source map, and fingerprint determinism pass.
- The compact cap was strengthened from `<= 50,000` to `< 50,000`; no cap was raised.
- No forbidden implementation technique or attribution trailer appears.

## Independent verification

All rerun commands passed:

- `timeout 1200 dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential`: 29/29
- `timeout 1200 dune build @install`: PASS
- `timeout 1200 make test-backend`: 36/36, 46/46, 29/29
- `timeout 600 make test-validity-arity-pluc`: PASS with PluC 0.2.0
- Base-to-tip `git diff --check`: PASS
- ACL: only the two authorized tracked files
- Three commits exactly; no forbidden trailer

Measurements:

- M8 pretty/compact/map: `97,915 / 46,541 / 29,647`
- Compact margin: 3,459 bytes
- Direct whole/Claim/Cancel pretty: `167,486 / 103,477 / 20,993`
- Direct overhead: `43,016`, below 51,000

The PluC command remains the retained S-01 validity/arity gate. It does not replace the required downstream per-language canonical ScriptInfo PluC evidence.

## Broad failures and required migration

No broad failure shows a genuine S-02 product regression.

- PasCard: threshold-v2 flat envelope and recovery-vault fingerprint/artifact baselines are stale.
- AdaBasic: FC01 and FC03 PluC cost baselines, A1b flat envelope, and FC05 exact source-map names are stale.
- CardaLog: FC01, bounded-auth, FC03, and tooling FC03 use non-canonical ScriptInfo fixtures. FC05 retained artifacts and the C8 mapped-site count are stale baselines.
- Karda: K1B, FC01, FC03, FC05, CLI, aggregate, and family-native paths use non-canonical fixtures.
- Family portfolio passes. Family native identity fails only on Karda’s stale fixture.

Required order:

1. Keep all three S-02 commits on staging.
2. In isolated FE worktrees, migrate CardaLog FC01, bounded-auth, FC03, and tooling FC03 fixtures.
3. Migrate Karda K1B, FC01, FC03, FC05, CLI, and aggregate fixtures, then the controller-owned family-native helper.
4. Use canonical Spending `Constr 1` with exactly two fields. Do not alter business expectations.
5. After semantic suites pass, separately review PasCard, AdaBasic, and CardaLog cost, size, fingerprint, artifact, and source-map migrations. Do not raise a hard ceiling without authorization. Source-map changes may remove only retired outer `shape_script_context_*` mappings; semantic sites and public binders must remain.
6. Require full language test and example gates, strict malformed-ScriptInfo evaluator coverage, real canonical PluC coverage, manager review, and fresh Sol review.
7. Run the controller backend, family portfolio/native identity, PluC, and parity audit/self-test/generated-view gates.
8. Integrate the repaired S-02 commits and all dependent FE fixture/baseline commits as one green stack.

Do not integrate the source candidate alone.

Parity remains exactly **0/16 `example`, 16/16 `test-only`, 0/16 `absent`**. This repair does not promote a cell.
