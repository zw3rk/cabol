# Report: `membershipProof` / `selectedValueMembershipBinding` in midnight-ledger @ b355195

## Headline finding

**The literal fields do not exist anywhere in this pinned tree.** Exhaustive case-insensitive searches over all file types (Rust, TS/JS, `.d.ts`, Markdown, `.compact`, JSON; including git-ignored files) for `membershipProof | membership_proof | MembershipProof`, `selectedValueMembershipBinding | selected_value_membership_binding`, `membership[-_ ]?proof`, `membership[-_ ]?binding`, and `selected[-_ ]?value[-_ ]?membership` return **zero matches**. The only "membership proof" string in the entire tree is a prose comment about deserialization security at `transient-crypto/src/merkle_tree.rs:633`. The ZKIR proof schema in this tree has no membership-proof-shaped field; map-reading circuits carry their Merkle witnesses inside opaque flat vectors (`inputs`, `private_transcript`), not named schema fields. The named fields you describe must live in a schema outside this pin (compactc/compact-runtime artifacts or a different ledger version).

What *does* exist here, and maps onto the question, is (a) the ZKIR proof schema `ProofPreimage` with its `binding_input` field — hardcoded `0` at construction in both the ledger and wasm paths and populated with a real hash only at prove time — and (b) one production site where real Merkle-path data is embedded into a proof preimage (the builtin zswap spend circuit, not contract ZKIR circuits).

## 1. Definition sites

- `transient-crypto/src/proofs.rs:697-729` — **the** ZKIR proof schema, crate `transient-crypto`:
  ```rust
  #[tag = "proof-preimage"]
  pub struct ProofPreimage {
      pub inputs: Vec<Fr>,
      pub private_transcript: Vec<Fr>,
      pub public_transcript_inputs: Vec<Fr>,
      pub public_transcript_outputs: Vec<Fr>,
      pub binding_input: Fr,                        // line 723 — the only "binding" field
      pub communications_commitment: Option<(Fr, Fr)>,
      pub key_location: KeyLocation,
  }
  ```
  No membership/merkle/selected-value field exists.
- `transient-crypto/src/proofs.rs:135` — `pub struct Proof(pub Vec<u8>)` (opaque proof bytes).
- `zkir/src/ir_vm.rs:52-58` and `zkir-v3/src/ir_vm.rs:72-78` — `pub struct Preprocessed { …, binding_input: outer::Scalar, … }` (crates `zkir` / `zkir-v3`, prover-internal witness).
- `zkir/src/ir.rs:39-48` — `pub struct IrSource { version, num_inputs, do_communications_commitment, instructions }` (the IR itself; instruction enum at `zkir/src/ir.rs:204` contains **no** member/merkle instruction — confirmed by zero grep hits for `member|merkle` in `zkir/src` and `zkir-v3/src`).
- Merkle path type (node-side, feeds `inputs`): `transient-crypto/src/merkle_tree.rs:54-58` `pub struct MerklePath<T> { … pub path: Vec<MerklePathEntry> }`; entries at :224-226. In-circuit FAB encoding: `transient-crypto/src/fab.rs:68-107`.

## 2. Serialization sites

- `ProofPreimage` derives `Serializable`/`Storable` (binary, tagged `"proof-preimage"`) at `transient-crypto/src/proofs.rs:697-711` — not serde/JSON, so no camelCase field names exist on the wire.
- Versioned wrapper: `ledger/src/structure.rs:227-275` — `ProofPreimageVersioned::V2(Arc<ProofPreimage>)` with `Serializable`/`Deserializable` impls (crate `ledger`).
- Wire-level deserialize/serialize of preimages: `zkir-wasm/src/lib.rs:145,162` and `zkir-v3-wasm/src/lib.rs:144,163` (`tagged_deserialize::<ProofPreimage>`); `proof-server/src/endpoints.rs:256-260` (`tagged_deserialize` of `(ProofPreimageVersioned, Option<ProvingKeyMaterial>, Option<Fr>)`); `onchain-runtime-wasm/src/primitives.rs:233` (`tagged_serialize(&preimage, …)`).
- No serialization schema anywhere (Rust serde camelCase schemas at `proof-server/src/endpoints.rs:89-128`, `onchain-runtime/src/context.rs:63-101,351-363`, `ledger-wasm/src/conversions.rs:320-344`, `base-crypto/src/fab/encoding.rs:266-638`, nor any `.d.ts`/TS file) contains membership-proof fields.

## 3. Population sites (with caller chains)

### 3a. `binding_input` — populated with real data at prove time (production)

- **Computation**: `ledger/src/verify.rs:1884-1926` — `ContractCall::binding_input(binding_com: Pedersen) -> Fr`: SHA-256 over `"midnight:binding-input[v1]" ‖ address ‖ entry_point ‖ gas ‖ effects ‖ transcript length ‖ binding commitment`, truncated to Fr. This binds the proof to the call and the intent's Pedersen commitment — a transaction-binding hash, **not** a Merkle/value-membership binding.
- **Injection**: `ledger/src/prove.rs:355-364` — `ContractCall<ProofPreimageMarker>::prove`:
  ```rust
  let proof = match &self.proof {
      ProofPreimageVersioned::V2(preimage) => ProofVersioned::V2(
          prover.prove(preimage, Some(intermediate_call.binding_input(binding_commitment))).await?,
      ),
  };
  ```
- **Overwrite sinks**: `zkir/src/lib.rs:62-75` (`LocalProvingProvider::prove`, crate `zkir`), `zkir-wasm/src/lib.rs:140-158` (JS `prove(ser_preimage, provider, overwrite_binding_input)`), `zkir-v3-wasm/src/lib.rs:139-159`, and `proof-server/src/endpoints.rs:284-290` (`inner.binding_input = binding_input;`).
- **In-circuit consumption**: `zkir/src/ir_vm.rs:229` (`let mut pis = vec![preimage.binding_input];`), :508, :537, :546, :590 (binding input is public input #0); v3 mirror: `zkir-v3/src/ir_vm.rs:76,236,709,747,757,825`.
- **Caller chain to public API**: JS `Transaction.prove(provider, costModel)` — `ledger-wasm/src/tx.rs:347` (wraps a JS `ProvingProvider{check,prove}`, passes `overwrite_binding_input` as BigInt at :420-431) → `ledger/src/prove.rs:150 Transaction::prove` → `prove_intents` :91 → `Intent::prove` :199 (passes `self.binding_commitment`) → `ContractAction::prove` :233 → `ContractCall::prove` :251 → prover overwrite above.

### 3b. Real Merkle-path data into a proof preimage (production, zswap builtin only)

- `zswap/src/construct.rs:194-214` — `Input::new_from_secret_key` (crate `zswap`):
  ```rust
  let Commitment(hash) = CoinInfo::from(coin).commitment(&sk.clone().into());
  let mut inputs = Vec::new();
  sk.field_repr(&mut inputs);
  tree.path_for_leaf(coin.mt_index, ((), hash))
      .map_err(OfferCreationFailed::InvalidIndex)?
      .field_repr(&mut inputs);
  …
  let proof_preimage = ProofPreimage { inputs, …, binding_input: 0.into(),
      key_location: KeyLocation(Cow::Borrowed("midnight/zswap/spend")), … };
  ```
  The Merkle path is computed by `MerkleTree::path_for_leaf` (`transient-crypto/src/merkle_tree.rs:1282-1306`) from the **local wallet's coin commitment tree** and flattened into `inputs`. There is no named `membershipProof` field.
- **Caller chain**: JS `ZswapLocalState.spend(secretKeys, coin, segment)` — `ledger-wasm/src/zswap_state.rs:366-376` → `zswap/src/local.rs:240-247 State::spend` → `local.rs:250-270 spend_from_tree` → `Input::new_from_secret_key` above. Contract-owned coins: `zswap/src/construct.rs:87-101 Input::new_contract_owned` → same function (called from `zswap/src/construct.rs:402` and ledger tests `micro-dao.rs:343`, `token_vault_shielded.rs:287`).

## 4. Empty / hardcoded sites

Production construction sites all hardcode `binding_input = 0` (to be overwritten per §3a):

- `ledger/src/construct.rs:556-571` — `ProofPreimage::construct_proof` (crate `ledger`), with the telling comment: *"This gets populated correctly during proving, ensuring it correctly uses the updated transcripts and costs."* `let binding_input = 0u8.into();` Reached from JS `ContractCallPrototype.intoCall` — `ledger-wasm/src/contract.rs:113-126` — and internally from `ledger/src/construct.rs:610`.
- `onchain-runtime-wasm/src/primitives.rs:216-231` — wasm export `proofDataIntoSerializedPreimage` builds a `ProofPreimage` from JS proof-data with `binding_input: 0.into()` (crate `onchain-runtime-wasm`; this is the zkir-native wasm proving path's preimage assembler).
- `zswap/src/construct.rs:211` — zswap spend preimage `binding_input: 0.into()`.
- `ledger/src/dust.rs:1798` — dust spend preimage `binding_input: Default::default()`.

Test/mock-only paths (not production):

- `ledger/src/prove.rs:378-418` — `MockProver`: fabricates `0xdeadc0de` proof bytes for builtin keys; ignores `_overwrite_binding_input`.
- `transient-crypto/src/mock_verify.rs:244-252` and :358-366 — mock provider; test preimage `binding_input: 42.into()`.
- `zkir/tests/proofs.rs:96,133,183,232,280,327,384,440` and `zkir-v3/tests/proofs.rs:72,112,167,224,274,341` — test preimages with `binding_input: 0/42.into()`.
- `proof-server/tests/integration_tests.rs:205-220,858-861` — test preimage + `binding_input: None` request.

Node-side map membership (for contrast — not a proof field): `onchain-vm/src/ops.rs:160` defines `Op::Member`; execution at `onchain-vm/src/vm.rs:671-698` checks `map.contains_key(&key)` directly against `StateValue::Map` ("attempted to check membership, only map is supported", :689). This is the transcript-level re-execution of a `Map.member` read; no Merkle proof is involved at this layer.

## 5. Bottom line

**No definition, serialization, or population site for `membershipProof` or `selectedValueMembershipBinding` exists anywhere in this pinned tree — under any naming variant, in production or test code.** In this version of midnight-ledger the ZKIR proof schema (`ProofPreimage`, `transient-crypto/src/proofs.rs:713`) has exactly one binding field, `binding_input`, which is a transaction/call-binding hash: it is hardcoded `0` at construction in both the full ledger pipeline (`ledger/src/construct.rs:558`) and the zkir-native wasm pipeline (`onchain-runtime-wasm/src/primitives.rs:218`), and is populated with real data at prove time by `ContractCall::binding_input` (`ledger/src/verify.rs:1884`), injected at `ledger/src/prove.rs:360`, reached via JS `Transaction.prove` (`ledger-wasm/src/tx.rs:347`). The only place genuine Merkle-proof data enters a proof preimage is `zswap/src/construct.rs:197-199` (builtin `midnight/zswap/spend` circuit, path from the wallet's local tree via `path_for_leaf`), flattened anonymously into the `inputs` vector — for contract ZKIR circuits, any map-membership witness must likewise travel inside the opaque `inputs`/`private_transcript` vectors, since no named membership-proof field exists in this tree's schema.