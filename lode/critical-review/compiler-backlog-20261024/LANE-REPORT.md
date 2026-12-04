Status: DONE

## Progress
- Session 1 (2026-10-24) did the whole lane. Base 1d2a7b4ca, 4 commits, tree clean.
- Item 1 (DEBT-RC-KARDA-RAW-INTERNAL): DONE — commits 1db3d9aad (fix + 11-test regression) and 8dee5ed8b (KRD-44..48).
- Item 2 (DEBT-RC-CABOL-BUILTIN-ARGS): DONE — commit aa2335dd7 (Type_checker TYPE007/TYPE008, located unknown-CALL, cps catch, USAGE note, 10-test regression, 2 updated pins) and 2427b6b9f (CBL-57..59). Corpus gate 247/6 unchanged; no STOP needed (calibration record below).
- Item 3 (DEBT-RC-DUNE-PRIVATE-CMI): DONE — verified only. Probe change to a private interface rebuilt consumers on the first build; consumer test passed; reverted.
- Output-identity gates: all run; results below. Parity-audit official runner is sandbox-blocked (killpg EPERM in harness teardown); its content phases pass.

## Item 1 — Karda raw-internal refusals (DEBT-RC-KARDA-RAW-INTERNAL)
Reproduced pre-fix through the installed compiler (`_build/default/src/karda/karda_main.exe check|compile`, exit 1, no code/span):
- `bytes[`len(first constrFields ctx`redeemer)]` -> `locked_surface: emit_as_rawbytes on a non-bytes operand`
- `allHold:{[mask] &/mask}; allHold[signed]` -> `locked_surface: unbound name mask`
- `+/first constrFields ctx`redeemer` -> `locked_surface: reduce over a non-vector operand`
After fix (same commands, exit 1, located):
- `KARD-E2833 line 3, column 10-line 3, column 49: bytes[`len(…)] reads a byte value — …; this operand reads `first[…]` (the head of a data list), not a byte value: read the bytes through a declared bytes-shaped field (cast the cell and read the field) instead of `first` (KRD-09)`
- `KARD-E2828 line 2, column 17-line 2, column 19: this reduction's operand is a Boolean vector passed through the name `mask`: … does not fuse … — reduce the vector where it is built (as in &/signed), or apply the helper to the membership test directly … (KRD-08)`
- `KARD-E2828 line 3, column 5-line 3, column 7: the +/ reduction reduces a Boolean vector or an integer list; `first[…]` reads a data-list head, not a vector … (KRD-08)`
Same-family probes fixed by the same rules: `first … >= 0` and `1 + first …` (KARD-E2823, `… not an integer …`), `bytes[`at(first …; 0)]` (KARD-E2833), `tx[`validity;`from] >= tx[`validity;`to]` (KARD-E2823 `… two endpoints do not compare …`; was `locked_surface: two validity fence operands`).
Fix: src/karda/locked_check.ml mirrors the emitter normalizers (is_bytes_lowerable/is_int_lowerable + reduce/unfused-vector/double-fence rules); emitter untouched, so no artifact changes. Support-vs-refuse: the emitter has no lowering for any of these (all end in invalid_arg), so all refuse; the one supportable-looking shape (direct-vector application through the helper) already compiles and is pinned as an acceptance control.
Regression: test/karda/test_karda_locked_internal_refusals.ml (11 tests: 8 refusals pinned code+line+column+wording, 2 narrowness controls, CLI exit-status over 5 repros). Fails before (9 failures: 8 refusals + CLI; 2 controls pass), passes after.
Karda emitter internal-message inventory (locked_surface route):
- Reachable + fixed: emit_as_rawbytes (LFirst), emit_as_int (LFirst via cmp/add/index), emit_reduce (LFirst; unfused TBoolVec name), double validity fence.
- Not reachable: emit_as_list fallthrough (every list-typed lexpr — signatories view, constrFields, name, first, nominal field — has an arm; unbound names fail earlier in env_repr); emit_as_data fallthrough (every Data-typed shape has an arm); mint view/census without derived own policy id (every check-passing mint sits under the library ScriptContext cast — R2 casts too, R1 refuses mint at check with KARD-E2902 — and the mint scan is total); cast shape-list mismatch (both counts derive from the same nominal field list at the single construction site); policy without Boolean result (the entry always wraps the result in Some; empty non-policy lambdas refuse at check KARD-E2905); check 887/889 static-without-value/name (the two resolutions are adjacent with no table mutation between); resolve 53/64 asserts (the library parser refuses dangling references; opaque/arity-only callers gate on ttag first); check 437/792/896/1118 and emit 353/423/438 assert-false sites (Eq/Ne arms return above; prim table is exactly the 5 handled prims; TTx/TScriptInfo outer matches; project_exact always passes exactly the headed fields).
Register: KRD-44 (byte views refuse a head), KRD-45 (integer positions refuse a head), KRD-46 (reductions refuse a head), KRD-47 (reductions refuse an unfused vector), KRD-48 (one-endpoint fences) — lode/language-family/corpus-translation-2026-09-17/sections/karda.md.
Suites (via direnv, fixed pluc): locked_route 43, refusals 11, byte_views 18, reduce_unchecked 6, reduce_membership 4, count 13, validity_upper 20, boundary_strict 3 — all OK.

## Item 2 — CABOL builtin FUNCTION checks (DEBT-RC-CABOL-BUILTIN-ARGS)
Reproduced pre-fix (`_build/default/src/cabol.exe`, via direnv):
- 2a `MOVE FUNCTION INTEGER-TO-BYTES(WS-N, 8, TRUE)` compiled (exit 0, artifact with swapped integerToByteString args).
- 2b `MOVE FUNCTION INTEGER-TO-STRING(WS-N)` failed late: exit 1 `error: [BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`.
- 2c unknown CALL: `cabol cps` exit 2 `Fatal error: exception Cabol_cps.Transform_error.Error(_)`; `cabol compile` exit 1 `CPS transformation error: Invalid CALL usage: Unknown function: frobnicate-the-ledger` (unlocated).
After fix:
- 2a refuses: `…:19:9: error: [TYPE007] FUNCTION INTEGER-TO-BYTES: argument 1 must be a Boolean, but found numeric data item WS-N` (+ argument 3 must be an integer, but found a Boolean literal), exit 1, every transform route.
- 2b refuses: `…:19:9: error: [TYPE008] FUNCTION INTEGER-TO-STRING is not mapped by this compiler (no UPLC builtin implements it); supported FUNCTION names: ADD-INTEGER, …` (96 canonical names), exit 1.
- 2c: `cabol cps` and `cabol compile` both report `CPS transformation error: cabol_badcall.cabol:15:8: Invalid CALL usage: Unknown function: frobnicate-the-ledger`, exit 1. `cabol parse` on the same file exits 0 (syntax-only; USAGE.md says so).
Changes: src/validation/type_checker.ml (96-name table, exact arity incl. variadic LIST-DATA and even-pair COUNT-SIGNATURES-IN, per-position Boolean/integer/bytestring/Data/integer-literal kinds; new TYPE007/TYPE008; Midnight skipped); src/cps/transform.ml (unknown CALL via raise_located with the CALL span; message text unchanged); src/cabol.ml (cps_command catches Transform_error); USAGE.md (parse note).
Regression: test/reg_RC_builtin_function_args.ml (10 tests). Fails before (7 failures), passes after. Two existing pins updated to the mandated located rendering (same message text, strictly stronger): test_call_cps unknown CALL now expects Located with file/line/message (286 tests OK); datum_schema_hook non-family CALL now expects the located rendering (12 tests OK). TYPE guard suites OK: ox_d03 (10), C05 (4), M7 (4).
STOP-rule calibration (no STOP needed): the first strict lattice newly refused 14 compiling corpus programs, so it was refined until conflict-free — SLICE is (start,length,bytes) not (bytes,start,length); lift_data_arg probe positions accept Data; BLS scalarMul is (scalar,element); Data array elements are admissible at bytestring/integer positions. Verified fault-but-compiling programs kept compiling (examples: CU-051:277 SHA2-256 over SERIALISE-DATA result WS-CBOR; CU-114:675 SHA-256 over SERIALISE-DATA WS-PREIMAGE; CU-145:455 EQUALS-BYTES over WS-SIGNATORY(i) Data elements; CU-229 CONS-BYTES over WS-R-NIBBLE[i] Data elements; CU-230:370/376 G2-SCALARMUL with WS-G2-GEN PIC X(1) stub; CU-023:277 EQUALS-BYTES over PIC X(32) linkage COMMIT1 — this one is correct via UnBData unwrap). Full list of the 14 files: CU-023, CU-027, CU-045, CU-050, CU-051, CU-056, CU-114, CU-123, CU-124, CU-127, CU-145, CU-226, CU-229, CU-230 (all EQUALS-BYTES/CONS/SLICE/SHA/SUM/VERIFY/serialise shapes over raw-Data, bytes-shaped linkage, or Data array operands).
Register: CBL-57 (arity/kind TYPE007), CBL-58 (unmapped TYPE008), CBL-59 (same located diagnostic) — sections/cabol.md. Renumbered CBL-58..60 by the controller (CBL-57 is the LINKAGE-write rule of lane 25).
Commits: aa2335dd7 (fix+tests), 2427b6b9f (register).

## Item 3 — PasCard private-CMI rebuild (DEBT-RC-DUNE-PRIVATE-CMI)
Verified only, no code change. Appended `let __rc_private_cmi_probe = 0` to src/pascard/ep_compile.ml (inferred interface, no .mli); first `DUNE_CACHE=disabled direnv exec … dune build -j 1` exited 0 with no "inconsistent assumptions over interface"; consumer test_rb01_private_profile.exe (stamp consumer via private_cmi.stamp + -I objs) rebuilt and passed (2 tests OK); change reverted via `git checkout --`, tree clean. Fix from 2026-10-18 holds.

## Output identity (exact commands, all via `direnv exec /Users/angerman/Projects/zw3rk/cabol-backlog12 <cmd>`)
- `make compile-examples`: 247 passed, 6 failed (0 timeouts) — the 6 are examples/midnight/*.cabol, matching the baseline. No compiling program newly refused.
- Family manifests (`cabol.exe compile … -O 1` over test/family/cabol/*.cabol): 8/8 compile.
- `make test-golden-uplc`: 115 goldens — 97 passed, 0 failed, 18 skipped.
- `make test-example-sourcemaps`: PASS (83 tracked UPLC/map pairs).
- `scripts/test_golden_sourcemaps.sh`: all golden-file tests passed, no goldens added/modified.
- `make test-language-sample-parity-audit`: official runner environmentally blocked — `os.killpg` in run_checked/teardown raises `PermissionError: [Errno 1] Operation not permitted` under this sandbox (harness process-group signaling; fails in run_inventory_probes before any content check; unrelated to the diff). Supplementary: the three content phases (run_inventory_probes, run_example_probes, check_generated) all pass with EPERM-tolerant teardown.
- `make emit-cell-evidence`: wrote 53 records, test/family/cell_evidence.json byte-identical (no change).
- test/karda touched suites: 118 tests OK (list above). test/ CABOL suites: reg_RC 10, test_call_cps 286, datum_schema_hook 12, ox_d03 10, C05 4, M7 4 — all OK.
