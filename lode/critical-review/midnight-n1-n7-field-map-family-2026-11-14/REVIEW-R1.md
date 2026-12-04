# Review: `40c7c023cd..971ea0de0e` (midnight/rebased-uplc-20261110)

Reviewer: Claude Opus 5.5 (read-only; HARDEN scope for this review only).

## Verdict: REJECT

One blocking finding (B1). The N1/N5/N7 fixes are closed. N3 and N4 are closed with caveats. N6 is only partly closed.

## Evidence run (prebuilt `_build` binaries; their sources match HEAD, checked with `cmp`)

- `test_map_input.exe`: exit 0.
- `test_adabasic_map.exe`: 35 OK. `test_pascard_map.exe`, `test_karda_map.exe`, `test_cardalog_map.exe`: exit 0.
- `test_frontend_cli.exe` (includes N3): exit 0.
- `test_midnight.exe -runner sequential -only-test` for N1, the wide decrement test and the GR subtract test: 3 run, OK.
- Not run: `dune build`, the full suite. A toplevel parity probe (typed vs legacy MAP-DATA-INSERT) failed to load: the bytecode `cabol_midnight.cma` is stale ("inconsistent assumptions over interface Cabol_midnight__Map_input").
- Scratch diffs and logs were written to `/tmp/rv_*`. No repository file was changed.

## Blocking

**B1. The Field promotion skips the shared executor audit, and the docs claim more than the code delivers.**
- `midnight_map_policy.ml:1352-1365`: the Field branch never calls `Direct_executor_template.validate_inner`. It marks every exec circuit `"provable"`.
- That audit refuses this exact boundary on purpose: `direct_executor_template.ml:211` "Raw data Field boundaries are unsupported".
- Every Field argument on this route is raw-data. CABOL `USAGE DATA` is raw-data in the source. The four sibling frontends get the same, because `map_input_lower.ml:20` sets `native_type Field` to `usage = Some Data`. Field_policy then emits `fieldPayloadKind: "raw-data"`.
- Result: compile reports `deploymentReady: true` (provable circuit). Invocation then fails: `Midnight_product_values.encode_arguments` refuses raw-data Field at `midnight_product_values.ml:29`, so `encode` exits with `INPUT`.
- USAGE, CURRENT-LIMITATIONS, GAPS and STATE all say "supported … across all five languages … ZKIR v2 and v3". The evidence only covers compile and artifact output.
- The Field branch also skips these consistency checks:
  - `status = ready` and `unavailable = null`
  - ABI entries and boundaries match the exec circuit name sets
  - `returnType` matches between ABI and exec
  - declared wire types and constant ranges
  - `exactByteLength` and `byteLengthPolicy` on Bytes boundaries
  - `boundaryKind`
  - ledger names and types match the cells
- `Direct_package_check.check` relies on this validator for on-disk bundles, so Field bundles get a weaker audit than Uint64 bundles.
- Fix:
  - Extend `validate_inner` with a Field map audit mode, then narrow inside it, as the Uint64 path does with `validate_map_audit`.
  - **Decision needed:** should family `Field` arguments carry raw-data (CABOL DATA) semantics or scalar-field semantics? If raw-data, teach the executor and the argument encoder that payload kind. Otherwise do not mark the circuit provable.
  - Until then, reword the four docs to say "compile/artifact only; invocation not supported".

## Commit 6a80ed2f97: Field map family multiplication

Sound:
- Map_input selects Field mode only when the primary map is `Map_bytes32_field`. The Uint64 arms are unchanged; the one edit adds a `not is_field_ledger` guard on the transfer count. Mixed Field/Uint64 ledgers are rejected (`MAP-INPUT-LEDGER-COUNT` / `MIDNIGHT-MAP`).
- Field entries must be Unit, with exactly one `Insert_disclosed` from a Bytes32 key and a Field value, in either order. Adjust and Uint64 values are refused (tested).
- Lowering: `map_of = MapBytestring→MapData`, Field usage Data, return type `[]`, and an `ExitCircuit` appended.
- Adapter: undisclosed CABOL writes fail earlier with `MIDNIGHT-DISCLOSURE-001` through `ir_errors`, so `of_ir` returns `Invalid`. Malformed shapes return `Outside_subset` and fall through to `prepare_legacy`, where the policy rejects them.
- Policy:
  - exactly one Bytes32 public input and one Field public input
  - key and value trace back to distinct public inputs
  - `disclosure = true`, operation `insert`, `readModifyWrite = false`
  - `returnType "[]"`, no return descriptor, a Null return wire, a single insert
  - no reads, witnesses or branches; opt-in required
- All four siblings call `prepare_map` with ir_major 2 and 3 and assert the capability, `[]`, the v3 `impact` instruction and the bzkir header. Each also has undisclosed and wrong-value negative tests.

Non-blocking:
- **F1. No test proves the typed CABOL route matches the legacy output.** The CLI now routes MAP-DATA-INSERT through the typed lowering (`midnight_product_commands.ml:58-61`). The Uint64 roundtrip asserts exec = golden, native IR = legacy and ABI = legacy. The Field roundtrip checks shape only. I could not verify parity (stale `.cma`). Fix: add the same three equalities to the Field roundtrip.
- **F2. Field metadata check is too loose.** `map_input.ml` arms `Field, _, Some "DATA"` and `Field, Some "DATA", _` accept any picture, and picture "DATA" with any usage. Lowering copies those values. Fix: tighten to `Field, None, Some "DATA"`.
- **F3. Karda diagnostics changed on Uint64 programs.** The commit message says Uint64 diagnostics are preserved.
  - A `MidnightV1.insert` tail now reports `KARDA-MIDNIGHT-MAP-DISCLOSURE` "Standalone Field inserts use disclosedInsert" even on a `ledgerMap` program. It used to report `KARDA-MIDNIGHT-MAP-READ`.
  - `disclosedInsert` on a Uint64 ledger is classified `StoreUnit`, so it fails with a Field arity error or the shared-seam `MIDNIGHT-DECLARATION`.
  - Fix: gate both arms on `!is_field_ledger`.
- **F4. No negative tests for `Cabol_map_adapter.of_ir` on malformed Field IR** (wrong argument count, Uint64 value, a read in the body).
- **F5. Cosmetics:**
  - dead code: `ignore field_desc`, CardaLog `let _ = effect_span`, the unreachable Karda second `StoreUnit` arm, the unreachable PasCard "without disclosure" arm, the unreachable Map_input Field `Map_read` arm
  - wording: inverted fail texts "…key is a public input" (copied from Uint64); the AdaBasic unknown-type message still says "BYTES32 or UINT64"
  - `valueWidth 32` for Field is undocumented
- **F6. N2's residual risk now applies to five languages.** `constrain_bits 256` on a raw-data Field is still not checked against a real prover.

## Commit 971ea0de0e: closing N1, N3–N7

- **N1: closed.** The test parses with `parse_string` (via `parse_midnight_golden`), lowers with `lower_program`, emits with `official_ir_source_candidate_files ~ir_minor:0 ~ir_major:2` and serializes with `serialize_json_text`. It then asserts byte equality with both `.zkir` and both `.bzkir` goldens, and checks there are no diagnostics. It is registered in `suite` and passes. It covers the legacy route only, as R1 asked.
- **N3: closed with caveats.**
  - The test runs `Frontend_cli.run ["compile"; …; "--ir-major"; "3"; …]` with a mock `midnight-zkir 3.1.0` tool and writes the bundle to disk. It pins `compileSucceeded`/`artifactReady`, the v3-generic bzkir header and the minor-0 byte. It is registered and passes.
  - Caveat: the source is a hand-built Uint64 `Map_input` passed in through the `map_source` callback, not a family-language parse.
  - Caveat: the `irMajor` check is `contains "\"irMajor\"" && contains "3"`, which is vacuous. `irMajor`, `9.1.0.1` and `ir-source-v3` also come from the v9 profile fixture, so they do not show that the flag was honored.
  - Caveat: the bundle holds no `.zkir` JSON (only `.bzkir` is a required asset), so there is no on-disk `"major": 3` to check. The bzkir header is the discriminating evidence.
- **N4: closed as R1 requested, but weaker than its comment claims.**
  - Both tests use the ordered `less_than→not→assert→neg→add→constrain_bits` check under the new names, and both pass.
  - In the wide decrement test, the range guard's `less_than`/`not`/`assert` (instructions 6–12) still satisfy the first three needles. If the subtract's own underflow check disappeared, the test would still pass.
  - `"bits": 64` also matches the input range checks on Uint<64> inputs.
  - Fix: anchor the search after the guard, or count occurrences. The dynamic-subtract test is fine.
- **N5: closed.** `d86d295c6e` is an ancestor of HEAD, and its `git patch-id --stable` equals that of `fa077ac6e2` (`e35c4905…`). `fa077ac6e2` remains only in the verbatim critical-review files.
- **N6: partly closed.**
  - Correct: the split between TYPE-001/002 (assigns, `IDENTITY`) and GOBACK-001 (cross-type `GOBACK RETURNING`).
  - Wrong, in all four files: "(`check_program` validates `GOBACK RETURNING` against `program_returns`)". `program_returns` does not exist in `src`. `Type_checker.check_program` does not emit GOBACK-001. The real check is `Midnight_ir.return_type_for_body` (midnight_ir.ml ~14595) through `goback_return_type_diagnostic` (midnight_ir.ml:2294).
  - Also wrong: "`PIC 9(...) COMP-5` (`Uint<N>`)". Any numeric PIC maps to `Uint<64>` whether or not COMP-5 is present (midnight_ir.ml:499-500).
- **N7: closed.** USAGE now says "prover-key/verifier-key slots". The stale phrase appears nowhere else.
- The `c1-map-bytes32-field-v1` docs are accurate about the seam and the five languages, but they overclaim support (B1). The capability id sits next to the Rust profile `c1-bytes32-field-v1` with no explanation. That is an existing convention (the Uint64 ids are split the same way).

## Fix order (to move to ACCEPT)
1. Get a decision on Field semantics. Then route Field through `validate_inner` (B1), or reword the four docs and stop marking the circuit provable.
2. Fix the N6 parenthetical and the COMP-5 wording in all four doc files.
3. F1 parity assertions; F3 Karda gating; F2 metadata tightening.
4. Optional: tighten N3 (parse the manifest JSON, add an `--ir-major 2` vs v3-profile discriminator) and N4 (anchor after the guard).
