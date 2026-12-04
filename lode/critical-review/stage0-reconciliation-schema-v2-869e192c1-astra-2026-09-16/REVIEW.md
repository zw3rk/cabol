# Schema v2 `869e192c1` bounded Astra review

**REJECT. Commit `869e192c1bd6da262ab395192ec233b220790576` is not ready for the full gate.** The root comparison is corrected, and the new focused tests pass. Several retained coverage requirements remain incomplete.

Reviewed the exact two-file diff from `39b391c`, the preserved rejection, and affected helpers. No candidate files were edited. No full gate ran.

## 1. The enrolled delimiter matrix is still missing

The delimiter test at `scripts/test/family/test_locked_surface_occurrence_schema.py:3784` remains a synthetic `_validate_context_graph` test. This correction adds no enrolled collision DAG, non-colliding delimiter control, or genuine qualified cycle through ordinary, constructor and declared-dependency edges. The required public-route, derivation and protected-write assertions therefore remain absent.

The newly enrolled long-product, descendant-first host and unknown-tail tests are useful additions and passed.

## 2. Constructor reference and qualifier coverage remains partial

The malformed `product_ref` test is unchanged: it accepts any validation error, does not assert derivation, and does not enable actual CLI commands.

The new qualifier DAG matrix at `scripts/test/family/test_locked_surface_occurrence_schema.py:3968` adds omitted/null/local controls and exact malformed-qualifier diagnostics. However, malformed cases cover only existing output. They do not assert the exact derivation diagnostic or the returned hash/inode/mtime preservation values.

Its `expected_outputs` assertion combines unqualified local IDs from both authorities into one set. That assertion does not establish the complete qualified output inventory for each producer.

## 3. Actual CLI preservation and receipt controls need complete assertions

The expanded receipt negatives now exercise standalone outcomes, all seven routes, catalog requirements, both checker audit APIs, derivation and actual CLI commands. Those tests passed.

However, matching-integer controls still omit `subprocess_cli=True`, leaving the new actual-command negatives without their corresponding positive controls.

Both enrollment helpers capture write hash/inode/mtime **before** running the CLI subprocesses. Their final preservation check compares bytes only. Consequently, the asserted inode/mtime values establish in-process preservation, not preservation across actual commands. Capture and compare destination state around each actual command, including absence, bytes, hash, inode and nanosecond mtime.

No new narrow sensitivity controls appear in this diff. No separate sensitivity receipt was supplied. The retained requirements for restored recursion, delimiter joining, removed cycle checks and Python equality remain to be demonstrated against the completed matrices.

The production root correction at line 1279 correctly uses iterative `_typed_equal`; the prior Boolean/integer root-conflict counterexample now rejects.

Bounded verification:

| Command suffix after `PYTHONDONTWRITEBYTECODE=1 timeout … python3 scripts/test/family/test_locked_surface_occurrence_schema.py` | Result |
|---|---|
| `15 …test_conflicting_root_authority_uses_typed_identity -v` | Exit 0; 1 test, 0.002 s |
| `90 …test_enrolled_unknown_product_tail_is_refused_before_write …test_enrolled_long_product_and_descendant_first_host_dags -v` | Exit 0; 2 tests, 11.820 s |
| `90 …test_receipt_payload_identity_preserves_json_scalar_types …test_constructor_qualifier_dag_controls_cover_derivation_and_cli -v` | Exit 0; 2 tests, 66.615 s |

Each abbreviated test name above has the exact prefix `OccurrenceSchemaV2Test.`.

The smallest remaining work is test-only within the existing ACL: add the enrolled delimiter matrix; complete reference/qualifier DAG cases and qualified output assertions; enable receipt CLI positive controls; assert exact derivation/refusal results and destination state after actual commands; then retain the requested sensitivity evidence. Obtain fresh bounded review before scheduling the full gate. No integration acceptance is granted.
