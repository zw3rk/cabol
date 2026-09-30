# Lane A — what midnight-js consumes at deploy/call time

**Provenance:** explore subagent analysis, 2026-09-30, question set A
(runtime consumption). Preserved verbatim per the repo evidence law.
Citations refer to paths under `/Users/angerman/Projects/zw3rk/cabol/`;
`dapp/` = `build/midnight-devnet-spike/dapp/node_modules/@midnight-ntwrk/`.

## Q1 — Structure of the compactc-generated `contract/index.js`

**It is fully self-contained, contract-specific JS. It never references the
zkir/keys assets.** The only import is `@midnight-ntwrk/compact-runtime`
(`compact-out/contract/index.js:1`), whose VM primitives are re-exports of
the onchain-runtime WASM (`dapp/compact-runtime/dist/index.js:28`).

Structure (line numbers in `compact-out/contract/index.js`):

- **:2** — `__compactRuntime.checkRuntimeVersion('0.16.0')` (version gate).
- **:4–67** — type descriptors: `_descriptor_0 =
  CompactTypeUnsignedInteger(18446744073709551615n, 8)` (Uint<64>),
  `_descriptor_1 = CompactTypeBytes(32)`, `_descriptor_2 =
  CompactTypeBytes(64)`, `_descriptor_9` (u8 ledger-array index), plus
  tuple/Either/ContractAddress descriptor classes with
  `alignment()/fromValue()/toValue()`.
- **:69–152** — `class Contract`: constructor validates the witnesses object;
  builds `this.circuits` as wrappers that type-check args, initialize
  `partialProofData = { input, output, publicTranscript,
  privateTranscriptOutputs }`, delegate to `_post_message_0`/
  `_clear_message_0`, return `{ result, context, proofData, gasCost }`.
  `impureCircuits`/`provableCircuits` alias `circuits` (:144–151).
- **:84–119** — `post_message` wrapper: arg checks, `Bytes<64>` check,
  `partialProofData.input = { value, alignment }`.
- **:153–252** — `initialState(constructorContext)`: 3-slot null
  `StateValue` array, `setOperation('post_message'|'clear_message', new
  ContractOperation())` (empty ops — verifier keys injected later by
  compact-js), then six `queryLedgerState` push/ins programs initializing
  cell 0 = 0n, cell 1 = 64 zero bytes, cell 2 = 32 zero bytes.
- **:257–273** — `_get_local_witness_0`: `createWitnessContext(...)`, calls
  `this.witnesses.get_local_witness(...)`, validates 32-byte result, pushes
  into `privateTranscriptOutputs`.
- **:274–327** — `_post_message_0`: reads cell 0 via query program
  `[{dup:{n:0}}, {idx:{path:[{tag:'value', value: u8(0)}]}}, {popeq}]`,
  asserts == 0n (`BB-POST-001: BOARD IS OCCUPIED`, :290), calls witness,
  `persistentHash` over `"bboard:pk:"` ++ secret (:292–294), writes cells
  0/1/2 (:296–325).
- **:328–397** — `_clear_message_0`: asserts cell 0 == 1 (`BB-CLEAR-001`),
  recomputes derived key, asserts == cell 2 (`BB-AUTH-001: NOT THE
  AUTHOR`, :363), resets cells.
- **:411–468** — `ledger(state)` decoder (Q5).
- **:469–477** — `pureCircuits = {}`, `contractReferenceLocations`
  (cross-contract references — none here).

Witness glue, per-circuit executors, and the state decoder are all
**code-generated per contract** into JS; nothing is loaded from `zkir/` or
`keys/` by this file.

## Q2 — Load path for `zkir/*.bzkir` and `keys/*.{prover,verifier}`

**File reading** — `NodeZkConfigProvider`
(`dapp/midnight-js-node-zk-config-provider/src/node-zk-config-provider.ts`):
hardcoded layout `keys/` + `.prover`/`.verifier`, `zkir/` + `.bzkir`
(:24–40); `readFile = fs.readFile(path.join(directory, subDir, circuitId +
ext))` (:61–63); `createProverKey/createVerifierKey/createZKIR` are identity
branding functions, no parsing (`dapp/midnight-js-types/dist/index.mjs:236–254`).

**Verifier keys (deploy time)** — compact-js
`ContractExecutableImpl.initialize`
(`dapp/compact-js/dist/esm/effect/ContractExecutable.js:73–92`) reads
verifier keys and assigns raw bytes to `operation.verifierKey` (:86) on the
compact-runtime `ContractState`; that state goes into `ContractDeploy` →
deploy tx (`dapp/midnight-js-contracts/dist/index.mjs:436–443`). Bytes are
parsed by the ledger/onchain-runtime WASM layer: both WASMs embed
`midnight:verifier-key[v6]:` / `verifier-key[v6]` magics (verified via
`strings`).

**Prover key + bzkir (prove time only)**:
1. `submitTxCore` → `providers.proofProvider.proveTx(unprovenTx)`
   (`midnight-js-contracts/dist/index.mjs:197–201`).
2. `httpClientProofProvider.proveTx` → `unprovenTx.prove(provider,
   costModel)` — `Transaction.prove` is ledger-v8 WASM
   (`dapp/ledger-v8/ledger-v8.d.ts:2335`).
3. WASM calls `provider.check/prove(serializedPreimage, keyLocation, …)`
   where `keyLocation` = circuit ID string.
4. HTTP provider lazily resolves key material via `zkConfigProvider.get`
   → `{ proverKey, verifierKey, ir }` = raw file bytes.
5. `createProvingPayload(serializedPreimage, overwriteBindingInput,
   keyMaterial)` (ledger-v8 WASM) → POST `/prove` as
   `application/octet-stream`.

**Critical fact: no local JS/WASM in the deploy/call path ever parses
`.bzkir` or `.prover`** — only the external proof server (or zkir-v2 WASM
in the wallet's local-proving path, unused by the spike harness).

`CompiledContract.withCompiledFileAssets(dir)` only stores the path;
`getCompiledAssetsPath` has zero callers in the installed packages.
`compiler/contract-info.json` is read by nothing; `.zkir` text likewise
(`ZKIR_EXT='.bzkir'` only).

## Q3 — The version gate

JS-side only, string baked into the generated module:
`compact-out/contract/index.js:2` → `checkRuntimeVersion('0.16.0')` →
`dapp/compact-runtime/dist/version.js:3–16` (equal major; for 0.x equal
minor; expected patch ≤ actual). NOT read from contract-info.json or any
bzkir header.

The ZKIR version is a separate binary-side gate: `.bzkir` header
`midnight:ir-source[v2]:` + compact-serde body; `.zkir` text carries
`"version": {"major": 2, "minor": 0}`. `.verifier` header
`midnight:verifier-key[v6]:`; `.prover` header
`midnight:prover-key[v7](ir-source[v2]):` + gzip blob.

Empirical probe (recorded: `probe-ir-version.mjs` / `probe-ir-version.log`
in this dossier), official `@midnight-ntwrk/zkir-v2@2.1.1` npm WASM:

```
Zkir.deserialize(post_message.bzkir)  → OK, k=13; re-serialize byte-equal
jsonIrToBinary(post_message.zkir)     → byte-equal to compactc's .bzkir
version {2,1} / {2,2} / {3,0}         → REJECTED: Unhandled version: X
```

**Correction to an earlier premise:** the IR `version` accepted by official
released zkir 2.1.x tooling is exactly **2.0**. The `"ir-source-v2.1"` label
in CABOL's pins (`src/midnight_audit/midnight_official_audit.ml:41–42`,
`src/midnight/mzkr_readiness_inventory.ml:273–274`,
`src/midnight/official_external_contract.ml:22–23`) is the midnight-zkir
*crate* 2.1.0 / instruction-set label, not the serialized IR version. If
CABOL's direct backend emits `"minor": 1` in its `.zkir`, the released
official toolchain rejects it.

## Q4 — Circuit execution at call time

`callTx.post_message(...)` synthesized by `createCircuitCallTxInterface`
(`midnight-js-contracts/dist/index.mjs:1499–1514`):

1. `submitCallTx` → `createUnprovenCallTx` (:1029–1045).
2. compact-js `ContractExecutableImpl.circuit` (`ContractExecutable.js:107–145`)
   builds the runtime context and **calls the generated JS circuit**;
   ledger reads/writes run as query programs through `queryLedgerState` →
   `QueryContext.query` in onchain-runtime WASM
   (`dapp/compact-runtime/dist/circuit-context.js:119–149`); witness is user
   JS; `persistentHash` is a compact-runtime primitive. Result:
   `{ result, context, proofData, gasCost }`.
3. compact-js partitions the public transcript via ledger-v8
   `partitionTranscripts`/`PreTranscript` (`ContractExecutable.js:38–45,133`).
4. midnight-js-contracts builds `ContractCallPrototype(contractAddress,
   circuitId, op, guaranteedTranscript, fallibleTranscript,
   privateTranscriptOutputs, input, output,
   communicationCommitmentRandomness(), key_location=circuitId)`
   (:459–475) → `Intent.addCall` → `Transaction.fromPartsRandomized`.
5. ledger-v8 WASM builds the serialized preimage
   (`proofDataIntoSerializedPreimage`, `ledger-v8.d.ts:588`) and calls the
   provider per circuit.
6. `createProvingPayload(...)` → POST `/prove`; proof bytes attached by the
   WASM.
7. `walletProvider.balanceTx(provenTx)` → `midnightProvider.submitTx` →
   `watchForTxData`.

Circuit assertions fire **client-side during step 2**, before submission
(confirmed live: negative POST failed with `BB-POST-001`, no chain tx —
EVIDENCE.md §4 AC5 of the devnet dossier).

## Q5 — The ledger-state decoder

Generated `ledger(stateOrChargedState)` (`compact-out/contract/index.js:411–468`):
throwaway `QueryContext` over `dummyContractAddress()` with
`CostModel.initialCostModel()`; each getter runs the generic query program
`[{dup:{n:0}}, {idx:{…path:[{tag:'value', value: u8(fieldIndex)}]}},
{popeq}]` and decodes with the field descriptor. Indexer returns serialized
state → `ContractState.deserialize` (ledger-v8 WASM,
`dapp/midnight-js-indexer-public-data-provider/dist/index.mjs:460,682–703`).

Generic over compact-runtime `CompactType` descriptors
(`dapp/compact-runtime/dist/compact-types.d.ts:1–21`). For the bulletin
board CABOL must generate: three descriptors, the u8 index descriptor, an
`initialState` writing a 3-cell array in declaration order (indices 0/1/2 —
matching contract-info.json "index" fields), three getters. Mechanical.

## Q6 — VERDICT

**A drop-in `contract/` directory is plausible.** Split:

**Interface-match (freely generatable):** module shape (`Contract` class
with `constructor(witnesses)`, `circuits`/`impureCircuits`/
`provableCircuits`, `initialState`, exported `ledger`, `pureCircuits`,
`contractReferenceLocations`); `checkRuntimeVersion('0.16.0')` against
compact-runtime 0.16.x; circuit IDs double as artifact filenames.
`contract-info.json`/`.zkir` text/`index.js.map`/`withCompiledFileAssets`
not consumed.

**Hard points:**
1. `.bzkir`: magic + IR version exactly {2,0} for released tooling —
   de-risked by byte-exact `jsonIrToBinary` round-trip (probe log).
2. `.prover`/`.verifier`: require full PLONK-style key derivation over the
   Midnight SRS — keep the official `zkir` binary in the pipeline
   (`zkir compile`, already encoded in CABOL's audit config,
   `src/midnight_audit/midnight_official_audit.ml:58–64`). **compactc is
   droppable; the zkir tool is not.**
3. Verifier-key validity on-chain: keys embedded in deploy tx are parsed by
   node/ledger (`verifier-key[v6]`); must correspond to the circuit IR.
4. **JS↔ZKIR semantic lock** (deepest): the JS executor's transcripts must
   match what the ZKIR constrains — same op order, same aligned values,
   same public-input declaration order — else proving/verification fails.
5. State layout: cell array in declaration order, identical index constants
   across initialState/circuits/ledger().
