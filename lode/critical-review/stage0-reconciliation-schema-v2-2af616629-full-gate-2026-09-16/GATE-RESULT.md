# Stage 0 reconciliation schema v2 `2af616629` full-gate result

Date: 2026-09-16  
Candidate: `2af6166296348293c6d2d18537cadc109bd32dee`  
Candidate tree: `0f7048f6b0ed83af1b3dc7f295f1b1370f4783da`  
Bounded review: `0317f74c4` (`ACCEPT` for the languages/metadata correction only)  
Full-gate verdict: **REJECT**

## Protected state

- Candidate ledger SHA-256: `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256: `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`
- The candidate worktree was clean before and after these commands.
- No ledger, candidate source, test, or controller implementation file changed.

## Official Make gate

Command:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 240 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `2`.

The migration-ledger suite passed:

```text
Ran 58 tests in 0.428s

OK
```

The occurrence-schema suite printed unittest error markers and then reached the
Make recipe's 120-second inner timeout:

```text
make: *** [Makefile:71: test-locked-surface-reconciliation-schema] Error 124
```

This run does not qualify the candidate.

## Extended diagnostic run

Command:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 240 python3 scripts/test/family/test_locked_surface_occurrence_schema.py
```

Result: exit `124`. The suite exceeded 240 seconds. Before termination it
printed eight error markers, six failure markers, and later error markers. This
showed that the Make timeout was not the only blocker, but termination prevented
complete tracebacks.

## Fail-fast diagnosis

Command:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 scripts/test/family/test_locked_surface_occurrence_schema.py -v -f
```

Result: exit `1`; 37 tests ran in 92.570 seconds.

The first failing case was:

```text
test_dependent_closure_subjects_return_structured_errors_on_all_routes
  (subject='null') ... ERROR
```

The test introduced a malformed dependency binding before
`_public_runtime_enrollment` built its expected valid document.
`checker.expected_document` therefore raised:

```text
ExpectedDocumentError: dependency execution-parse has an empty or malformed binding;
dependency execution-parse has an empty or malformed binding
```

The exception occurs during fixture setup, before the intended public-route
assertions. The remaining error and failure markers still require diagnosis.

## Required correction

Repair all observed errors and failures without weakening assertions. Malformed
input tests must first establish a valid expected document, then apply the
target mutation to every public path. Keep canonical fields only; do not add
aliases, fallback parsing, adapters, or compatibility behavior. After focused
red/green evidence, rerun the complete bounded Make gate and obtain a fresh
independent cumulative review before integration.
