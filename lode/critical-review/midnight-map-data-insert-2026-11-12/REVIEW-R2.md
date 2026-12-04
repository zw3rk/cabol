**Round 2 verdict: REJECT.** Two documentation findings remain. No compiler blocker was identified in the reviewed scope.

Reviewed `git show 903774d8b26741391854990ffc5fb152e5864a0a` and the cumulative diff `4328739d2ec4280c2056fa15c201a60e6ac3ad47..HEAD`. HEAD matches the requested commit; the checkout remains clean.

**Findings**

1. **P1 — The corrected v3 type/opcode description still contradicts the implementation.** [CURRENT-LIMITATIONS.md:244](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/CURRENT-LIMITATIONS.md:244)

   `Midnight_ir.zkir_v3_type` has **15 constructors**, not five. The serializer’s seven accepted spellings are:

   `Scalar<BLS12-381>`, `Bytes<32>`, `Point<Jubjub>`, `Scalar<Jubjub>`, `Point<Secp256k1>`, `Base<Secp256k1>`, `Scalar<Secp256k1>`.

   See [midnight_ir.ml:532](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/midnight_ir.ml:532) and [zkir_binary_emit.ml:422](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/src/midnight/zkir_binary_emit.ml:422).

   Also, all seven purported “v3-only” opcodes appear in the **v2** serializer; `ec_add` has no corresponding v3 serializer case. Correct the capability description from the actual version-specific implementations.

2. **P2 — Two replacement test references do not exist.** [CURRENT-LIMITATIONS.md:157](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/lode/CURRENT-LIMITATIONS.md:157)

   Replace:
   
   - `test_midnight_map_wide_value_transcript_builder_accepted` with [`test_midnight_map_lookup_builder_wide_claim`](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight.ml:75141).
   - `test_midnight_m4_map_insert_abi_replay_valid_bundle` with [`test_midnight_map_insert_positive_bundle`](/Users/angerman/Projects/zw3rk/cabol-midnight-rebased-20261110/test/test_midnight.ml:75248).

   The revised eight-byte `Uint<64>` scope and replay-input-validation distinction are substantively correct.

**Confirmed resolutions**

The CLI/environment selectors, serializer entrypoint, profile location, mock-keygen qualification, and two-circuit proof-adapter enrollment description match the tree. The narrowed `GAPS.md` claim is supported.

The strengthened regression directly checks the v2 key-slot order and PAYLOAD binding, plus the v3 PAYLOAD binding through `impact`. It also retains the insert-and-return rejection check.

**Executed checks**

Both executables used `-runner sequential -no-output-file -no-cache-filename`, with repeated `-only-test` selectors:

| Executable / selectors | Result |
|---|---|
| `_build/default/test/test_midnight.exe`, `Midnight backend:{55,56,57,58,62,63,112,113,252,254,256}` | 11 passed; 767 deselected |
| Same executable, `Midnight backend:256`, with `CABOL_MIDNIGHT_IR_MINOR=0` | Passed |
| `_build/default/test/test_midnight_zkir_v3_ledger_v9.exe`, `midnight-zkir-v3-ledger-v9:{0,5,6,9,11,13,14,16,19,20,42}` | 11 passed; 34 deselected |
| Midnight replay group 622, full paths for cases 4 and 5 | Both stopped at `mkdir` with `Unix.EPERM`; assertions were not reached |
| `git diff --check 4328739d2ec4280c2056fa15c201a60e6ac3ad47..HEAD` | Passed |

Existing executables were used; build-tree source copies matched the reviewed sources, and the Midnight binary contains the new assertion messages. No clean rebuild, full-suite qualification, or upstream proof/keygen execution was performed.

This runtime does not expose a verifiable GPT-6 Astra model identifier; I cannot attest that requested reviewer identity.