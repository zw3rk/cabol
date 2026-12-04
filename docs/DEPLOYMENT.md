# CABOL Contract Deployment Guide

CABOL has two deployment workflows. Midnight uses the installed product CLI
below. The remaining numbered sections cover UPLC serialization and Cardano
Preview deployment with **SIMPLE-VESTING** and **ONESHOT-NFT-MINT**.

## Midnight installed product

The [bulletin-board walkthrough](../lode/critical-review/midnight-g5-preprod-direct-2026-10-02/WALKTHROUGH.html)
contains the complete source, profile and witness configuration, and privacy
boundaries. Its four steps are:

1. Read the contract: anyone can POST to a vacant board; only the holder of
   the saved private author secret can CLEAR the posted message.
2. Check and compile with installed `cabol`, then check the generated bundle.
3. Deploy and save the confirmed contract address.
4. POST, read public state, CLEAR with the same private state, and read again.

The current native source surface also includes opt-in C1–C5 and C7–C8 map
forms and bounded C6 vectors in all five CABOL-family frontends. The exact
boundaries and links to each frontend's canonical C7/C8 fixtures are in the
[USAGE capability and source index](../USAGE.md#native-midnight-source-frontends).
For those source checks, use one installed frontend for `check SOURCE`,
`compile SOURCE`, and `check BUNDLE --prove`; the same link gives the complete
command sequence, private scenario and witness-config requirements, and
evidence profile setup. This local proof qualification is separate from the
board deployment flow below and needs a local proof service, not a wallet seed
or chain/indexer.

Install with `make build-midnight-product` and add
`build/midnight-product-cabol/bin` to `PATH`, or build `nix build .#cabol`.
Prepare a devnet profile, a matching local proof server, an indexer, and a
synced, funded wallet with spendable DUST. Save `board-profile.json` and the
non-secret `board-witnesses.json` mapping from the walkthrough. The installed
wrapper supplies the runtime and pinned tools. In Bash from the repository root:

```bash
export BOARD_BUNDLE="$PWD/build/bulletin-board"
export CABOL_MIDNIGHT_STATE_DIR="$HOME/.local/state/cabol/board-devnet"
cabol check examples/midnight/privacy_bulletin_board.cabol
cabol compile examples/midnight/privacy_bulletin_board.cabol \
  -o "$BOARD_BUNDLE" --profile board-profile.json
cabol check "$BOARD_BUNDLE"
BOARD_ADDRESS=$(cabol deploy "$BOARD_BUNDLE" --profile board-profile.json \
  --witness-config board-witnesses.json --timeout 1800) || exit $?
printf '%s\n' "$BOARD_ADDRESS"
cabol contract "$BOARD_ADDRESS" --describe --package "$BOARD_BUNDLE" --profile board-profile.json
cabol contract "$BOARD_ADDRESS" POST-MESSAGE "HELLO FROM CABOL" \
  --profile board-profile.json --witness-config board-witnesses.json --timeout 1800
cabol contract "$BOARD_ADDRESS" --read --profile board-profile.json
cabol contract "$BOARD_ADDRESS" CLEAR-MESSAGE \
  --profile board-profile.json --witness-config board-witnesses.json --timeout 1800
cabol contract "$BOARD_ADDRESS" --read --profile board-profile.json
```

Check each write's result before the next step. Deploy prints the confirmed
address to stdout and progress plus the recovery operation ID to stderr.
Keep the bundle, wallet identity, profile, encrypted state directory, and
storage password across sessions. Witness initialization creates the author
secret once using the runtime's secure random source; later processes reuse
that encrypted state. It is separate from the wallet seed.

`--describe` is offline, but the native CLI still selects a profile and checks
that its network matches the bundle. Pass the same `board-profile.json`; the
profile from a prior compile or deploy is not selected automatically.
`--read` queries the indexer and returns lossless JSON with typed ledger values.
Neither opens private providers. POST and CLEAR use SDK execution, witnesses,
proving, balancing, signing, submission,
and confirmation. Successful source/package checks do not prove chain
acceptance. If a write times out, use `cabol transaction OPERATION-ID status`
or `resume` with the same profile and state directory; resume reconciles the
existing operation and never submits again. See [USAGE](../USAGE.md) for
exact command grammar, readiness fields, exit codes, and recovery.

The historical captured installed product passed 12 offline checks, 6 mandatory SDK
tests, 18 real-proof replay checks, and 42 live devnet checks. The live run
recorded five confirmed transactions and nine public reads across the board
and scalar contracts. The walkthrough links the exact raw reports. Those
reports qualify the captured installed executable and artifacts, not a later
combined-source build. Fresh preprod wallet synchronization ran out of memory;
full synchronization and funding remain unverified. The historical preprod
report is earlier evidence. There is no mainnet compatibility claim.

Captured qualification (2026-10-04) binds source
`0658ea07d09765223710ef8566ba1141732f1408` and installed compiler
`1bgvirg8x4k4hzcndj6j7rb54k9lq8bk`. Fresh checks passed 11 installed runtime
tests, 12 offline steps, six SDK composition checks and 18 replay steps with
three verified local proofs. The local devnet cycle passed 42 steps with five
confirmed transactions, nine public reads and three later status/resume checks.
The exact [offline/proof qualification](../lode/critical-review/midnight-product-implementation-2026-10-03/H-final-installed-offline-replay-first-qualification.json)
and [devnet qualification](../lode/critical-review/midnight-product-implementation-2026-10-03/H-final-devnet-first-qualification.json)
bind the captured board and scalar packages. Preprod and mainnet remain
unqualified for this installed product.

Legacy audit/replay flags select a separate frozen route with its own proof
gate. Product compile uses the default direct backend and ordinary `--json`
when structured output is needed. Do not use `--midnight-summary-json` for
this flow; it explicitly selects frozen audit. See the route-precedence
rules in [USAGE](../USAGE.md).

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [The Sample Contract — SIMPLE-VESTING](#2-the-sample-contract--simple-vesting)
3. [Compilation](#3-compilation)
4. [Serialization — UPLC to Script Envelope](#4-serialization--uplc-to-script-envelope)
5. [On-Chain Deployment (Preview Testnet)](#5-on-chain-deployment-preview-testnet)
6. [Testing On-Chain](#6-testing-on-chain)
7. [Minting Policy — ONESHOT-NFT-MINT](#7-minting-policy--oneshot-nft-mint)
8. [Blockfrost API Alternative](#8-blockfrost-api-alternative)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Prerequisites

### Required Tools

| Tool | Purpose |
|------|---------|
| `cabol` | CABOL-to-UPLC compiler (this project) |
| `pluc` | Plutus Core evaluator + flat encoder |
| `cardano-cli` | Cardano node CLI (Conway era) |
| `jq` | JSON processing |
| `xxd` | Hex encoding (part of vim or xxd package) |

All tools except `cardano-cli` are available inside the project's nix
development shell:

```bash
# Enter the development environment (one-time banner prints here)
nix develop
# Or with direnv:
direnv allow
```

### Cardano Node

You need either:

- **A running `cardano-node`** synced to Preview testnet, with the
  `CARDANO_NODE_SOCKET_PATH` environment variable set, or
- **A Blockfrost API key** (see [Section 8](#8-blockfrost-api-alternative))

### Test ADA

Get test ADA from the Preview faucet:
<https://docs.cardano.org/cardano-testnets/tools/faucet/>

Select **Preview** network, paste your wallet address, request funds.

### Network

All commands in this guide use Preview testnet: `--testnet-magic 2`.

---

## 2. The Sample Contract — SIMPLE-VESTING

The vesting contract locks funds that can only be withdrawn by a
designated beneficiary after a deadline. Source:
`test/contracts/vesting.cabol`.

### IDENTIFICATION DIVISION

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. SIMPLE-VESTING.
AUTHOR. "ENTERPRISE-BLOCKCHAIN-GROUP".
```

Declares contract metadata. `CONTRACT-ID` is used in diagnostics and
the generated UPLC header comment.

### DATA DIVISION / LINKAGE SECTION

The LINKAGE SECTION destructures the one on-chain `ScriptContext`
argument (`Constr 0 [TxInfo; Redeemer; ScriptInfo]`). Immediate `05`s
are those Constr fields; the spending datum sits under `SCRIPT-INFO`.

```cobol
01 SCRIPT-CONTEXT.
   05 VESTING-TRANSACTION.
      10 SCR-SIGNATORIES OCCURS 10 TIMES.
         15 SCR-SIGNATORY-PKH PIC X(56).
      10 SCR-VALID-RANGE.
         15 SCR-RANGE-START   PIC S9(18) USAGE IS COMP-5.
   05 VESTING-REDEEMER.
      10 FILLER               PIC X(1).
   05 SCRIPT-INFO.
      10 VESTING-DATUM.
         15 BENEFICIARY-PKH      PIC X(56).
         15 DEADLINE-TIMESTAMP   PIC S9(18) USAGE IS COMP-5.
```

- `BENEFICIARY-PKH`: 28-byte public key hash represented as 56 hex chars in
  this source-level record
- `DEADLINE-TIMESTAMP`: POSIX timestamp in milliseconds (signed integer)

### PROCEDURE DIVISION

```cobol
PROCEDURE DIVISION.
MAIN-LOGIC.
    VALIDATE SIGNATURE OF BENEFICIARY-PKH.
    VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP.
    ACCEPT.
```

Two validation checks:

1. **Signature check**: the transaction must be signed by the pubkey
   hash stored in `BENEFICIARY-PKH` (datum).
2. **Time check**: the transaction's validity range lower bound must be
   after `DEADLINE-TIMESTAMP`.

If both pass, `ACCEPT` returns unit (success). If either fails, the
compiled UPLC halts with an error (script failure = funds stay locked).

---

## 3. Compilation

### Basic Compilation

```bash
cabol compile test/contracts/vesting.cabol
# Creates: test/contracts/vesting.uplc
```

### Compiler Flags

| Flag | Description |
|------|-------------|
| `-o FILE` | Write output to FILE (use `-` for stdout) |
| `--source-map` | Generate `.uplc.map` source map alongside |
| `-O 0` | No optimization |
| `-O 1` | Default optimization level |
| `-O 2` | Aggressive optimization (smaller scripts) |
| `--no-optimize` | Same as `-O 0` |
| `--validate` | Run semantic validation checks |
| `--compact` | Compact output (no indentation) |
| `-v` / `--verbose` | Verbose compilation output |

### Typical Development Workflow

```bash
# Validate syntax first
cabol parse test/contracts/vesting.cabol

# Inspect CPS intermediate form
cabol cps test/contracts/vesting.cabol

# Compile with source map for debugging, no optimization
cabol compile --source-map -O 0 test/contracts/vesting.cabol

# Production: max optimization, compact
cabol compile -O 2 --compact test/contracts/vesting.cabol
```

### Verify with pluc

```bash
# Parse-only check — validates UPLC syntax
pluc --parse-only test/contracts/vesting.uplc

# Pretty-print to inspect structure
pluc --echo --indent test/contracts/vesting.uplc
```

### Local Testing with Mock ScriptContext

Before deploying on-chain, test the validator locally by constructing
mock Plutus Data arguments. The project includes a comprehensive
integration test script:

```bash
scripts/test_pluc_integration.sh
```

This script builds mock V3 ScriptContext values and runs each contract
through `pluc` to verify correct accept/reject behavior.

To test manually, construct a ScriptContext as Plutus Data and pass it
as an `--arg`:

```bash
# Vesting datum: beneficiary=0xaabbccdd, deadline=1000
# TxInfo: signed by beneficiary, validity range starts at 2000
pluc test/contracts/vesting.uplc --arg '(con data (Constr 0 [
  Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [],
    Constr 0 [Constr 0 [Constr 1 [I 2000], B #01],
              Constr 0 [Constr 2 [], B #01]],
    List [B #aabbccdd], Map [], Map [],
    Constr 0 [B #00], Map [], List [], Constr 1 [], I 0],
  Constr 0 [],
  Constr 1 [Constr 0 [B #00, I 0],
            Constr 0 [Constr 0 [B #aabbccdd, I 1000]]]]))'
# Expected: (con unit ())
```

See `scripts/test_pluc_integration.sh` for the helper functions
(`build_txinfo`, `build_spending_ctx`) that make this easier.

---

## 4. Serialization — UPLC to Script Envelope

`cardano-cli` expects scripts in a JSON "text envelope" format. The
pipeline is:

```
vesting.uplc          (textual UPLC)
    │
    │  pluc --echo --output-format flat
    ▼
vesting.flat          (flat binary encoding)
    │
    │  scripts/make_envelope.sh
    ▼
vesting.plutus        (JSON text envelope for cardano-cli)
```

### Step 1: Flat-encode the UPLC

```bash
pluc --echo --output-format flat test/contracts/vesting.uplc > vesting.flat
```

> **Note**: If using `nix develop -c` to run pluc (rather than being
> inside an interactive `nix develop` shell), the shell banner will
> contaminate stdout. Either enter the nix shell interactively first, or
> use `dune exec -- pluc` from within the shell.

Verify the flat file is valid:

```bash
pluc --echo --input-format flat vesting.flat
# Should print the UPLC program back
```

### Step 2: Create JSON Text Envelope

The project includes a helper script that handles the CBOR wrapping:

```bash
scripts/make_envelope.sh vesting.flat "SIMPLE-VESTING" 3 > vesting.plutus
```

Arguments:
1. Path to `.flat` file
2. Description string (optional, default: empty)
3. Plutus version: `1`, `2`, or `3` (optional, default: `3`)

The output:

```json
{
    "type": "PlutusScriptV3",
    "description": "SIMPLE-VESTING",
    "cborHex": "59014c590149010000..."
}
```

### How the CBOR Wrapping Works

The `cborHex` field contains double-CBOR-wrapped flat bytes:

1. **Inner layer**: the flat bytes encoded as a CBOR bytestring
   (major type 2)
2. **Outer layer**: the inner encoding wrapped in another CBOR
   bytestring

CBOR bytestring header encoding:

| Length range | Header bytes |
|---|---|
| 0–23 | `0x40 + len` (1 byte) |
| 24–255 | `0x58`, len (2 bytes total) |
| 256–65535 | `0x59`, len big-endian (3 bytes total) |
| 65536–4294967295 | `0x5a`, len big-endian (5 bytes total) |

For a 329-byte flat file:
- Inner: `59 0149` + 329 bytes of flat data = 332 bytes
- Outer: `59 014c` + 332 bytes = 335 bytes total
- Hex-encoded: 670 characters in `cborHex`

### Manual Wrapping (without the helper script)

If you prefer not to use the helper script:

```bash
FLAT_HEX=$(xxd -p -c 99999 vesting.flat)
FLAT_LEN=$(wc -c < vesting.flat | tr -d ' ')

# Compute CBOR headers (for typical script sizes in 256–65535 range)
INNER_HEADER=$(printf '59%04x' "$FLAT_LEN")
INNER_HEX="${INNER_HEADER}${FLAT_HEX}"
INNER_LEN=$(( ${#INNER_HEX} / 2 ))
OUTER_HEADER=$(printf '59%04x' "$INNER_LEN")
CBOR_HEX="${OUTER_HEADER}${INNER_HEX}"

cat <<EOF
{
    "type": "PlutusScriptV3",
    "description": "SIMPLE-VESTING",
    "cborHex": "$CBOR_HEX"
}
EOF
```

> **Note**: The simplified manual version assumes script size is in the
> 256–65535 byte range (covers virtually all real scripts). The helper
> script handles all size ranges.

---

## 5. On-Chain Deployment (Preview Testnet)

### 5a. Generate a Wallet

Skip this if you already have a wallet.

```bash
# Generate payment keys
cardano-cli conway address key-gen \
  --verification-key-file wallet.vkey \
  --signing-key-file wallet.skey

# Build the address for Preview testnet
cardano-cli conway address build \
  --testnet-magic 2 \
  --payment-verification-key-file wallet.vkey \
  --out-file wallet.addr

cat wallet.addr
# addr_test1qz...
```

Fund from the Preview faucet:
<https://docs.cardano.org/cardano-testnets/tools/faucet/>

Verify funds arrived:

```bash
cardano-cli conway query utxo \
  --address $(cat wallet.addr) \
  --testnet-magic 2
```

### 5b. Generate the Script Address

```bash
cardano-cli conway address build \
  --testnet-magic 2 \
  --payment-script-file vesting.plutus \
  --out-file vesting.addr

cat vesting.addr
# addr_test1wz... (script addresses start with a different prefix)
```

### 5c. Lock Funds at the Vesting Script

Construct the datum. For the vesting contract, the datum is
`Constr 0 [B <beneficiary-pkh>, I <deadline-posix-ms>]`:

```bash
# Get the beneficiary's pubkey hash
BENEFICIARY_PKH=$(cardano-cli conway address key-hash \
  --payment-verification-key-file wallet.vkey)

# Set deadline to a future POSIX timestamp (milliseconds)
# Example: 2025-06-15 00:00:00 UTC = 1750000000 seconds = 1750000000000 ms
DEADLINE=1750000000000

# Write datum as JSON (cardano-cli "detailed" schema)
cat > datum.json <<EOF
{
  "constructor": 0,
  "fields": [
    {"bytes": "$BENEFICIARY_PKH"},
    {"int": $DEADLINE}
  ]
}
EOF
```

Find a UTXO to spend:

```bash
cardano-cli conway query utxo \
  --address $(cat wallet.addr) \
  --testnet-magic 2
```

Pick a UTXO with enough ADA (at least 12 ADA to cover the locked amount
plus fees). Replace `<wallet-utxo>` below with the UTXO identifier
(format: `txhash#index`).

```bash
# Lock 10 ADA at the script address with inline datum
cardano-cli conway transaction build \
  --testnet-magic 2 \
  --tx-in <wallet-utxo> \
  --tx-out "$(cat vesting.addr)+10000000" \
  --tx-out-inline-datum-file datum.json \
  --change-address $(cat wallet.addr) \
  --out-file lock.tx

cardano-cli conway transaction sign \
  --tx-file lock.tx \
  --signing-key-file wallet.skey \
  --out-file lock.tx.signed

cardano-cli conway transaction submit \
  --testnet-magic 2 \
  --tx-file lock.tx.signed
```

### 5d. Verify the Lock

```bash
cardano-cli conway query utxo \
  --address $(cat vesting.addr) \
  --testnet-magic 2 --output-json | jq .
```

You should see your 10 ADA UTXO with the inline datum at the script
address.

### 5e. Unlock (Spend from the Vesting Script)

To unlock, two conditions must hold:
1. The beneficiary must sign the transaction
2. The current time must be past the deadline

```bash
# Redeemer is unit (unused by this contract)
cat > redeemer.json <<EOF
{"constructor": 0, "fields": []}
EOF
```

Query UTXOs at the script address and your wallet:

```bash
# Script UTXO (to spend)
cardano-cli conway query utxo \
  --address $(cat vesting.addr) \
  --testnet-magic 2

# Wallet UTXO (for collateral)
cardano-cli conway query utxo \
  --address $(cat wallet.addr) \
  --testnet-magic 2
```

Build the spending transaction. Replace `<script-utxo>`,
`<wallet-utxo-for-collateral>`, and `<slot-after-deadline>` with actual
values:

```bash
cardano-cli conway transaction build \
  --testnet-magic 2 \
  --tx-in <script-utxo> \
  --tx-in-script-file vesting.plutus \
  --tx-in-inline-datum-present \
  --tx-in-redeemer-file redeemer.json \
  --tx-in-collateral <wallet-utxo-for-collateral> \
  --required-signer wallet.skey \
  --invalid-before <slot-after-deadline> \
  --change-address $(cat wallet.addr) \
  --out-file unlock.tx

cardano-cli conway transaction sign \
  --tx-file unlock.tx \
  --signing-key-file wallet.skey \
  --out-file unlock.tx.signed

cardano-cli conway transaction submit \
  --testnet-magic 2 \
  --tx-file unlock.tx.signed
```

**Calculating the slot number**: The `--invalid-before` flag takes a
slot number, not a POSIX timestamp. To convert:

```bash
# Query the current tip to get slot/time relationship
cardano-cli conway query tip --testnet-magic 2 | jq .

# Preview testnet slot length is 1 second.
# Genesis start time for Preview: check the shelley genesis file
# or use: slot ≈ posix_seconds - genesis_start_seconds
```

---

## 6. Testing On-Chain

### Before Deployment: Local Testing

Always test locally with `pluc` before deploying:

```bash
# Run the integration test suite
scripts/test_pluc_integration.sh

# Or test a specific contract manually
pluc test/contracts/vesting.uplc --arg '(con data (...))'
```

### After Locking: Verify Funds

```bash
cardano-cli conway query utxo \
  --address $(cat vesting.addr) \
  --testnet-magic 2 --output-json | jq .
```

### Failure Testing

Attempt to unlock before the deadline — the script should reject:

```bash
# Set --invalid-before to a slot BEFORE the deadline
# The transaction build should fail with a script execution error
```

### Success Testing

After the deadline has passed, the unlock transaction should succeed.
Verify the funds moved back to your wallet:

```bash
cardano-cli conway query utxo \
  --address $(cat wallet.addr) \
  --testnet-magic 2
```

### Cost Analysis

Estimate execution costs locally before paying real fees:

```bash
pluc --costs-stdout test/contracts/vesting.uplc --arg '(con data (...))'
# Outputs: CPU steps and memory units consumed
```

Compare with actual on-chain costs visible in the transaction details
on a block explorer (e.g., CardanoScan Preview).

---

## 7. Minting Policy — ONESHOT-NFT-MINT

Second example using `test/contracts/nft-mint.cabol`: a one-shot NFT
minting policy.

### 7a. Contract Overview

Key differences from the spending validator:

- `SCRIPT-PURPOSE. MINTING` — declares this as a minting policy, not a
  spending validator
- `SELECT UTXO-REFERENCE` — one-shot pattern: a specific UTXO must be
  consumed to authorize the mint (ensures the policy can only mint once)
- `INSPECT TALLYING` — counts matching inputs/assets in the transaction

Three validation checks:

1. The authority UTXO must be spent as an input
2. Exactly one asset under the policy's currency symbol must be minted
3. The minted quantity must be exactly 1

```cobol
PROCEDURE DIVISION.
MAIN-LOGIC.
    INSPECT SCR-INPUTS
        TALLYING WS-MINTED-ASSET-COUNT FOR MINT-AUTHORITY-UTXO.
    IF WS-MINTED-ASSET-COUNT IS NOT EQUAL TO 1
       REJECT BECAUSE "MINT AUTHORITY UTXO NOT SPENT"
    END-IF.

    INSPECT SCR-MINTED-VALUE
        TALLYING WS-MINTED-ASSET-COUNT FOR ANY ASSET
        OF CURRENT-POLICY-ID.
    IF WS-MINTED-ASSET-COUNT IS NOT EQUAL TO 1
       REJECT BECAUSE "MUST MINT EXACTLY ONE ASSET"
    END-IF.

    MOVE SCR-MINTED-QUANTITY(1) TO WS-MINTED-ASSET-QTY.
    IF WS-MINTED-ASSET-QTY IS NOT EQUAL TO 1
       REJECT BECAUSE "NFT QUANTITY MUST BE 1"
    END-IF.
    ACCEPT.
```

### 7b. Compilation and Serialization

Same pipeline as the spending validator:

```bash
# Compile
cabol compile test/contracts/nft-mint.cabol

# Flat-encode
pluc --echo --output-format flat test/contracts/nft-mint.uplc > nft-mint.flat

# Create envelope
scripts/make_envelope.sh nft-mint.flat "ONESHOT-NFT-MINT" 3 > nft-mint.plutus
```

Get the script hash (this becomes the CurrencySymbol / PolicyId):

```bash
cardano-cli conway transaction policyid \
  --script-file nft-mint.plutus
# e.g.: a1b2c3d4e5f6...
```

### 7c. Minting Transaction

```bash
POLICY_ID=$(cardano-cli conway transaction policyid \
  --script-file nft-mint.plutus)
ASSET_NAME=$(echo -n "MyNFT" | xxd -p)

# Redeemer (unused)
cat > redeemer.json <<EOF
{"constructor": 0, "fields": []}
EOF

cardano-cli conway transaction build \
  --testnet-magic 2 \
  --tx-in <authority-utxo> \
  --mint "1 ${POLICY_ID}.${ASSET_NAME}" \
  --mint-script-file nft-mint.plutus \
  --mint-redeemer-file redeemer.json \
  --tx-in-collateral <collateral-utxo> \
  --tx-out "$(cat wallet.addr)+1500000+1 ${POLICY_ID}.${ASSET_NAME}" \
  --change-address $(cat wallet.addr) \
  --out-file mint.tx

cardano-cli conway transaction sign \
  --tx-file mint.tx \
  --signing-key-file wallet.skey \
  --out-file mint.tx.signed

cardano-cli conway transaction submit \
  --testnet-magic 2 \
  --tx-file mint.tx.signed
```

The `<authority-utxo>` must match the UTXO reference hardcoded in the
contract's `SELECT UTXO-REFERENCE` clause. In the sample contract this
is:

```
"b4a3c2d1e5f6789012345678901234567890123456789012345678901234#0"
```

For a real deployment, you would compile a contract with your own UTXO
reference.

### 7d. Known Limitations

> **Experimental**: The nft-mint contract compiles and serializes
> correctly, but runtime correctness is blocked by:
>
> - **GAP-H8**: `INSPECT TALLYING` compares TxInInfo against TxOutRef
>   (type mismatch). The authority UTXO check may not match correctly
>   on-chain.
>
> The compilation and serialization pipeline works end-to-end. Runtime
> correctness is pending GAP-H8 resolution. See `lode/GAPS.md`.

---

## 8. Blockfrost API Alternative

For developers without a local `cardano-node`, Blockfrost provides a
REST API for chain queries and transaction submission.

### Setup

1. Create a free account at <https://blockfrost.io>
2. Create a project for **Preview** testnet
3. Copy your project ID (API key)

```bash
export BLOCKFROST_PROJECT_ID="previewXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX"
export BLOCKFROST_URL="https://cardano-preview.blockfrost.io/api/v0"
```

### Query UTXOs

Instead of `cardano-cli conway query utxo`:

```bash
# Query UTXOs at an address
curl -s -H "project_id: $BLOCKFROST_PROJECT_ID" \
  "$BLOCKFROST_URL/addresses/$(cat wallet.addr)/utxos" | jq .

# Query UTXOs at the script address
curl -s -H "project_id: $BLOCKFROST_PROJECT_ID" \
  "$BLOCKFROST_URL/addresses/$(cat vesting.addr)/utxos" | jq .
```

### Submit Transactions

After building and signing a transaction with `cardano-cli`, submit
the signed CBOR via the API:

```bash
# Extract CBOR from signed tx
SIGNED_CBOR=$(cat unlock.tx.signed | jq -r '.cborHex')

# Submit
curl -s -X POST \
  -H "project_id: $BLOCKFROST_PROJECT_ID" \
  -H "Content-Type: application/cbor" \
  --data-binary @unlock.tx.signed \
  "$BLOCKFROST_URL/tx/submit"
```

> **Note**: You still need `cardano-cli` locally to build and sign
> transactions. Blockfrost replaces only the chain query and submission
> parts — you do not need a running `cardano-node`.

### Query Current Tip

```bash
curl -s -H "project_id: $BLOCKFROST_PROJECT_ID" \
  "$BLOCKFROST_URL/blocks/latest" | jq '{slot, time, height: .height}'
```

---

## 9. Troubleshooting

### "Script hash mismatch"

The script hash is derived from the serialized bytes. If you re-compile
or re-serialize, the hash (and therefore the script address) changes.
Always re-derive the address after re-serializing:

```bash
cardano-cli conway address build \
  --testnet-magic 2 \
  --payment-script-file vesting.plutus \
  --out-file vesting.addr
```

### "Redeemer execution failed" / "Script execution error"

Common causes:
- **Wrong datum structure**: the datum must match the contract's LINKAGE
  SECTION layout exactly. Check field order and types.
- **Wrong redeemer**: for vesting, use `{"constructor": 0, "fields": []}`
  (unit).
- **Conditions not met**: beneficiary didn't sign, or deadline not
  reached.

Debug locally first:

```bash
pluc test/contracts/vesting.uplc --arg '(con data (...your context...))'
```

### "Missing collateral" / "InsufficientCollateral"

Script transactions require a collateral UTXO (pure ADA, no tokens).
Add `--tx-in-collateral <utxo>` pointing to a wallet UTXO with at
least 5 ADA.

### "Slot too early" / "OutsideValidityIntervalUTxO"

The `--invalid-before` slot must be after the deadline for the vesting
contract to accept. Query the current tip and ensure the slot is past
the deadline:

```bash
cardano-cli conway query tip --testnet-magic 2
```

### "Script too large" / "MaxTxSizeUTxO"

Use a higher optimization level to reduce script size:

```bash
cabol compile -O 2 --compact test/contracts/vesting.cabol
pluc --echo --output-format flat test/contracts/vesting.uplc > vesting.flat
scripts/make_envelope.sh vesting.flat "SIMPLE-VESTING" > vesting.plutus
```

### UPLC Version Compatibility

CABOL generates UPLC version 1.0.0 programs. If you encounter version
mismatch errors, verify the UPLC header:

```bash
pluc --echo test/contracts/vesting.uplc | head -1
# Expected: (program 1.0.0 ...)
```

### Banner Contamination in Flat Files

When using `nix develop -c pluc ...` the shell banner is written to
stdout before pluc's output, corrupting binary flat files. Solutions:

1. **Best**: Enter the nix shell interactively (`nix develop`), then
   run pluc commands — the banner prints once at shell entry.
2. **Alternative**: Use `direnv` — the banner prints when the
   environment loads, not on each command.

---

*Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
Licensed under Apache 2.0*
