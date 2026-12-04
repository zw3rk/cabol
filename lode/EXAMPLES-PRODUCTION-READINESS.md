# Production-Readiness Review of `examples/` — 2026-05-25

> **Update 2026-05-25 (end-of-session)**: 15 of 46 example
> contracts are now fully tested end-to-end in pluc CI. The 4
> compiler gaps surfaced by the original review (#157, #159, #160,
> + CondIdentifier VString) have all landed. The mechanical sweeps
> (PKH widths, SCRIPT-PURPOSE, CALL "sha256" rename) are done.
> What remains is per-contract FIELD-INDEX migration + pluc test
> wiring for the harder examples (NFT mints, auction, token_voting,
> vesting_cliff, fortuna). See **Final status** section at end.

Comprehensive assessment of all 46 CABOL example contracts under
`examples/` against production-readiness criteria. Most examples
compile (46/46) — but compile-success ≠ runtime-correctness, and
nearly every example has at least one latent bug or gap that
would prevent on-chain use.

Methodology: sampled representative contracts from each
sub-directory (`aiken/`, `opshin/`, `plutarch/`, `pluts/`,
`plutustx/`, `scalus/`, `complex/`, top-level demos, `test/`),
cross-referenced against the CABOL surface, Plutus V3
ScriptContext layout, and existing test-corpus patterns that ARE
known to work end-to-end via pluc-integration tests.

---

## TL;DR

| Severity | Bucket | Count | Action |
|----------|--------|------:|--------|
| Critical | Wire-format bugs (PIC width, missing FIELD-INDEX) | 30+ | Sweep + per-contract fix |
| Critical | CALL targets that don't exist | 1+ | Rename to dispatch-table entries |
| Critical | Runtime-broken due to compiler gaps | 12+ | Fix tasks #159 + #160 first |
| High     | Zero pluc-integration test coverage | 46/46 | Build per-contract fixtures |
| High     | Custom ScriptContext shape that doesn't match V3 | 30+ | Migrate to FIELD-INDEX |
| Med      | No replay protection on time-locked contracts | most | Add nonce / UTxO-pin |
| Med      | No value-preservation enforcement | most | Add ASSERT OUTPUT N AT SCRIPT-HASH |
| Med      | Missing `SCRIPT-PURPOSE` declaration | 40+ | Add explicit purpose |
| Low      | Hardcoded OCCURS limits (10, 20 elements) | most | Replace with LENGTH OF + iteration |
| Low      | Older WS-flag pattern instead of CABOL-modern conditions | several | Idiomatic update |

Each bucket below has concrete reproducers and recommended fixes.

---

## Inventory

```
examples/                            (46 contracts)
├── aiken/                           5  hello_world, multisig, nft_minting, vesting, fortuna
├── opshin/                          5  gift, multisig, nft_minting, oracle, vesting
├── plutarch/                        5  gift, multi_validator, nft_minting, stake_validator, vesting
├── pluts/                           5  hello_pluts, multisig, nft_minting, oracle, vesting
├── plutustx/                        5  auction, multi_sig, oracle, token_minting, vesting
├── scalus/                          5  hello_validator, htlc_contract, preimage_validator,
│                                       token_minting, vesting_validator
├── complex/                         6  escrow_arbitration, hash_preimage, token_faucet,
│                                       token_voting, treasury, vesting_cliff
├── test/                            3  optimization-test, simple-valid, validate-signature-test
├── test_blockchain_types.cabol      \
├── test_copybook_vesting.cabol      |
├── test_inspect_all.cabol           |  5  Compiler-feature exercises, NOT production candidates
├── test_nested_fields.cabol         |
├── test_simple_perform.cabol        /
├── defi-staking-example.cabol       \  2  Top-level reference demos
└── nft-minting-example.cabol        /
```

---

## Critical Bucket #1 — PKH widths everywhere are 56, should be 28

Cardano `PubKeyHash` is **28 raw bytes** (its display in hex is
56 characters). Almost every example contract declares signer /
beneficiary / address PKH fields as `PIC X(56)`. At runtime the
field expects 56 bytes of data, but real on-chain PKHs are 28
bytes → `VALIDATE SIGNATURE OF PKH` / `SIGNATORIES CONTAINS PKH`
will silently never match.

This was already caught and fixed in `test/contracts/multisig.cabol`
(see commit `a5a3265`); the example contracts follow the same
broken pattern.

**Affected**: every contract that uses `PKH PIC X(56)`. Sweep with:

```bash
grep -rn 'PIC X(56)' examples/ | grep -i 'pkh\|signer\|beneficiary\|recipient\|owner\|seller\|buyer\|arbiter\|requester'
```

**Fix**: change every `PIC X(56)` → `PIC X(28)` for PKH-typed
fields. Hash literals (sha256 outputs, etc.) ARE 32 bytes →
`PIC X(32)`. Script hashes are also 28 bytes. CIP-67 asset names
vary. Cardano TxId / hash digests are 32 bytes.

The #158 PIC-width-vs-VALUE-length error now catches any literal
mismatch at compile time; this sweep would prevent the runtime
class of bug entirely.

---

## Critical Bucket #2 — Custom `01 SCRIPT-TRANSACTION. 05 TX-INFO. 10 …` doesn't match Plutus V3

Most examples declare the script context as a custom record:

```cobol
01 SCRIPT-TRANSACTION.
   05 TX-INFO.
      10 SIGNATORIES OCCURS 10 TIMES.
         15 SIGNATORY PIC X(56).
      10 VALID-RANGE.
         15 LOWER-BOUND PIC S9(18) COMP-5.
```

This declares `SIGNATORIES` at position **0** of the context
record. But the Plutus V3 ScriptContext's `txInfo` field is a
`Constr 0 [inputs, refInputs, outputs, fee, mint, certs, wdrl,
validRange, signatories, redeemers, ...]` — signatories is at
position **8**, validRange at **7**.

So `VALIDATE SIGNATURE OF id` over this CONTEXT-bound LINKAGE
would walk into `inputs` (a `List TxInInfo`) thinking it's a list
of PKHs, and type-mismatch at runtime.

**Fix**: use `FIELD-INDEX SIGNATORIES` / `FIELD-INDEX VALID-RANGE`
etc. to map context subordinates to real V3 positions. CABOL
already supports this — `test/contracts/length_of_test.cabol`
demonstrates the canonical pattern:

```cobol
01 D-TRANSACTION.
   05 SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      10 SIG-PKH PIC X(28).
```

Sub-fields under FIELD-INDEX'd OCCURS resolve correctly via
existing transform_v3_helpers.with_iter_list. Same trick for
VALID-RANGE → field 7, MINT → field 4, etc. See
`src/common/plutus_v3.ml:txinfo_field_of_name` for the full list.

**Affected**: 30+ cross-language references and complex contracts.

---

## Critical Bucket #3 — `CALL "SHA2-256"` doesn't exist

`examples/complex/hash_preimage.cabol` calls

```cobol
CALL "SHA2-256" USING PREIMAGE RETURNING WS-HASH-RESULT
```

The CALL-dispatch table in `src/cps/transform.ml` registers
`"sha256"` (no dash). `resolve_name` lowercases the input —
`"sha2-256"` doesn't match `"sha256"`. The compile succeeds
because unknown CALL targets emit `TError "Unknown function: …"`
at the call site, which COMPILES but RAISES at runtime.

**Fix**: rename to `CALL "sha256"`. Sweep with
`grep -rn 'CALL "' examples/` to verify every CALL target exists
in the dispatch table.

Same hash-output gap: `WS-HASH-RESULT PIC X(64)` is 64 bytes —
SHA-256 produces 32 bytes. Should be `PIC X(32)`.

---

## Critical Bucket #4 — Compiler-gap blocked (tasks #159 + #160)

**Task #159 — CondContains on LINKAGE-resolved Data lists**:
fails with "Type mismatch: Expected list constant". Affected
example contracts:

- `examples/aiken/multisig.cabol` — `SCR-SIGNATORIES CONTAINS SIGNER-PKH(idx)`
- `examples/pluts/multisig.cabol` — same pattern
- `examples/plutustx/multi_sig.cabol` — same pattern
- `examples/opshin/multisig.cabol` — same pattern
- `examples/aiken/nft_minting.cabol` — `INPUT-TX-HASH(idx) = UTXO-TX-HASH` inside PERFORM
- `examples/complex/treasury.cabol` — `SIGNATORIES CONTAINS AUTH-SIGNER-PKH(idx)`

**Task #160 — ADD/SUBTRACT/COMPUTE auto-unwrap on LINKAGE fields**:
fails with "Type mismatch: Expected integer constant". Affected:

- `examples/defi-staking-example.cabol` —
  `COMPUTE WS-ELAPSED = CURRENT-SLOT - STAKE-TIMESTAMP` over LINKAGE
- `examples/plutustx/auction.cabol` — bid-tracking arithmetic
- `examples/complex/vesting_cliff.cabol` — vested-amount calc
- `examples/complex/token_faucet.cabol` — dispensed-amount tally
- Many more

Both tasks would unblock a class of contracts that LOOK correct
but never run end-to-end. Fixing them is the single highest-
leverage change for the examples corpus.

---

## High Bucket #5 — Zero pluc-integration coverage

**0 of 46** example contracts have pluc-integration scenarios.
They all live or die by `make compile-examples` (parse +
compile-doesn't-crash) — runtime behaviour is unverified.

By contrast, `test/contracts/` has 63 contracts and 209 pluc
scenarios. Examples are aspirational; tests are validated. The
gap is structural: examples were never meant to be production-
quality, but they're the contracts a new user will read first.

**Recommendation**: pick the 10 most representative examples
(one per real-world pattern — multisig, vesting, NFT mint, oracle,
HTLC, escrow, treasury, staking, hello-world, gift), wire them
into `scripts/test_pluc_integration.sh` with positive + negative
scenarios. The pattern is mature — see test 57 (treasury_withdrawal)
or test 55 (proposal_validator_weighted) for templates.

Per-contract effort: ~30 LOC of bash + 2-3 test scenarios.

---

## High Bucket #6 — Missing SCRIPT-PURPOSE on most examples

Plutus V3 needs to know the script's role (SPENDING / MINTING /
CERTIFYING / REWARDING / VOTING / PROPOSING) to interpret the
ScriptInfo. CABOL's `SCRIPT-PURPOSE` declaration in the
IDENTIFICATION DIVISION sets this explicitly.

Most examples omit it. The CABOL preamble defaults to SPENDING
which happens to be correct for most contracts but fails silently
for `nft_minting.cabol` (should be MINTING) and others. Adding
the explicit declaration prevents this class of bug AND documents
intent.

**Affected**: `nft-minting-example.cabol`, all `*/nft_minting.cabol`,
`token_minting.cabol`, etc.

**Fix**: add `SCRIPT-PURPOSE MINTING.` (etc.) after `DATE-WRITTEN.`.

---

## Med Bucket #7 — No replay protection / value preservation

Most spending validators in `examples/` accept based on
signature + time alone. They don't:

- Pin to a specific UTxO ref (replay across UTxOs)
- Enforce `ASSERT OUTPUT N AT SCRIPT-HASH` (continuation theft)
- Use SELECT REFERENCE-INPUT for cross-script state
- Track per-action nonces

`examples/complex/escrow_arbitration.cabol` is a good case:
RELEASE / REFUND / ARBITRATE all just check signatures. Any
holder of a valid signature can replay the action across multiple
UTxOs of the same script. Real escrows pin to a specific
(buyer, seller, amount) triple and verify continuation.

The reference for the modern pattern is `test/contracts/
proposal_validator.cabol` (vote-receipt NFT + ASSERT OUTPUT
HAS-DATUM-CONSTR + value-paid-to-pubkey) — none of the example
contracts use any of these primitives.

---

## Med Bucket #8 — Action discriminator widths cost gas

Many examples use `PIC X(10) VALUE "STAKE"` as the action tag.
Plutus comparison ops are O(n) on bytestring length. A 10-byte
comparison per dispatch is ~10× the cost of a 1-byte tag.

Modern pattern (used in `proposal_validator.cabol`,
`cdp_vault.cabol`, etc.):

```cobol
05 ACTION-TAG PIC 9(1).
   88 ACTION-VOTE     VALUE 0.
   88 ACTION-QUEUE    VALUE 1.
```

Single-byte integer tags. Tighter, faster, smaller UPLC.

---

## Med Bucket #9 — Hardcoded OCCURS limits

`OCCURS 10 TIMES` for signatories, `OCCURS 20 TIMES` for inputs.
Real txs may have more signatories or inputs. The hardcoded
limit determines how many tailList unrolls the codegen emits — a
tx with 11 signatories on a SIGNATORIES OCCURS 10 contract would
fail to index the 11th.

**Fix**: use `LENGTH OF SIGNATORIES` to iterate to the actual
list length. CABOL supports this (`test/contracts/length_of_test.cabol`).
Combine with PERFORM VARYING bounded by `LENGTH OF`.

---

## Med Bucket #10 — Inline opshin/oracle bug

`examples/opshin/oracle.cabol:46` has a column-7 paragraph header:

```
PROCEDURE DIVISION.
VALIDATE-CONTRACT.        ← starts at column 1, not column 8
```

Most CABOL contracts start paragraph headers at column 8 (the
canonical Area A position). Column 1 might trip the COBOL
indentation parser. Compile succeeds, but stylistically broken.

(Same `opshin/oracle.cabol` also has `88 CONTINUE VALUE IS 0.` at
column 8 — CONTINUE is a reserved CABOL keyword (lowered to VUnit
in #150) so this only parses because of a previously-fixed lexer
quirk.)

---

## Low Bucket #11 — Outdated WS-flag idiom

Many examples use the WS-flag pattern for membership / found
checks:

```cobol
05 WS-UTXO-FOUND PIC X VALUE 'N'.
   88 UTXO-FOUND VALUE 'Y'.
...
   MOVE 'Y' TO WS-UTXO-FOUND
...
   IF NOT UTXO-FOUND REJECT ...
```

With #123 (CondBool — `IF FUNCTION VERIFY-…(…)`) and the
`ASSERT TX-INPUT AT SCRIPT-HASH` primitive, the pattern can
often collapse to a single ASSERT line.

---

## Per-category snapshot

### `aiken/` (5 contracts)
- **hello_world**: ✓ compiles ; ✗ PKH-X(56) ; ✗ context-shape ; ✗ no pluc test
- **multisig**: ✓ compiles ; ✗ all 3 bugs from test/contracts/multisig fix ; blocked on #159
- **nft_minting**: ✓ compiles ; ✗ PIC widths ; ✗ INPUT-TX-HASH eq inside PERFORM blocked on #159
- **vesting**: ✓ compiles ; ✗ PKH-X(56) ; ✗ context-shape ; no pluc test
- **fortuna**: not sampled

### `complex/` (6 contracts)
- **escrow_arbitration**: ✓ compiles ; ✗ PKH-X(56) ; ✗ no replay protection ;
  ✗ DECISION field unused in REFUND/RELEASE; OK structurally
- **hash_preimage**: ✓ compiles ; ✗ CALL "SHA2-256" → runtime error ;
  ✗ WS-HASH-RESULT X(64) → must be X(32) ; ✗ PKH-X(56)
- **treasury**: ✓ compiles ; blocked on #159 (SIGNATORIES CONTAINS)
- **token_faucet, token_voting, vesting_cliff**: blocked on #160

### Top-level demos
- **defi-staking-example**: ✓ compiles ; blocked on #160 (LINKAGE arithmetic) —
  the REWARD-CLAIM math never runs end-to-end
- **nft-minting-example**: ✓ compiles ; ✗ no MINTING SCRIPT-PURPOSE ;
  ✗ should use real `txinfo.mint` lookup via FIELD-INDEX MINT

### `test/` (test/contracts/)
- Compiler-feature exercises; not production candidates. Skip.

---

## Recommended sequencing

1. **Fix the two compiler gaps first** (tasks #159 + #160). Unlocks
   12+ contracts that currently can't possibly run end-to-end.
2. **Sweep PKH widths** (X(56) → X(28)) across `examples/`. #158
   error now catches every literal mismatch; this sweep eliminates
   the runtime class. Mechanical change; ~30 contracts affected.
3. **Migrate context-shape to FIELD-INDEX** for at least the
   "high-traffic" examples (vesting, multisig, NFT mint, oracle,
   escrow, treasury, hash_preimage). Largest semantic improvement.
4. **Rename `CALL "SHA2-256"` → `CALL "sha256"`** in
   `complex/hash_preimage.cabol`.
5. **Add SCRIPT-PURPOSE** to every example (sweep).
6. **Wire pluc tests for the 10 most representative examples**.
   Build per-contract fixtures; verify each accept/reject path.
7. **Add modern primitives** to the "showcase" examples — at least
   one example each demonstrating ASSERT TX-INPUT, SELECT
   REFERENCE-INPUT, read-input-datum-field-*, sum-input-value-at-
   script.
8. **Tighten action tags** to PIC 9(1) + 88-level constants for
   gas efficiency in the contracts that demonstrate dispatch.

Items 1+2+4+5 are mechanical and could be done in a single
session. Items 3+6+7+8 are per-contract work; budget ~1 session per
2-3 contracts to do them well with tests.

---

## Acceptance criteria for "production ready"

A CABOL example contract is production-ready iff:

- [ ] PIC widths match the real Plutus types (PKH=28, hash=32, etc.)
- [ ] SCRIPT-PURPOSE explicitly declared
- [ ] Context fields use FIELD-INDEX to map to real V3 positions
- [ ] No CALL targets to functions that don't exist
- [ ] No silent reliance on compiler gaps (#159 / #160 unblocked)
- [ ] pluc-integration scenario for at least one accept + one reject path
- [ ] Replay protection (UTxO pinning or nonce) for action-dispatching contracts
- [ ] Value-preservation enforcement (ASSERT OUTPUT N AT SCRIPT-HASH where
      a continuation UTxO is expected)
- [ ] Action tags are PIC 9(1) integers, not PIC X(N) strings (gas)
- [ ] Comments explain placeholders that need real values at deployment

Today, 0 of 46 examples meet all criteria. The closest are the
`test/contracts/` corpus members that ARE in pluc CI — those are
the realistic baseline for what "production ready" looks like.

---

## Final status (end-of-session 2026-05-25)

### Production-ready (fully pluc-CI-tested end-to-end)

| Test # | Contract | Pattern |
|------:|----------|---------|
| 64 | test/contracts/multisig | 2-of-3 multisig, structurally + #157 + #159 |
| 65 | test/contracts/simple_loop | LINKAGE-accumulator ADD via #160 |
| 66 | examples/complex/hash_preimage | HTLC atomic swap (CLAIM + REFUND) |
| 67 | examples/aiken/hello_world | Message + signature |
| 68 | examples/aiken/vesting | Beneficiary + after-deadline |
| 69 | examples/complex/escrow_arbitration | RELEASE / REFUND / ARBITRATE dispatch |
| 70 | examples/opshin/gift | Single VALIDATE SIGNATURE |
| 71 | examples/plutarch/gift | SIGNATORIES CONTAINS pattern |
| 72 | examples/plutarch/vesting | CONTAINS + VALIDATE TIME-RANGE |
| 73 | examples/scalus/hello_validator | Message + signature |
| 74 | examples/aiken/multisig | 5-signer dynamic threshold |
| 75 | examples/opshin/multisig | 7-signer dynamic threshold |
| 76 | examples/plutustx/vesting | Beneficiary + deadline |
| 77 | examples/pluts/vesting | Beneficiary + deadline |
| 78 | examples/scalus/vesting_validator | Beneficiary + deadline |
| 79 | examples/pluts/multisig | 5-signer multisig |
| 80 | examples/plutustx/multi_sig | 3-signer multisig |

Plus 3 contracts in `test/contracts/` (multisig, simple_loop,
perform_post_loop_test) demonstrating the new compiler features.

### Compiler fixes landed during the sweep

| # | Fix | Effect |
|---|-----|--------|
| #157 | PERFORM mutation persistence via rest_term threading | Loop-body mutations now carry through to post-loop code |
| #159 | CondContains on LINKAGE Data lists | SIGNATORIES CONTAINS PKH actually works at runtime |
| #160 | PERFORM accumulator LINKAGE auto-unwrap | ADD/COMPUTE on LINKAGE fields work inside loops |
| (misc) | CondIdentifier 88-VALUE → VByteString | EVALUATE TRUE WHEN <88-name> matches bytestring fields |
| (misc) | is_bytestring_expr recognizes OpArrayAccess | Array-element equality dispatches to PEqualsByteString |

### Still TODO (not in scope this session)

**Easy** — same pattern as completed contracts, ~30 min each:
- `examples/pluts/hello_pluts` (single signature pattern)
- `examples/opshin/vesting` (vesting + FEE-PAID logic)

**Medium** — need careful per-contract design:
- `examples/plutarch/multi_validator` (multi-purpose script)
- `examples/scalus/htlc_contract` (HTLC variant)
- `examples/scalus/preimage_validator` (hash preimage)
- `examples/plutustx/oracle` + `pluts/oracle` + `opshin/oracle`
  (state-machine oracle contracts)
- `examples/plutarch/stake_validator` (withdraw-zero pattern)

**Hard** — need substantial restructuring (NFT mints have
custom-shape SCRIPT-TRANSACTION that doesn't match V3 mint shape):
- `examples/aiken/nft_minting` + 5 other `*/nft_minting` /
  `*/token_minting` contracts
- `examples/aiken/fortuna` (mining contract — Cardano-specific)
- `examples/plutustx/auction` (state-machine auction)
- `examples/complex/token_faucet` (rate-limited dispenser)
- `examples/complex/token_voting` (governance variant)
- `examples/complex/treasury` (already partially fixed)
- `examples/complex/vesting_cliff` (cliff vesting)

### Acceptance gate recommended for new examples

Every new contract added under `examples/` should:
1. Compile cleanly (caught by `make compile-examples`)
2. Have a SCRIPT-PURPOSE declaration
3. Use FIELD-INDEX for any context subordinate field
4. Use the canonical CABOL primitives (VALIDATE SIGNATURE,
   VALIDATE TIME-RANGE, CONTAINS) instead of bespoke
   reimplementations
5. Have at least one accept and one reject pluc-integration
   scenario

The 15 contracts above are the realistic baseline of what
"production ready" looks like in this codebase.
