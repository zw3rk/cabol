## Verdict: FAIL before stacking

The tag/arity gate is structurally sound, but the candidate has one capture bug in its reserved-hole design.

### Blocking defect

The public `context_var` can equal the internal marker `__a4g_script_info_gate_hole`.

- [`validate_context`](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:85) accepts every nonempty, whitespace-free value.
- The fixed marker is declared at [line 335](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:335).
- Decoder paths emit the frontend context as a free `TVar`, for example [line 771](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:771) and [line 1556](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:1556).
- Finalization substitutes every free occurrence of the marker at [lines 3067–3082](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/src/backend/residual_sc_fragment.ml:3067).

Therefore, a caller using the accepted context name `__a4g_script_info_gate_hole` has its real ScriptContext reference replaced by the gate function. Canonical valid input then fails or is corrupted. `substitution_is_safe` cannot prevent this because it checks capture by the replacement binder; it cannot distinguish an intended gate-hole occurrence from a public context occurrence with the same spelling.

The collision test only covers `a0` and `a1` at [lines 1947–1994](/Users/angerman/Projects/zw3rk/cabol-s02-cleanroom-20260813/test/backend/test_residual_sc_fragment.ml:1947). The removed-call mutant tests that a free marker fails compilation, not that a public context cannot alias it.

This violates the frozen requirements that the reserved hole cannot be captured and that valid public binding edges remain unchanged.

Smallest safe repair:

- Reject the exact reserved marker in `validate_context` with a controlled `A4G-E-CONTEXT` result; or
- If arbitrary public names must remain valid, replace the overloaded string marker with explicit fragment metadata.

The first option is much smaller, but it makes one previously accepted name reserved and should be treated as an explicit pre-public API decision.

Required tests:

- The exact marker is rejected through `wrap_context`, `with_decoded_context`, and direct dispatch entry points.
- Near-marker names and `a0`/`a1` still compile and evaluate correctly.
- The normal final term has no free marker.
- Existing mutation, collision, determinism, call-count, cap, backend, and PluC gates remain green.

### What otherwise passes review

For non-colliding context names, the implementation matches the approved architecture:

- The gate receives already-unconstrained `sc_fields`.
- It performs fixed `HeadList×3`, `TailList×3`, and final `NullList` outer validation.
- It extracts field 2, applies `UnConstrData`, requires Spending tag 1, performs two tails and a final null check, then invokes the callback.
- Short lists, excess fields, wrong tags, and non-Constructors fail.
- Outer tag 0 precedes the gate. TxInfo tag 0/arity 16 precedes business logic.
- All three paths use the gate: `wrap_context`, `with_decoded_context`, and direct dispatch.
- Counts are M8=3, callback=1, direct=5.
- Direct-dispatch redeemer aliasing is lexically valid. Term and continuation namespaces do not conflict.
- `has_free_gate`, the full name census, and substitution cover every CPS constructor and encoded lambda binding.
- Private `aN` allocation is deterministic and avoids term variables, binders, continuation names, and public evidence.
- There is one closed gate binding and no alpha-renaming or global replacement.
- Strict evaluator classification, malformed route tables, live mutants, old 3A controls, peer controls, and artifact determinism are substantive.
- No unrelated test weakening was found.
- Size gates pass:

  - M8: 97,915 pretty; 46,541 compact; 29,647 map.
  - Direct overhead: 43,016.
  - Compact has 3,459 bytes of margin.
  - The cost is measured in the final compiled artifacts; it is not hidden outside the measurement.

- `make test-backend` and `make test-validity-arity-pluc` pass. The latter uses PluC 0.2.0, although its malformed cases are retained S-01 validity cases rather than malformed ScriptInfo cases.
- The diff contains only the two authorized tracked files. `git diff --check`, ACL, and trailer checks pass.

### Broad-failure classification

| Area | Classification |
|---|---|
| PasCard threshold-v2 flat envelope | Stale size envelope after the mandatory gate; requires separate measured review, not an automatic cap increase |
| PasCard recovery-vault fingerprint/size evidence | Stale artifact baseline |
| AdaBasic FC01 and FC03 exact PluC costs | Stale cost baselines |
| AdaBasic A1b flat ceiling | Stale size envelope pending measured review |
| AdaBasic FC05 exact Source Map V3 names | Reviewed source-map migration: retired outer-shape operations disappear |
| CardaLog FC01 association/matrix/PluC | Stale non-canonical fixture |
| CardaLog bounded-auth live context | Stale non-canonical fixture |
| CardaLog FC03 matrix/PluC and C8 FC03 runtime | Stale non-canonical fixture |
| CardaLog FC05 retained artifact | Stale artifact baseline |
| CardaLog C8 mapped-site count 62→59 | Stale source-map baseline |
| Karda semantic/live/CLI/PluC failures | Stale non-canonical fixtures |
| Family native identity, Karda only | Stale non-canonical Karda fixture |
| Family portfolio | Pass |
| Genuine broad-suite S-02 regression | None shown; the reserved-hole defect is missed by the suites |
| Unrelated failures | None |

The serialized source-map drift alone is not my source-code blocker. `loc_map`, `use_locs`, `use_site_names`, generated identities, and semantic sites remain stable. Named mappings for removed outer-shape operations naturally disappear, while private gate names remain absent. Migration must nevertheless compare exact before/after sets and allow only retired `shape_script_context_*` mappings. Any lost semantic site, surviving public binder, or added private `aN` mapping must fail.

### Required integration order

1. Repair the reserved-hole collision in this source worktree.
2. Rerun focused tests, `dune build @install`, backend, PluC, caps, determinism, ACL, and a fresh cleared-context Sol review.
3. Keep the source commits only on a staging branch.
4. In isolated FE worktrees, migrate canonical fixtures first:

   - CardaLog FC01, bounded-auth, FC03, and tooling FC03.
   - Karda K1B, FC01, FC03, FC05, CLI, aggregate tests, then the controller-owned family-native helper.

   Use canonical Spending `Constr 1` with exactly two fields. Do not change business expectations.

5. Only after semantic suites pass, review exact artifact/cost/size/source-map baseline migrations for PasCard, AdaBasic, and CardaLog. Do not raise a hard cap without separate authorization.
6. Require each language’s full test and examples gates, strict malformed ScriptInfo evaluator coverage, real PluC canonical coverage, manager review, and fresh Sol review.
7. Merge the repaired S-02 and dependent FE commits as one green integration stack. Do not integrate the current two commits alone.
8. Keep parity unchanged at **0 example / 16 test-only / 0 absent**. These migrations do not promote any cell.

No files were edited.
