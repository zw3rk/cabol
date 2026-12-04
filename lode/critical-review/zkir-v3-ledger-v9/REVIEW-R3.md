**REVISE.** At `7e1863da20` on `midnight/rebased-uplc-20261110`, Required #2 still has two defects. Required #1 and #4 are resolved; #3 is wired correctly, but its regression test does not exercise the formerly broken call site. I reviewed the cumulative range `b5d0e01b71..7e1863da20` against Round 2 at `2b248fc6a`. No worktree files were modified.

1. **[P1] Legacy CLI selection drops unrelated environment settings.** Whenever any version flag is supplied, [src/cabol.ml:217](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/cabol.ml:217) resolves only the CLI tuple. Consequently, environment ledger `8.0.3` plus CLI `--ir-major 3` bypasses the required conflict rejection. This contradicts [USAGE.md:1522](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/USAGE.md:1522).

   Read-only reproducer:

   ```sh
   env CABOL_MIDNIGHT_LEDGER_VERSION=8.0.3 \
     CABOL_MIDNIGHT_ZKIR_VERSION= CABOL_MIDNIGHT_IR_MAJOR= \
     _build/default/src/cabol.exe compile --midnight-summary-json \
     --ir-major 3 examples/midnight/privacy_bulletin_board.cabol -o /dev/null
   ```

   Actual: `Error: /dev/null/contract.midnight-ir.json: Not a directory`. Validation accepted the conflict and reached artifact output. Moving the same major selection into `CABOL_MIDNIGHT_IR_MAJOR=3` correctly produces `[MIDNIGHT-VERSION-001]`.

   **Required fix:** merge CLI and environment values per setting before resolving; add mixed-source conflict tests.

2. **[P2] Frontend version flags remain silently ignored.** The frontend stores all three flags at [frontend_cli.ml:155](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:155), but its compile path calls `Midnight_product_config.toolchain selected` without forwarding them at [frontend_cli.ml:333](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:333). `load` does not consume those fields either.

   **Required fix:** forward the three options and test rejection of conflicting or unsupported frontend selections.

The remaining requested checks:

- **Required #1 — resolved.** [direct_zkir_emit.ml:935](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_zkir_emit.ml:935) emits exact `{name,type}` objects, using `Scalar<BLS12-381>` for decomposed slots. ABI framing remains in `inputWireTypes` at [direct_zkir_emit.ml:14076](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_zkir_emit.ml:14076). The passing [test_v3_post_message_inputs:964](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:964) pins `%in0`–`%in2`, native scalar types, `outputs: []`, and one `Bytes<64>` wire spanning three slots. Thus total encoded length is three.

- **Required #2 — partially resolved.** Legacy flags now reach the backend; `3.0.0 → {3,0}` and `3.1.0 → {3,1}` defaults are correct at [cabol.ml:242](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/cabol.ml:242) and [direct_zkir_emit.ml:523](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_zkir_emit.ml:523). Product configuration delegates to `environment_overrides` at [midnight_product_config.ml:107](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_product_config.ml:107); [direct_toolchain.ml:175](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_toolchain.ml:175) preserves an absent ZKIR pin, allowing the profile’s `3.1.0`. Batch environment conflicts now receive explicit diagnostics at [batch_compile.ml:128](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/batch_compile.ml:128). However, the profile test’s `tool-pin-missing` result occurs before version matching, so it does not prove successful matching.

- **Required #3 — production fix resolved; test coverage incomplete.** The resolved era flows through [backend.ml:16944](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/backend.ml:16944), the proof-runner call at `:17338`, replay validation at `:13172`, and the formerly missing `~ledger_v9` argument at [backend.ml:11315](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/backend.ml:11315). But [test_production_replay_ledger_v9:2171](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:2171) directly calls the lower-level validator. It would still pass if that production argument were removed again.

- **Required #4 — resolved for the specified schema changes and refusal boundary.** Against the requested local [upstream ir.rs:395](/Users/angerman/.cargo/git/checkouts/midnight-ledger-b2f9c59d942dfdca/b355195/zkir-v3/src/ir.rs:395), the emitter now uses `copy {val,output}`, `val` for constraints, typed public/private inputs, and explicit destinations: [direct_zkir_emit.ml:666](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_zkir_emit.ml:666). Destination agreement is checked at `:888`. `impact` has exactly `{op,guard,inputs}` at `:737`; guard changes split runs at `:775`, with the requested regression pinned at [test:1211](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1211). [Direct_lifecycle.publish_prepared:75](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_lifecycle.ml:75) rejects v3 sources with `keygen-unavailable` regardless of profile.

I ran:

```sh
_build/default/test/test_midnight_zkir_v3_ledger_v9.exe \
  -runner sequential -no-output-file -no-cache-filename \
  -no-output-html-dir -no-output-junit-file
```

**Result: 41 attempted, 38 passed, 1 error, 2 failures.** `resolve-gating`, `legacy-cli-fail-closed`, and `legacy-cli-version-flags` were blocked by sandbox-denied temporary-file creation. These are environment failures; I cannot report all 41 passing.

The byte-identity test passed, but [test:1400](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1400) compares default and explicit v2 within the same binary. It does **not** establish byte identity against `b5d0e01b71`. Round 2’s historical comparison remains evidence for its reviewed commit; baseline-to-current byte identity was not independently re-established here.