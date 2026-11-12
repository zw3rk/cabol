# Independent Senior Review — ZKIR v3 Authentic Binary Serializer (`bzkir`) & 3.x Keygen (Round 2)

- **Reviewer**: GPT-6 Astra (`codex exec -m gpt-6-astra -s read-only`)
- **Commit Reviewed**: `1b18fa8ea6407ea084fd012e90acb4de75aa84de` (`f313523891..1b18fa8ea6`, cumulative `5a15d9232f..1b18fa8ea6`)
- **Branch**: `midnight/zkir-v3-bzkir-20261112`

---

**Verdict: ACCEPT**

Reviewed `f313523891..1b18fa8ea6` and cumulative changes from `5a15d9232f` on the requested branch, including an independent GPT-6 Astra serializer review. All three R1 findings are addressed. No remaining `[P1]`, `[P2]`, or `[P3]` findings identified.

**R1 fix verification**

| Finding | Result | Evidence |
|---|---|---|
| **[P2] #1 — Malformed hex immediates** | **Fixed** | The [payload-sign check](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/zkir_binary_emit.ml:487) rejects `0x-01` and `0x-00` before conversion. Regression tests pass, including exact bytes for valid `-0x01` and `-0x00`. Independent probes loaded the current serializer source and confirmed rejection of additional malformed sign combinations. |
| **[P2] #2 — v9/v3 minor mismatch** | **Fixed** | The shipped profile selects minor 0; [profile validation](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/direct_toolchain.ml:76) rejects minor 1. Emitter tests confirm minor 0 under both `3.0.0` and `3.1.0`. The emitter and legacy CLI reject `CABOL_MIDNIGHT_IR_MINOR=1`. The [lifecycle regression](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/test/test_midnight_zkir_v3_ledger_v9.ml:2967) preserves the fixture’s version fields and adds `Direct_lifecycle.compile` using the bulletin-board source. |
| **[P3] #3 — Bare `%`** | **Fixed** | Both identifier and operand paths now accept `%`. The [exact-byte regression](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/test/test_midnight_zkir_v3_ledger_v9.ml:2774) covers typed input, operand, and instruction output positions and passes. |

**Verification performed**

The reviewed implementation and test files match their build-source copies. This focused command passed **4 selected tests**, with 41 skipped:

```sh
_build/default/test/test_midnight_zkir_v3_ledger_v9.exe \
  -runner sequential -no-cache-filename -no-output-file \
  -only-test midnight-zkir-v3-ledger-v9:42:v3-binary-authentic \
  -only-test midnight-zkir-v3-ledger-v9:6:v9-profile-fixture \
  -only-test midnight-zkir-v3-ledger-v9:5:v8-profile-defaults \
  -only-test midnight-zkir-v3-ledger-v9:16:v3-envelope
```

Additional environment probes confirmed both release defaults and the expected minor-1 rejection. Legacy CLI rejection returned exit 1 with `[MIDNIGHT-VERSION-001]` for both releases.

`git diff --check f313523891..1b18fa8ea6` passed. The cumulative check reports only Markdown hard-break spaces in the preserved R1 report.

**Verification limits**

Both lifecycle tests were attempted but blocked by `Operation not permitted` while creating temporary directories, before exercising lifecycle behavior. Their new coverage was inspected, not independently executed successfully.

No rebuild or real upstream 3.x key generation was performed. The lifecycle test uses mock keys and checks the binary header; it does not establish upstream deserialization or cryptographic keygen compatibility. Acceptance here closes the R1 code findings, not that broader qualification gap.
