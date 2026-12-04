# Survey: ZKIR proving entry points vs. map-membership witness data

Tree: `implementer/midnight-r4/upstream/ledger/` (midnightntwrk/midnight-ledger @ b355195, workspace version **8.1.0**, all crates edition 2024).

First, a framing fact that shapes the whole answer: **the strings `membershipProof`, `membership_proof`, `selectedValueMembershipBinding`, `selected_value_membership` do not appear anywhere in this tree** (grep over all 1178 files, 0 hits). They exist only in cabol's own `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md` — they are CABOL-internal staging contracts, not upstream API fields. Upstream has no "membership slot" that anything hardcodes empty; the concept is absent at this protocol generation.

## 1. Entry-point inventory (prove-from-ZKIR API surface)

**Native Rust (core):**
- `ProofPreimage::prove<Z: Zkir>(&self, rng, params, resolver) -> (Proof, pi_skips)` — `transient-crypto/src/proofs.rs:742`; `check(&self, ir)` at `:736`. This is the single choke point every route funnels into.
- `trait Zkir` — `transient-crypto/src/proofs.rs:152`: `check(&self, &ProofPreimage)` (`:170`), `async prove(&self, rng, params, pk: ProverKey<Self>, preimage: &ProofPreimage)` (`:173`). Implemented by `zkir::IrSource` (`zkir/src/ir.rs:110-139`) and `zkir_v3::IrSource`.
- `trait ProvingProvider` — `transient-crypto/src/proofs.rs:682`: `check(preimage)`, `prove(self, preimage, overwrite_binding_input: Option<Fr>)`, `split()`.
- `zkir::LocalProvingProvider { rng, resolver, params }` implements it — `zkir/src/lib.rs:31-83` (`prove` at `:62`). This is the local in-process prover.
- CLIs `zkir` / `zkir-v3` (`zkir/src/main.rs:42`, `zkir-v3/src/main.rs:42`): only `Compile` / `CompileMany` / `MockCompile` / `MockCompileMany` — **key generation only, no prove subcommand**.

**WASM/JS (`@midnight/zkir-v2` 2.1.0, `@midnight/zkir-v3` 3.0.0-rc.1):**
- `prove(ser_preimage: Uint8Array, provider: JsValue, overwrite_binding_input: Option<BigInt>)` — `zkir-wasm/src/lib.rs:139`, `zkir-v3-wasm/src/lib.rs:139`.
- `check(ser_preimage, provider)` — `zkir-wasm/src/lib.rs:161`, `zkir-v3-wasm/src/lib.rs:162`.
- `WrappedProvingProvider::{check, prove}` + `provingProvider()` factory — `zkir-v3-wasm/src/lib.rs:187-219` (v2 identical at `:183-216`). The `provider` JS object only supplies *key material* (`lookupKey` → `{proverKey, verifierKey, ir}`), never witness data.

**Transaction-level (what JS clients actually call):**
- `Transaction::prove(provider, cost_model)` — `ledger/src/prove.rs:150` (and `:199`), driven from JS via `ledger-wasm/src/tx.rs:410-453`, which wraps a JS `ProvingProvider` object whose contract is `prove(preimage, keyLocation, overwriteBindingInput)`.
- Payload builders for the HTTP server: `createProvingPayload(preimage, overwrite_binding_input, key_material)` — `ledger-wasm/src/lib.rs:239`; `createCheckPayload` — `:278`.
- Preimage construction from VM output: `ProofPreimage::construct_proof` — `ledger/src/construct.rs:514-574` (note `:556-558`: `binding_input` zeroed, "populated correctly during proving"); JS mirror `proofDataIntoSerializedPreimage` — `onchain-runtime-wasm/src/primitives.rs:186-235` (hardcodes `binding_input: 0.into()` at `:218`).

**HTTP proof-server (version 8.1.0):**
- `POST /prove` — `proof-server/src/endpoints.rs:245`; body = tagged `(ProofPreimageVersioned, Option<ProvingKeyMaterial>, Option<Fr>)`; the `Option<Fr>` overwrites `binding_input` (`:286-290`).
- `POST /check` — `:172`. `POST /prove-tx` — `:328` (internally deprecated, "Use /prove instead", `:367-368`; uses `LocalProvingProvider`). `/k` — `:155`.
- ZKIR v3 support is behind cargo feature **`experimental`** (`proof-server/Cargo.toml:10`, `proof-server/src/versioned_ir.rs:26-98`); default build is v2-only.

## 2. Can any of them carry membership data?

**No — structurally, not via any parameter/flag/feature.** Evidence:

- The only witness/statement carrier across *every* entry point is `ProofPreimage` (`transient-crypto/src/proofs.rs:713-729`). Its complete field list: `inputs`, `private_transcript`, `public_transcript_inputs`, `public_transcript_outputs`, `binding_input`, `communications_commitment`, `key_location`. **There is no map-root / Merkle-path / membership field, and no feature-gated variant** (the only `cfg(feature)` on proving is `mock-verify`, `transient-crypto/src/proofs.rs:610`, and test-only `mock_verify.rs`).
- The only post-construction mutation hook anywhere is `overwrite_binding_input: Option<Fr>` — a single scalar (zkir/src/lib.rs:62-70, zkir-v3-wasm/src/lib.rs:145-147, proof-server/src/endpoints.rs:286-290). This is the "transaction binding" hash input, not a membership binding.
- Neither IR has a membership opcode. ZKIR v2 `Instruction` (`zkir/src/ir.rs:204-444`): Assert, CondSelect, ConstrainBits/Eq/ToBoolean, Copy, DeclarePubInput, PiSkip, EcAdd/EcMul/EcMulGenerator, HashToCurve, LoadImm, DivModPowerOfTwo, ReconstituteField, Output, TransientHash, PersistentHash, TestEq, Add/Mul/Neg/Not/LessThan, PublicInput, PrivateInput. ZKIR v3 (`zkir-v3/src/ir.rs:314-…`) adds Encode/Impact/Keccak256/Bytes32 helpers — still nothing map-shaped. `PrivateInput` (`zkir/src/ir.rs:439`) reads the next Fr from `private_transcript` — that is the *generic* private-witness channel.
- Crucially, **ledger-owned `Map` reads are not proven in-circuit at all in this protocol generation.** The VM executes `Op::Member`/reads against live state (`onchain-vm/src/vm.rs:671-698`, error "attempted to check membership, only map is supported" at `:689`), records them in the public transcript, and the ledger *replays* the transcript against real state at verify time (`ResultModeVerify::process_read` compares expected vs. actual read, `onchain-vm/src/result_mode.rs:47-58`). No Merkle root, no path, no proof — replay *is* the check. So there is nothing to populate even in principle.
- What *is* supported is **contract-owned authenticated structures with in-circuit verification**: `ledger/tests/simple-merkle-tree.compact:18-28` — `ledger tree: HistoricMerkleTree<10, Uint<32>>`, `witness find(...): MerkleTreePath<10, Uint<32>>`, `assert(tree.checkRoot(disclose(merkleTreePathRoot<10,...>(find(something)))))`. Here the Merkle path is ordinary private witness data (rides `private_transcript`), and path-to-root hashing is compiled into the circuit itself (TransientHash chain + Assert). The node-side sparse Merkle tree lives in `transient-crypto/src/merkle_tree.rs` (incl. the membership-verification caution at `:633`); its in-circuit counterpart is pure ZKIR. The `zkir-mt` demo crate is *multi-threading*, not Merkle (`wasm-proving-demos/zkir-mt/src/lib.rs` just re-exports `zkir` + rayon).

## 3. compactc's route

compactc is **not in this tree**: `flake.nix:22-23` has it commented out (`# url = "github:midnightntwrk/compactc"`); `transient-crypto/src/proofs.rs:16` references it as the external `input-output-hk/compactc` repo. From in-tree evidence, the compact toolchain's proving flow is:

1. compactc compiles `.compact` → ZKIR + keys (the `zkir-precompiles/*.zkir` files are these artifacts; `zkir compile` does keygen).
2. The JS compact-runtime executes the circuit in JS, gathers transcripts, and builds the preimage via `proofDataIntoSerializedPreimage` (`onchain-runtime-wasm/src/primitives.rs:186`) / `construct_proof` (`ledger/src/construct.rs:514`).
3. Proving goes through the JS `ProvingProvider` interface (`prove(preimage, keyLocation, overwriteBindingInput)`, `ledger-wasm/src/tx.rs:410-453`) — concretely either in-browser `@midnight/zkir-v2` `prove`, or a proof-server client posting to `/prove` (payload via `createProvingPayload`, `ledger-wasm/src/lib.rs:239`; integration test example `proof-server/tests/integration_tests.rs:858-861`).

All of those entry points exist in the pinned tree's public API. For a map-reading contract, compactc's answer is exactly the `simple-merkle-tree` pattern: **membership is expressed in the circuit, the path arrives as witness output — no membership-aware prover API is used, because none exists.**

## 4. Versions / roadmap hints

Workspace 8.1.0; `midnight-zkir` 2.1.0, `midnight-zkir-v3` 3.0.0-rc.1, `@midnight/zkir-v2` 2.1.0, `@midnight/zkir-v3` 3.0.0-rc.1, `midnight-transient-crypto` 2.0.0, `midnight-onchain-runtime` 3.1.0, `midnight-zswap` 8.1.0; proof-server `experimental` feature = zkir-v3. `CHANGELOG_zkir.md` Unreleased mentions only IR 2.1 optimizations and JubjubPoint support; **no changelog, spec (`spec/contracts.md` uses plain `Map<k,v>`), or readme anywhere mentions membership proofs as planned or moved** — the concept simply isn't at this generation.

## Bottom line

**Depends on which "membership" you mean:**

- **Self-managed map** (your contract stores a root as a ledger value; you supply key/value/path and verify in-circuit): **a driving-only change suffices today.** Encode the Merkle path and selected value as Fr elements in `ProofPreimage.private_transcript` (consumed by `PrivateInput` ops) and emit the path-to-root hash chain + `ConstrainEq`/`Assert` against a public-input root in your ZKIR — precisely the upstream `HistoricMerkleTree`/`merkleTreePathRoot` pattern. Every entry point in §1 (Rust `LocalProvingProvider`, `zkir-wasm`/`zkir-v3-wasm` `prove`, proof-server `/prove`) carries this unchanged; no patch, no flag, no feature needed. The supported node-side hash/tree helpers to mirror are `transient-crypto/src/merkle_tree.rs` (`leaf_hash`, `MerklePath`).

- **Ledger-owned `Map` with an "official" map root/path binding** (what the CABOL MZK-K design calls `membershipProof`/`selectedValueMembershipBinding` bound against the *ledger's* map): **no unpatched path exists — the concept does not exist in this tree at any layer.** There is no preimage field to fill (proofs.rs:713 is exhaustive), no ZKIR opcode (ir.rs:204 / zkir-v3 ir.rs:314 are exhaustive), and no verifier that would check such a proof (ledger maps are replay-verified, `onchain-vm/src/result_mode.rs:47`). A minimal upstream patch would be a protocol change anchored at: (a) `transient-crypto/src/proofs.rs:713` — add a membership-witness field to `ProofPreimage` (or pin an encoding of root/path into `public_transcript_inputs`/`private_transcript`); (b) `zkir/src/ir.rs:204` + `zkir/src/ir_vm.rs` (`Preprocessed`) — a membership instruction or witness-block interpretation; (c) `onchain-vm/src/vm.rs:671` (`Member`) and the ledger verify replay — to expose and check a map root. Note that patching only (a) to *attach* data would produce proofs no node accepts, so (c) is unavoidable — i.e., this is not a "small prover-API patch," it's a fork of the transaction-validation protocol.

Practical recommendation for the OCaml driver: treat `membershipProofBound: false` as correct-by-protocol for ledger `Map` at this pin, and implement membership over a CABOL-managed root (in-circuit hash chain via `private_transcript`), which every upstream entry point already supports.