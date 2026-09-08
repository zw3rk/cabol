# Independent Astra review: paid-output phase origins

Decision: APPROVE the bounded paid-output phase-origin repair at `07d8facbb73b959a09b677b0acd079a2432bd8e5`. No blocking correctness findings remain. This is an independent review recommendation for controller integration, not integration or push authorization.

Reviewed base: `d5eb11e31c3c7e07d36e70b0f43202ac23e52605`. RED test commit: `1aa1bc007`. Final tip and clean worktree were verified directly. Scope is the three changed paths: `src/backend/residual_sc_fragment.ml`, `test/backend/test_paid_phase_spans.ml`, and `test/backend/dune`. Root CLAUDE instructions and the preserved Karda staged handoff were read. No frontend implementation, published artifact, or qualification claim was reviewed or changed.

## Correctness findings

- All four paid-output entrypoints pass the six phase sites into the private core. Loop traversal, projection, beneficiary/credential/dedup filtering, Value traversal and summation, minimum comparison, and overflow decisions receive their own construction origins. Beneficiary operands use the filter site; minimum operands and the dynamic nonnegative guard retain the threshold site.
- Origins are attached through CPS constructors. No generated-name retrofit, declaration-primary stamping, FIFO, or use override is added. The unchanged name allocator remains independent of operation origins. Distinct accumulator uses retain distinct phase origins.
- `list_walk_null` retains null-before-bound-before-element control flow. Its new optional overflow origin defaults to the previous common span for other callers. Overflow still rejects before head/projection of element M+1. Bound decrement, duplicate handling, credential behavior, nested Map Value traversal, and minimum comparison are unchanged apart from metadata.
- The final representation preserves raw pseudo-lambda binding chains and raw function variables within located applications. Their nearest enclosing construction supplies the correct phase. Primitive operands and semantic decisions retain explicit locations. This preserves the existing structural binding contract; the original residual shape/order test passes unchanged.
- Public `.mli` bytes and generated-name allocation are unchanged. Success fragments keep their own origins. The final test explicitly separates declaration line 75, removed early use line 99, upstream filter line 12, and sibling filter line 112 through O0–O3, with no `use_locs` override.

## Verification

I independently ran the existing final focused binary, without a build:

```sh
OUNIT_RUNNER=sequential timeout --kill-after=30s 120s _build/default/test/backend/test_paid_phase_spans.exe > /private/tmp/cabol-completion-20260908/paid-phase-spans/independent-test_paid_phase_spans.log 2>&1
```

Exit 0; 25/25 tests pass. Log: `independent-test_paid_phase_spans.log` beside this review.

I read the controller final logs: paid phases 25/25; residual fragments 75/75; enrolled route bounds 28/28; located CPS 13/13; located backend 4/4; AST origins 6/6; UPLC provenance 10/10; CPS map snapshot 3/3. All eight `final-*.log` files report OK, 164/164 total. I did not independently rerun these other seven suites. Preserved RED evidence reports 25 cases and 16 failures.

I independently compared the baseline and final signature files: exact equality across 40 records, covering four entrypoints, bounded/unbounded construction, stripped CPS, and O0–O3 stripped UPLC AST plus pretty and compact output. SHA-256: `aca4275d24514869bfe4aac498ecee64e7ebbba65dad3f1adea41da52c7177e6`.

I independently compared the public interface against the base: identical, SHA-256 `145427389b04082424a2e0bfb11d964f1134bb6000805a3e7500657801be44a2`. `git diff d5eb11e31c3c7e07d36e70b0f43202ac23e52605 HEAD --check` exits 0.

## Proof limits

The focused tests establish exact CPS origins, selected live source-map coordinates and occurrence counts, removed-use/sibling isolation, raw/no-source behavior, and tested artifact identity. O2/O3 legitimately remove temporary condition-result names; tests instead assert direct CPS decisions and exact surviving operand origins. The unknown-source check establishes that unlisted filenames do not enter decoded named mappings; it is not exhaustive verification of every generated segment or source endpoint.

Baseline signatures cover the stated fixtures, not every possible input. Existing runtime and structural tests plus unchanged stripped terms support semantic preservation; this is not a new formal equivalence proof. This review does not close Karda completion, recomposed frontend suites, Wave 6, PREP_CEK, or broader source-map qualification. No repository file was edited by this reviewer, and no integration or push was performed.
