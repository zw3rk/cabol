**Verdict: REJECT the combined change.** Commit `3953b0df…` has no identified compiler blocker in the reviewed scope. Commit `89c0cab0…` requires documentation corrections before acceptance.

Both requested `git show` diffs were inspected. The checkout remained clean at `89c0cab0feb2cc928dc2cc1736b298e79727d5ce`.

**Blocking findings**

1. **P1 — Incorrect v3 interfaces and capability claims.** [CURRENT-LIMITATIONS.md:233](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/CURRENT-LIMITATIONS.md:233)

   The documented `--zkir-v3`, `CABOL_MIDNIGHT_ZKIR_V3`, `serialize_v3`, `deserialize_v3`, and `Key_material_v2.derive_v3` do not exist. Actual selectors include `--ir-major 3`, `--zkir-version`, and their corresponding environment variables; serialization uses `serialize_json_text`.

   The serializer supports seven IrType spellings, not five. Its opcode set does not contain `merkle_tree_check_root` or `schnorr_verify`. The actual profile is `test/midnight_product/fixtures/profile-v9-zkir-v3.json`.

   Furthermore, the cited key-generation lifecycle test uses a shell mock that writes mock keys. It does not establish authentic 3.x key generation. Replace these claims with the implemented interfaces and distinguish mock lifecycle coverage from upstream execution.

2. **P1 — Qualification evidence is overstated.** [CURRENT-LIMITATIONS.md:155](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/CURRENT-LIMITATIONS.md:155)

   `assert_wide_map_value_transcript_encoding` and the claimed `proof_output.valid.json` do not exist. The actual wide-value builder test covers an eight-byte `Uint<64>`, not `Bytes<64>` with `[2;31;31]`.

   The positive bundle test calls `Backend.official_replay_input_validation_json`, not `Backend.replay_artifact`. Document this as replay-input validation, without claiming proof-output verification.

3. **P2 — Incorrect adapter location and limitation.** [CURRENT-LIMITATIONS.md:171](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/CURRENT-LIMITATIONS.md:171)

   The named `tools/midnight-proof-runner/src/proof_adapter.rs` does not exist. The actual adapter under `src/midnight_audit/proof_adapter/` implements map proof plumbing, restricted to two enrolled `MAP-READ-JS` circuits. Describe that enrollment restriction accurately; general DATA-map proof qualification remains open.

**Compiler soundness and fail-closed behavior**

The new exception is appropriately narrow: a public raw DATA field must reach a supported disclosed map-value insert through reference chains, and every consumer must satisfy the restricted traversal or map dependency-bookkeeping allowance.

I verified:

- One `[32]` DATA input slot plus two key slots: three inputs total.
- Ordered transcript groups for `0x70`, `0x10`, `0x11`, `0x91`, and `0xA1`.
- The `0x11` payload uses the supplied DATA value through its reference copy.
- V3 preserves that binding through `impact`, with `Scalar<BLS12-381>` inputs.
- Mixed return, identity, equality, scalar-ledger write, working assignment, and display consumers remain rejected. Identity retains `official-irsource-data-identity-semantics-not-lowered`; the boundary cases retain `official-irsource-data-boundary-semantics-not-lowered`.

The narrowed [GAPS.md:50](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/GAPS.md:50) claim is supported.

One test limitation remains: `test_midnight_exec_zkir_crosscheck` checks readiness and selected operation counts. Removing these fixtures from its skip list does **not** establish map-value equivalence. The new widening test likewise checks opcode counts without directly asserting the value operand. A permanent concrete-value regression would strengthen this coverage.

**Executed evidence**

OUnit runs used existing executables with:

```text
-runner sequential -no-output-file -no-cache-filename
```

| Check | Result |
|---|---|
| `test_midnight.exe`, selected cases 56, 62, 63, 113, 252, 254, 256 | 7 passed; 771 deselected |
| Native Field controls 55, 57, 58, 112 | 4 passed |
| Case 256 with `CABOL_MIDNIGHT_IR_MINOR=0` | Passed |
| `test_midnight_zkir_v3_ledger_v9.exe`, 11 focused cases | 11 passed; 34 deselected |

I also ran an in-memory OCaml harness loading the current emitter source against existing libraries:

- **24 diagnostic-free compiler scenarios:** eight source forms across 2.0, 2.1, and 3.0, with the expected acceptance/rejection results.
- Six additional frontend-rejection checks.
- **15 concrete emitted-program evaluations plus 15 payload-mutation controls:** values included zero, one, an asymmetric multibyte value, `2^248 + 17`, and the scalar modulus minus one. Each preserved key order and bound the exact payload.
- Binary serialization succeeded: **130 bytes for 2.0, 139 for 2.1, 414 for 3.0**.

These evaluations interpreted the emitted instruction subset; they were not upstream proof generation or verification. No clean rebuild or full-suite qualification was performed in the read-only environment. I also cannot attest that this session’s model identity is GPT-6 Astra.