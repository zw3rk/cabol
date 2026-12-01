Both runs are still going: the dune build is compiling at `-j 1` on a loaded host, and the Rust proof-adapter tests are running. I'll pick up when they finish.

# Claude Fable review: Midnight `c5fa525287..HEAD` (R2)

**Reviewer:** Claude Fable (model `claude-opus-5-5`), independent architecture and security review
**Branch:** `midnight/rebased-uplc-20261110`
**Commits:** `2cc9b1e4b`, `63c5688c6`, `db54d4c48`
**Date:** 2026-11-14

## Verdict: **ACCEPT**

There are no blocking findings. The goldens are authentic compiler output, and every digest is correct. The subtract tests now lock the correct checked lowering, and no assertion was weakened to get there. All focused checks pass. Below are 7 non-blocking findings: 3 about test strength, 2 about doc precision, and 2 about provenance or residual risk.

## Findings by slice

### `2cc9b1e4b`: ZKIR/BZKIR goldens and R1–R3

**Verified:**
- **The goldens are authentic.** I wrote a throwaway probe that runs the real `parse → Midnight_ir.lower_program → Direct_zkir_emit.official_ir_source_candidate_files ~ir_minor:0 ~ir_major:2` route. For both circuits, the regenerated text is byte-identical to the committed `.zkir.golden`. Both declare `version = {"major":2,"minor":0}`.
- **Serialization round-trips.** `Zkir_binary_emit.serialize_json_text` on `zkir.update_balance.zkir.golden` produces exactly `zkir.update_balance.bzkir.golden` (`3bae38a3…3608`). The same holds for `update_registry`, giving `ead8408f…d483`, which is the committed `.bzkir`. Serializing the regenerated text gives the same bytes in both cases.
- **The pinned digests match the files.** `shasum -a 256` gives `662e1828…efc7` and `03683bf7…de31` for the two `.zkir` goldens and `ead8408f…d483` for the `update_registry` `.bzkir`. These equal `UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT`.
- **R1 is closed.** The `bzkir`, `zkir-text`, `prover-key`, `verifier-key` vocabulary is correct. Recomputing the label hashes reproduces the current prover/verifier placeholders. It also reproduces the *replaced* placeholders (`cbb9b844…`, `3ce9f4fe…`, `4d9bfc8c…`), which confirms the old slot spellings were `zkir-text` and `bzkir`. `pending_key_slots_recompute_from_label_hash` asserts equality for the pending slots and inequality for the enrolled ones.
- **R2 is closed.** `golden_digests_match_enrolled_rows` hashes exactly 10 on-disk goldens: source, ABI, exec, bzkir and zkir for each of the 2 rows. It also checks the 2 canonical layout freezes.
- **R3 is closed.** The new `check_call_arguments` doc matches the code. All five known keys are parsed whenever present, and a malformed value returns `map-callargs-malformed` on every circuit. Unknown keys are never read.
- **Runtime stays fail-closed.** `map_adapter.rs:1707–1738` checks all four slots before any proof step. So the two remaining placeholders still fail closed.

**Non-blocking:**
- **N1 (test gap).** No OCaml test regenerates the new `.zkir` goldens from the compiler. R2 ties the registry to the file bytes, but if the compiler drifts, the runtime fails closed silently and no test goes red. A small OCaml golden test doing what my probe did would close this.
- **N2 (residual risk, older code).** The `update_registry` golden starts with `constrain_bits var 0 bits 256` for the 32-byte `Field` payload. It comes from the generic `width * 8` rule (`direct_zkir_emit.ml:13443`) in the existing Field-widening lowering, not from this commit. No prover has consumed this IR yet. On a ~255-bit scalar field it is at best a no-op, and I did not check whether upstream accepts `bits = 256`. The pending key slots keep this fail-closed. Please check it at the real controller run.

### `63c5688c6`: ZKIR v3 coverage across the language family

**Verified:**
- **AdaBasic, PasCard, Karda, CardaLog.** Each suite runs `Product_service.prepare_map` and `prepare_map_privacy` with `~ir_major:3`. That calls `prepare_legacy`, a real v3 lowerability gate that rejects circuits with v3 blockers. The tests then assert, on each candidate:
  - version `{major:3, minor:0}`;
  - at least one `impact` op;
  - a `.ir-source-v3.zkir` path;
  - a `midnight:ir-source[v3-generic]:` header from `serialize_json_text`.
- **Vector boundary.** `test_vector_boundary` does the same for all five languages through `prepare_bounded_vector ~ir_major:3`. For the CABOL reference it uses the lowered IR directly. It correctly does not assert `impact`, since that program has no ledger op.
- **Frontend CLI.**
  - `test_parse_v3_flags` covers `check` and `compile` with the three version flags, and confirms `--ir-major 4` is rejected.
  - The era-conflict test is genuine. Both `--ir-major 3 --zkir-version 2.1.0` and `--ir-major 2 --ledger-version 9.1.0.1` exit with status 4 and `MIDNIGHT-PRODUCT-ENVIRONMENT`, and source admission is never reached. This matches `frontend_cli.ml:281–288`.
- **Map opt-in.** Every suite sets `CABOL_MIDNIGHT_MAP_READS=1` correctly: AdaBasic and CardaLog set it globally, and Karda uses `with_map_flag`.

**Non-blocking:**
- **N3 (test strength).** The four map suites and the vector suite test library seams, not the `--ir-major 3` CLI. The only CLI v3 test, `test_run_v3_check_succeeds`, runs `check` with a stub `check_source` and only asserts `sourceChecked`. It does reach `prepare_checked ~ir_major:3`, but nothing in its output shows v3 was selected. No test compiles a family-language bundle to disk with `--ir-major 3`. The `STATE.md` phrase "ZKIR v3 (`--ir-major 3` / `~ir_major:3`) test coverage" is accurate only in that seam sense.

### `db54d4c48`: subtract repair, O2/O3, D1–D3

**Verified:**
- **The checked subtract itself is correct.** The behavior comes from `d86d295c6e` (`lower_checked_uint64_subtract_instruction`): `less_than(l, r, 64)`, then `not`, `assert`, `neg r`, `add l (-r)` and `constrain_bits 64`. It aborts on underflow and never wraps.
- **The real instruction streams match.**
  - GUARD-RANGE dynamic subtract: instructions 8–13 are exactly `less_than`, `not`, `assert`, `neg`, `add`, `constrain_bits var 8 bits 64`, then `output`.
  - Wide decrement: instructions 13–18 carry the same pattern.
  - Both stay `ready=false` with only `official-irsource-pure-circuit-platform-unprovable`.
- **No assertion was weakened.** Each test now checks more than before, and the flips track the behavior change. One example: the old `not_contains "op":"add"` became `contains`, which is correct now that subtract lowers.
- **O2 is covered.** The three new `USAGE DATA` tests (`includes` needle on `Vector<Field>`, branch-selected disclosed `Field` ledger write, branch-return-reject) match the shapes I flagged in R1, and all pass. The selected-branch write is `Ready: true` with no blockers. The other two are pure, so they stop at the pure-circuit gate.
- **D2 is accurate.** `ir_minor_version_env_var` is at `direct_zkir_emit.ml:500/531`, and `CABOL_MIDNIGHT_IR_MINOR` is read at `cabol.ml:218`.
- **D3 is closed.** The O2 and O3 items now appear in USAGE, CURRENT-LIMITATIONS, GAPS and STATE. `unsupported-binary-numeric-operand-type` exists at `direct_zkir_plan.ml:1602`.
- **The golden and placeholder text matches `2cc9b1e4b`** in all four docs, with one exception (N7).

**Non-blocking:**
- **N4 (test strength).** The new checks are substring matches over the whole official text. In the wide-decrement test, the range guard also emits `less_than`, `not` and `assert` (instructions 6–12), and input range checks emit `constrain_bits` (instruction 0). So only `neg` and `add` actually prove the subtract lowered there. An ordered-sequence check, like the one my probe printed, would lock the lowering properly.
- **N5 (provenance and naming).**
  - The new comments cite `fa077ac6e2`. That commit is not reachable from this branch; it exists only on `midnight/rebased-uplc-20261114-backup-2`. The rebased equivalent on this branch is `d86d295c6e`.
  - My own R1 review made the same mistake, calling it "an ancestor of `48f878d752`". `48f878d752` is not reachable either.
  - The test names `…blocks_wide_guarded_uint_decrement` and `test_guard_range_subtract_refused` now say the opposite of what they lock.
- **N6 (D1 precision).** The docs say cross-type "returns/assigns fail at frontend type checking with `MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`". I probed an `IF` whose arms return `USAGE DATA` and `PIC 9(18)`. It fails closed at the frontend with **`MIDNIGHT-GOBACK-001`** ("this entry circuit already returns Field, but this path returns Uint<64>"). So `MIDNIGHT-TYPE-*` covers assigns and `IDENTITY`, and returns use `MIDNIGHT-GOBACK-001`. My R1 wording was the source of the gap. The doc sentence appears in all four doc files.
- **N7 (stale text).** `USAGE.md:1874` still says placeholders sit on "ungenerated controller key/text slots". The very next sentence correctly says only `prover-key` and `verifier-key` remain pending.

## Verification evidence reviewed

- **Diffs and code read:** `git show` of all three commits, plus:
  - `map_registry.rs`, `map_request.rs` (`check_call_arguments`), `map_adapter.rs:1690–1745`;
  - `product_service.ml` (`prepare_legacy`), `frontend_cli.ml:270–370`;
  - `direct_zkir_emit.ml` (checked subtract, `field_bit_widths_for_wire_type`, constrain-bits emitters);
  - the `midnight_ir.ml` type diagnostics and `direct_zkir_plan.ml:1585–1610`.
- **Hashes:** `shasum -a 256` over all 13 files in `map_insert_abi/` and `map_data_insert/`, and over the label hashes for every slot spelling on both rows.
- **Build:** `timeout 1800 direnv exec . dune build -j 1 src/cabol.exe test/test_midnight.exe` plus the six family test exes: **EXIT 0**. The host was heavily loaded, so the build took a long time.
- **Probe:** a throwaway executable on the real lowering route checked golden regeneration, the serializer round-trip, the subtract instruction streams and the cross-type-return case. It is archived at `/private/tmp/fable-r2/probe-src/`, its output is in `/private/tmp/fable-r2/probe.out`, and I removed it from the worktree.
- **Focused `test_midnight.exe -runner sequential`** with `-only-test` on Backend 66, 67, 68 and 116 and `19:R7 guard-range:3:GR subtract refused`: **786 cases, 5 run, 781 skipped, OK**. Both previously failing subtract tests now pass.
- **Family suites,** with real exit codes: `test_frontend_cli`, `test_adabasic_map` (33 tests OK), `test_pascard_map`, `test_karda_map`, `test_cardalog_map` and `test_vector_boundary` all returned **rc=0**.
- **`make test-midnight-proof-adapter`:** **108 library + 2 binary tests passed**, including `golden_digests_match_enrolled_rows` and `pending_key_slots_recompute_from_label_hash`. That is up from 106 + 2 in R1.
- **Not run:** the full 786-test sequential suite, as you asked. No real prover or controller consumed the new goldens (see N2).

I made no repo changes. The probe directory was created and then removed, so `git status` shows only the untracked review directory.
