# Round 2 review: `40c7c023cd..29ed09fa47` (fixes `f1a4c3e48e`, `29ed09fa47`)

Reviewer: Claude Opus 5.5, read-only, HARDEN scope for this review only.
Round 1: `/Users/angerman/.claude/plans/perform-a-thorough-adversarial-mighty-finch.md`.

## Verdict: ACCEPT

B1 is closed. F1–F5 and N3/N4/N6 are closed. Nothing blocks. Six notes below.

## Evidence (prebuilt `_build`, built 09:25–09:27 after HEAD at 09:24; every changed source `cmp`-identical to `_build/default`)

- test_map_input.exe exit 0; test_karda_map, test_pascard_map, test_adabasic_map, test_cardalog_map, test_frontend_cli exit 0.
- test_product_map_admission.exe, run with dune's env (`env -i`, `CABOL_BOARD_SOURCE=…`, `CABOL_MIDNIGHT_MAP_READS=`): 24 tests OK.
  The first run, without `CABOL_BOARD_SOURCE`, failed with `Not_found`. That was a setup fault in my run, not a code fault.
- test_midnight.exe, only `Midnight backend:115` and `:116` (subtract delta, wide decrement): 2 run, OK.
- The wide-decrement fixture was rendered with `cabol.exe compile` into `/tmp/rv2_wd/out` to read the real op order.
- No repo file was changed. Scratch files: `/tmp/rv2_*`.

## B1: closed
- `validate_for_product`, Field branch (`midnight_map_policy.ml:1352`): calls `validate_field_map_audit` first, then checks opt-in, then calls `narrow_field_capability`. Circuits now come from the audit. The hard-coded `"provable"` is gone.
- `validate_field_map_audit` is `validate_inner ~map_audit:true ~map_rmw:false ~field_map_audit:true`. Only these differ in field mode:
  - map compact/key/value (`Map<Bytes<32>, Field>`)
  - `mapOf.value_type = DATA`
  - value boundary must be `boundaryKind field`, `mapType DATA`, `fieldPayloadKind raw-data`, `fieldPayloadShape non-empty-data-payload`, with no width or range keys
  - raw-data Field scalar boundaries are allowed only when the shape is `non-empty-data-payload` and there is no range policy
  - `query-map-read` is refused
- All shared checks still run before narrowing:
  - `status = ready`, `unavailable = null`
  - ABI entries and boundary circuit name sets equal the exec circuits
  - `returnType`
  - wire types and constants
  - `Bytes<N>` `exactByteLength`/policy
  - `boundaryKind`
  - ledger cells vs storage
  - `query-map-insert` (`disclosure = true`, `mapWrite`)
  - definite-assignment `flow`
  - termination
  - classification from `!query`, so the circuit is `provable`
- Raw-data circuit results and witness results are still refused in field mode.
- `Direct_package_check` and `Direct_lifecycle` reach the same audit through `validate_for_product`.
- Admission test:
  - `map_raw_data` refuses for `""`, `0`, `yes`, `2`, `true`, and admits with `c1-map-bytes32-field-v1` under `1`
  - `map_raw_data_twice` refuses under `""`, `0`, `1`
  - the audit returns Ok on the enrolled exec, and Error on a conflicting `contract`
- Docs: all four files say compile/artifact/proof-adapter only, and say encoding and invocation are unsupported. I checked every claim against code:
  - `src/midnight_product_values.ml:29` rejects raw-data/DATA
  - `runtime/midnight/values.mjs:36` fails "Raw data fields are unsupported"
  - Rust `UPDATE_REGISTRY_ENROLLMENT` uses profile `c1-bytes32-field-v1` (`map_registry.rs:248`) and is listed in `enrolled_map_boundaries()`

## F1–F5: closed
- **F1:** typed exec equals the golden; native IR equals legacy for ir_major 2 and 3; ABI equals legacy after stripping `frontendProvenance` and `sourceMapSpans`.
- **F4:** `of_ir` returns `Outside_subset` for each malformed case: one argument, a Uint64 value argument, and an extra body statement.
- **F2:** `map_input.ml` now has `Field, None, Some "DATA"` only, and the Field-ledger `Map_read` Uint64 arm is gone.
- **F3:** both Karda tail arms are gated on `!is_field_ledger`. `test_uint64_tail_insert_still_read` asserts `KARDA-MIDNIGHT-MAP-READ` for both the `disclosedInsert` tail and the `insert` tail on `map_balance.karda`.
- **F5:** dead bindings removed (`ignore field_desc`, CardaLog `effect_span`, the Karda `StoreUnit` arm, the PasCard arm).
  - The PasCard fallback still diagnoses: `check_insert_stmt` emits `PASCARD-MAP-CALL` for any call that is not `insert`.
  - Messages now say "must trace to the entry's public … input". AdaBasic now lists FIELD.
  - `valueWidth 32` is commented.

## N3/N4/N6: closed
- **N3:** the test parses the manifest with Yojson and asserts the exact values `profile.irMajor = 3`, `ledgerVersion "9.1.0.1"`, `era "V3_ledger9"`, `serializer.format "ir-source-v3"` and `serializer.major 3`. The `--ir-major 2` run against the v3 profile must exit 4 with `MIDNIGHT-PRODUCT-ENVIRONMENT`.
- **N4:** the real op order is:
  - guard: `less_than`(12), `less_than`(15), `cond_select`, `not`(19), `assert`(20)
  - subtract: `less_than`(21), `not`, `assert`, `neg`, `add`, `constrain_bits`, `bits 64`(28)
  The two ordered triples are now distinct, so the test discriminates.
- **N6:**
  - all four files name `Midnight_ir.return_type_for_body` (midnight_ir.ml:14595) via `goback_return_type_diagnostic` (:2294)
  - all four say "numeric `PIC 9(...)` items (`Uint<64>`)", which matches midnight_ir.ml:499-500
  - the `program_returns` and COMP-5 wording is gone

## Non-blocking notes
1. **Narrower 64-bit pin.** `[add; constrain_bits; "bits": 64]` is ordered but not adjacent. If the subtract's abort width changed, a later `"bits": 64` in `officialIrSourceJsonCandidateMap` (line 34) would still match. Fix: anchor on the instruction object.
2. **Weak stale-metadata mutation.** The admission negative only changes `contract`, which `validate_inner` rejects in its first lines. Fix: add one mutation each for `returnType`, a boundary circuit name, and value `boundaryKind`.
3. **Stale test label.** "raw-data map still refuses with flag off and on" now also tests admission under `1`. Fix: rename it.
4. **Misplaced doc comment.** In `direct_executor_template.mli`, the Uint64 doc comment now sits right after `validate_field_map_audit`, so odoc attaches it there and `validate_map_audit` loses its doc. Fix: move the new `val` below the comment and give it its own doc.
5. **Source-map precision and test strictness.**
   - The typed route maps `ExitCircuit` to the entry span (`map_input_lower.ml:163`), not to the EXIT-CIRCUIT statement.
   - The parity test strips `sourceMapSpans` recursively, so it hides every span difference, not only this one.
   - Fix: carry the statement span, or strip only the ExitCircuit span.
6. **Cosmetics and a misleading label.**
   - `?(field_map_audit=false)` needs `[@warning "-16"]` and is always passed. A required `~field_map_audit` would be simpler.
   - Karda `| _ -> []` drops exhaustiveness.
   - F4's "read in body" case appends a `Return`, not a map read. It hits the same body-shape rejection, but the label is wrong.
   - F6 from Round 1 (raw-data `constrain_bits 256` vs a real prover) is still open, in the backlog.
