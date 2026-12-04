# Lane C — proof + transaction-assembly protocol path

**Provenance:** explore subagent analysis, 2026-09-30, question set C
(protocol side). Preserved per the repo evidence law.

Repo state used: working tree at
`integration/corpus-idiomatic-translation-20260917`; installed npm tree
`build/midnight-devnet-spike/dapp/node_modules/@midnight-ntwrk/*`
(midnight-js 4.0.4, ledger-v8 8.1.2, onchain-runtime-v3 3.1.1,
compact-runtime 0.16.0, zkir-v2 2.1.1); pinned upstream ledger source
`implementer/midnight-r4/upstream/ledger/` (rev b355195, workspace
8.1.0/pre-8.2 master); upstream tags ledger-8.0.3, ledger-8.1.0,
ledger-8.2.0-rc.1, zkir-2.1.0/2.1.1 fetched read-only from GitHub for
version forensics.

## Q1 — Proof-server 8.0.3 vs ZKIR/IR versions

Wire format identical between 8.0.3 and the pinned tree:
- `POST /prove` body = tagged `(ProofPreimageVersioned,
  Option<ProvingKeyMaterial>, Option<Fr>)` — `proof-server/src/endpoints.rs:256-260`
  (b355195; verbatim at tag ledger-8.0.3).
- `ProofPreimageVersioned` = tag `proof-preimage-versioned`, single valid
  discriminant 1 → `V2(Arc<ProofPreimage>)` (`ledger/src/structure.rs:223-264`);
  `ProofPreimage` fields at `transient-crypto/src/proofs.rs:711-729`.
- `POST /check` body = `(ProofPreimageVersioned, Option<WrappedIr>)`;
  `WrappedIr` = `#[tag = "wrapped-ir"]` newtype over bytes
  (proofs.rs:651-654); JS payload builders at `ledger-wasm/src/lib.rs:239-289`.
- No `/verify`: proving self-verifies inside the server
  (proofs.rs:760-768); client-side verification separate (adapter does it,
  proof_adapter/src/lib.rs:924-931).

**IR acceptance — the critical finding:**
- At `ledger-8.0.3` and `ledger-8.1.0` tags, `zkir/src/ir.rs` has only
  `#[tag = "ir-source[v2]"]` and **no `IrMinorVersion`** (verified by
  fetching both tags; same for zkir-2.1.0/2.1.1 tags). Proof-server
  8.0.3's `versioned_ir.rs` at that tag uses plain
  `tagged_deserialize::<zkir_v2::IrSource>` — one format only. zkir-v3
  exists only behind the `experimental` cargo feature.
- IR 2.1 (`ir-source[v2-generic]` + `IrMinorVersion{V0,V1}`) first appears
  in pinned rev b355195 and upstream `ledger-8.2.0-rc.1`. The dcSpark
  mirror changelog records "feat: proof-server support for ZKIR 2.1"
  under "Unreleased (8.2)" — after 8.1.0.
- **Local evidence that proof-server 8.0.3 accepts IR 2.1: none — and the
  upstream evidence says it does not.** The 8.0.3 container is
  digest-pinned but unaudited; the R12 dossier's API analysis was done
  against b355195 source (8.2-era), not 8.0.3 source. What IS proven:
  devnet spike ran proof-server 8.0.3 against compactc-0.31.1 output =
  IR 2.0 (`compact-out/zkir/post_message.zkir:2`, `.bzkir` magic
  `midnight:ir-source[v2]:`).
- CABOL direct-ZKIR emits IR 2.1
  (`build/midnight-official-audit/contract.direct-zkir-official-text.json:820`;
  binary magic `midnight:ir-source[v2-generic]:`).
- **Mitigation exists:** the b355195 zkir tool derives binary format from
  the input JSON minor (`IrSource::load` accepts 0..=1,
  `zkir/src/ir.rs:542-556`; `serialize_to_tagged` writes old
  `ir-source[v2]` when V0, :502-509; prover-key facade tag handles V0,
  :106-108,511-527). CABOL emitting `minor:0` JSON produces
  8.0.3-compatible artifacts through the same pinned tool. Caveat: VM has
  version-conditional instruction arms (`ir_vm.rs:607,622,732`;
  `nr_pow2range_cols` 1 vs 4, :864-866); IR 2.1 is "functionally identical
  to 2.0, but with additional optimizations" (zkir/CHANGELOG.md at
  b355195). CABOL's op inventory does use `cond_select`/`constrain_bits`
  (the version-conditional arms) — needs a verification pass, not an
  assumption.

## Q2 — Transaction-context binding into the proof preimage

**The tx context is not in the preimage when built; the ledger overwrites
`binding_input` at prove time.**

1. `ProofPreimage::construct_proof` (ledger/src/construct.rs:514-574):
   inputs, private transcript, public transcript inputs/outputs,
   communications_commitment — and `binding_input = 0` placeholder:
   "This gets populated correctly during proving" (:556-558).
2. During `Transaction.prove`: each ContractCall checked, noops spliced
   into transcripts, gas re-costed, then
   `prover.prove(preimage, Some(intermediate_call.binding_input(binding_commitment)))`
   (prove.rs:355-363) — the overwrite IS the tx-context binding.
3. `binding_input(binding_com)` (verify.rs:1884-1926) =
   `Fr::from_le_bytes(SHA256("midnight:binding-input[v1]" ‖ address ‖
   entry_point ‖ guaranteed(gas, effects) ‖ Option<fallible>(gas,
   effects) ‖ guaranteed instruction count ‖ parent intent
   binding_commitment)[..31])`. Same domain separator at ledger-8.0.3.
4. The intent's binding_commitment starts as PedersenRandomness; the tx's
   binding_randomness sums over intents/coin offers (construct.rs:272-289);
   `bind()` seals each intent (semantics.rs:1927-1945;
   structure.rs:855-860). The proof binds: contract address, circuit id,
   exact transcript content+cost, enclosing intent commitment.
5. **Where this runs in midnight-js: inside ledger-v8 WASM, not JS.**
   `Transaction.prove(provider, cost_model)` (ledger-v8.d.ts:2335) enters
   Rust (`ledger-wasm/src/tx.rs:347-467`), which calls the JS
   `ProvingProvider.prove(serializedPreimage, keyLocation,
   overwriteBindingInput)` with the tx-context value already computed
   (tx.rs:410-432). The JS provider forwards into the `/prove` payload.
6. Our audit replay is context-free by design (binding_input = fresh
   OsRng; dossier §"no tx context… self-contained"). Real
   ledger-touching circuits have non-empty public transcripts.

**Consequence:** a hand-rolled prover must compute `binding_input` itself
(encodings pinned in fetched crates), **or** reuse ledger-v8 WASM's
`Transaction.prove` with a custom ProvingProvider — then binding is free
and exactly what midnight-js does today.

## Q3 — Transaction assembly on ledger-v8

**Deploy tx** (`midnight-js-contracts/dist/index.mjs:436-443`):
`Transaction.fromParts(networkId, zswapOffer, undefined,
Intent.new(ttl).addDeploy(new ContractDeploy(initialState)))`.
`ContractDeploy` carries initial `ContractState` (randomized address,
ledger-v8.d.ts:2238-2253; nonce random in Rust, construct.rs:292-299).
**Deploys carry no circuit proof** — `ContractAction::prove` passes
`Deploy` through unchanged (prove.rs:245). The initial state's operations
map holds each circuit's verifier key (`ContractOperation.verifierKey`
settable, ledger-v8.d.ts:706-716; populated from zkConfigProvider
`.verifier` files, ContractExecutable.js:75-86), plus
`maintenanceAuthority` and `data: ChargedState`.

**Call tx** (:459-475): `Intent.new(ttl).addCall(new
ContractCallPrototype(contractAddress, circuitId, op,
guaranteedTranscript, fallibleTranscript, privateTranscriptOutputs,
input, output, communicationCommitmentRandomness(),
keyLocation=circuitId))` → `Transaction.fromPartsRandomized(...)`.
Unshielded outputs claimed by transcripts attach as
`intent.guaranteedUnshieldedOffer`/`fallibleUnshieldedOffer`.

**Lifecycle:** `UnprovenTransaction = Transaction<SignatureEnabled,
PreProof, PreBinding>` → `prove()` → `Transaction<S, Proof, B>` → signing
→ `bind()` → `FinalizedTransaction`. Harness sequence: `proveTx` →
`balanceUnboundTransaction` → `signRecipe` → `finalizeRecipe`
(wallet-sdk-facade/dist/index.js:289-312; `finalizeTransaction` :350-356).

TTL per-intent (midnight-js uses 1 hour). Signatures: Schnorr over
`Intent.signatureData(segmentId)`. Fees: DUST via
`wallet-sdk-dust-wallet.balanceTransactions` (facade :217-222); estimation
uses `mockProve()` + `TransactionCostModel`/`LedgerParameters` (:2328,2668).
NIGHT must be registered for DUST generation first. Balancing txs
(shielded zswap + unshielded + dust) are wallet-built and merged
(`mergeUnprovenTransactions`, :204-231); zswap/dust proofs are builtin
circuits (`midnight/zswap/spend`, `midnight/zswap/output`,
`midnight/dust/spend` — prove.rs:380-384) proved against the same proof
server (facade :83-91,352).

| Step | Verdict |
|---|---|
| Intent/Offer/Transaction construction, markers, TTL, bind, merge, serialize | **Contract-agnostic** — pure ledger-v8 WASM API |
| DUST fee balancing, NIGHT registration, signing, wallet sync | **Contract-agnostic** — wallet-sdk |
| Verifier-key embedding in ContractState operations | **Contract-agnostic given `.verifier` bytes** |
| Contract proofs via proof server or in-process | **Contract-agnostic given preimage + key material** |
| Producing `ContractCallPrototype` payload (input/output AlignedValues, transcripts, private outputs, next zswap state, initial ContractState) | **Executor-dependent** — today produced by compact-js + compact-runtime executing compactc-emitted JS. **The piece a CABOL executor must replace.** |

The execution substrate (`QueryContext`, `runProgram`, `StateValue`,
`ChargedState`, `proofDataIntoSerializedPreimage`,
`communicationCommitment`, `transientCommit`/`transientHash`/
`persistentHash`) is exported from onchain-runtime-v3
(onchain-runtime-v3.d.ts:209-241,395-400,588-594) and re-exported by
compact-runtime — **public API, not compactc-internal**.

## Q4 — Submission path

`walletProvider.submitTx(tx)` → `WalletFacade.submitTransaction`
(:193-203) → `submissionService.submitTransaction(tx, 'Finalized')` →
`PolkadotNodeClient` over polkadot.js `ApiPromise` + `WsProvider` to the
node websocket (`wallet-sdk-node-client/dist/effect/PolkadotNodeClient.js:34-45`;
spike `relayURL ws://127.0.0.1:9944`). The send:
`api.tx.midnight.sendMnTransaction(u8aToHex(serializedTransaction))`
(:81-83) — the ledger-v8 tagged serialization of
`Transaction<SignatureEnabled, Proof, Binding>` as a substrate extrinsic.
Inclusion tracked via polkadot.js status events (:110-160).

**A hand-built tx can use the same path with zero protocol
reverse-engineering** — bytes are `tx.serialize()`; transport is standard
substrate (port 9944 also serves HTTP JSON-RPC;
`author_submitExtrinsic`/`author_submitAndWatchExtrinsic` work). Indexer
(8088) is read/watch only; proof server (6300) prove only. Three
endpoints total.

## Q5 — SRS params role

- Family `bls_midnight_2p0…2p25`, fetched from `https://srs.midnight.network/`
  (override `MIDNIGHT_PARAM_SOURCE`) by MidnightDataProvider
  (base-crypto/src/data_provider.rs:69,82-207,343-347).
- **Server-side proving:** proof server holds PUBLIC_PARAMS and fetches k
  itself (endpoints.rs:50-51,85). No SRS bytes cross the wire.
- **Client-side verification:** self-contained via `PARAMS_VERIFIER`
  (compiled-in `bls_midnight_2p14`, proofs.rs:120,127) — good through
  k=14, zero files.
- **Route A used them for proving:** `bls_midnight_2p13` (1,573,252 B,
  sha256 `d3324910…`, `build/midnight-srs-params/`, gitignored) via
  `CABOL_MIDNIGHT_SRS_PARAMS` (adapter lib.rs:734-743,881-900);
  verification used embedded static params (:910-925).

## Q6 — VERDICT: components for a compactc-free submission pipeline

| # | Component | Status | Size |
|---|---|---|---|
| 1 | Circuit executor producing ContractCallPrototype payload | **New work** | **Large** — the real compact-runtime replacement; primitives all public; dominant cost of the programme |
| 2 | Preimage builder incl. tx-context binding | **Partially exists** | **Small** if ledger-v8 WASM `Transaction.prove` stays in the loop (binding internal); **Medium** if native (replicate construct_proof + binding_input; Route A implements the context-free subset at production quality) |
| 3 | Proof client | **Exists (two routes)** | Route A in-process (IR-2.1-capable, commit-only — generalize = small/medium). Route B HTTP (wire format byte-pinned; JS client exists). **Blocker for Route B with current artifacts: proof-server 8.0.3/8.1.0 does not accept IR 2.1** — emit IR 2.0, or target ≥8.2, or use Route A |
| 4 | Tx assembler | **Exists as dependency** | **Small** — ledger-v8 8.1.2 exposes everything; no compactc linkage |
| 5 | Signer/balancer | **Exists as dependency** | **Small** — wallet-sdk facade/unshielded/dust/hd, devnet-proven |
| 6 | Submitter | **Exists; trivial to reimplement** | **Small** — `midnight.sendMnTransaction(tx.serialize())` over WS 9944, or raw JSON-RPC |
| 7 | Verifier-key deployment assets | **Exists** | zkir tool emits per-circuit keys; embedding is a setter call |

**Net:** protocol side is in good shape — assembly, signing, balancing,
submission reusable off-the-shelf; tx-context binding free if ledger-v8
WASM stays in the loop. The two genuine work items: (a) the **contract
executor** (large), and (b) the **IR version decision**: emit IR 2.0 for
the deployed proof-server line, require ≥8.2 for IR 2.1, or bypass the
server via Route A. The campaign's recorded pin
`ledger-v8-8.0.3-zkir-2.1.0` currently hides this mismatch: zkir 2.1.0's
default output (IR 2.1) is not provable by the 8.0.3 proof server.

**Could not determine locally:** whether the published proof-server:8.0.3
image was built with the `experimental` (zkir-v3) feature (irrelevant to
IR 2.1); whether IR-2.1-circuit proofs are byte-compatible with
8.0.3-era on-chain verification (moot given IR can't be served by 8.0.3 —
but keys produced by the b355195 zkir tool for a minor-0 circuit should be
checked against an 8.0.3 node before relying on them on-chain); exact
segment-id assignment policy inside `fromPartsRandomized` (WASM-internal).
