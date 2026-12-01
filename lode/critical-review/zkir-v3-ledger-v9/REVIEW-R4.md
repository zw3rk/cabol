**REVISE.** Reviewed `b5d0e01b71..59c21dbc4` on the requested branch against Round 3 at `52e3ebde2`. The legacy reproducer is fixed, but product-path version precedence and frontend regression coverage still need correction. No worktree files were modified.

1. **[P2] Product resolution still violates per-setting CLI precedence.**  
   [direct_toolchain.ml:156](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_toolchain.ml:156) derives an environment IR major from its ZKIR version. [direct_toolchain.ml:124](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_toolchain.ml:124) retains that inferred major after CLI overrides the ZKIR version.

   A read-only OCaml probe using the existing compiled modules confirmed:
   - Environment: `CABOL_MIDNIGHT_ZKIR_VERSION=2.1.0`; other version settings absent.
   - CLI: `--zkir-version 3.1.0`; matching v9 profile.
   - `version_selection_of_env` returns valid `{3.1.0, 9.1.0.1, 3}`.
   - `T.resolve ~cli ~environment ~installed profile` instead returns `profile-incompatible`: ZKIR `3.1.0` conflicts with the retained major `2`.

   Additionally, [midnight_product_config.ml:108](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_product_config.ml:108) validates environment values before merging CLI overrides. An environment conflict that CLI would repair therefore fails prematurely. Merge explicit settings first; derive and validate the effective selection afterward.

2. **[P2] Frontend rejection tests can pass without version validation.**  
   The negative cases beginning at [test:1758](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1758) use nonexistent `source.cabol` and assert only nonzero status plus an uncalled callback. Removing version validation would still satisfy these assertions through the source-read error at [frontend_cli.ml:322](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:322). The positive case stops at a stub refusal, so it never tests toolchain forwarding.

   Use an existing source for rejection cases, assert the version-specific error, and exercise compilation far enough to detect missing forwarded flags.

The requested checks otherwise show:

- **Legacy merging repaired:** [official_external_contract.ml:308](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/official_external_contract.ml:308) merges each CLI setting independently over environment values; its optional arguments are exposed at [official_external_contract.mli:80](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/official_external_contract.mli:80). Both [cabol.ml:207](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/cabol.ml:207) and [batch_compile.ml:127](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/batch_compile.ml:127) unconditionally use this merger. Mixed-source conflict assertions exist at [test:1719](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1719).
- **Frontend wiring repaired:** validation precedes source reading for both commands at [frontend_cli.ml:282](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:282); `prepare_privacy` and `prepare_checked` receive the selected major at [frontend_cli.ml:313](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:313); compilation forwards all three flags at [frontend_cli.ml:347](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight_frontend/frontend_cli.ml:347).
- **Profile regression passed:** [test:2260](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:2260) requires successful resolution to `3.1.0` / major `3`; [test:2278](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:2278) requires `profile-incompatible` for major `2`.
- **Production replay regression passed:** [test:2324](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:2324) directly exercises the requested validator and fixture, reaching [backend.ml:11315](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/backend.ml:11315). It asserts the malformed-transcript diagnostic with v9 enabled and its absence with v9 disabled.
- **Byte-identity regression passed:** [test:1425](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1425) pins explicit-major-2 `post_message` to `19505e271e5d101ba32e7cac842e6efe`. I did not rebuild the historical baseline.

I ran the Round 3 command with a fresh, nonexistent output path under `/private/tmp`. It exited **1**, emitted `[MIDNIGHT-VERSION-001]`, produced empty stdout, and left the output path absent: **zero output files**.

I also ran exactly:

```sh
_build/default/test/test_midnight_zkir_v3_ledger_v9.exe \
  -runner sequential -no-output-file -no-cache-filename \
  -no-output-html-dir -no-output-junit-file
```

**Result: 42 attempted, 40 passed, 2 failures.** `legacy-cli-fail-closed` and `legacy-cli-version-flags` failed because the sandbox denied temporary-directory creation at [test:1524](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1524). These are environment failures, but **42/42 OK was not established**.