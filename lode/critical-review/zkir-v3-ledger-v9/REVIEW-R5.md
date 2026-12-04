**ACCEPT** for `59c21dbc4c..c881d7265f`. Both Round 4 P2 findings are resolved; no new blocking findings in the changed code.

- **Product precedence:** [environment_overrides](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/direct_toolchain.ml:148) preserves explicit settings without synthesizing an IR major or rejecting cross-field conflicts before CLI merging. Direct source-loaded OCaml probes confirmed both requested reproducers resolve to `3.1.0 / 9.1.0.1 / 3`. Unrepaired conflicts still reject.
- **Frontend coverage:** [the revised tests](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight_zkir_v3_ledger_v9.ml:1829) use an existing source, require status `4` and an uncalled callback, and include successful `check` controls. Compile tests distinguish toolchain rejection from reaching `Product_service.compile`.
- The added IR-major forwarding covers bounded-vector, map/privacy, and map preparation.

Verification remains **partially sandbox-limited**. The exact requested command failed before testing because OUnit attempted to write under `_build`. I reran:

```sh
TMPDIR=/private/tmp OUNIT_RUNNER=sequential \
  _build/default/test/test_midnight_zkir_v3_ledger_v9.exe \
  -runner sequential -no-output-file -no-cache-filename \
  -no-output-html-dir -no-output-junit-file
```

**42 attempted: 39 passed, 2 failures, 1 error.** All three unsuccessful cases encountered denied directory creation under `/private/tmp`; this sandbox does not permit the assumed fallback. The v9 profile-resolution, production-replay, and pinned v2 byte-identity tests passed.

Direct legacy CLI probes also confirmed both repaired selections pass version validation; unrepaired and mixed-source conflicts emit `[MIDNIGHT-VERSION-001]`. Successful probes deliberately stopped at `/dev/null` artifact output, so they do not establish successful compilation.

No worktree files were modified. **42/42 passing and the frontend filesystem-dependent compile assertions remain unverified here.**