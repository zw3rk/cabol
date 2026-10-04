I have complete evidence for all four questions. Here is the report.

---

# Soundness of map reads in midnight-ledger @ b3551952

**Headline finding:** this architecture does **not** use Merkle membership proofs for contract ledger maps at all. The strings `membershipProof` / `selectedValueMembershipBinding` appear **nowhere** in this tree (grep over all ~1178 files: zero hits). Soundness is achieved by **deterministic on-chain re-execution of the transaction's VM "transcript program" against the actual ledger state**, with every read pinned by a `popeq` equality assertion, and the ZK proof binding the exact op sequence (including claimed values) as public inputs.

## Q1 — The `Member` state op

- Defined: `onchain-vm/src/ops.rs:160` (`Member,`), opcode byte `0x18` (`ops.rs:437`), macro `op!(member)` at `ops.rs:238`. Spec: `spec/onchain-runtime.md:138` — "`member` | `18` | `-{'a, 'b} +{c}` | sets `[c] := has_key(b, a)`".
- Executed: `onchain-vm/src/vm.rs:671-698`. It pops a key cell and a map `StateValue` off the stack and pushes `map.contains_key(&key)` as a boolean cell — a **pure local data-structure lookup on whatever map value the program already holds**; type error "attempted to check membership, only map is supported" otherwise. It emits no event and no envelope field.
- Who invokes it: it is an opcode inside compiled contract programs, e.g. the vendored fragment `kernel_mint!` at `onchain-runtime/vendored/program_fragments.rs:70-91` (line 78: `Op::Member`). On-chain it runs via `LedgerState::apply_actions` (`ledger/src/semantics.rs:1397`) → `QueryContext::run_transcript` (`onchain-runtime/src/context.rs:990-1000`) → `query` → `run_program` (`onchain-vm/src/vm.rs:250`). Off-chain the same program runs in `ResultModeGather` to build the transcript.

## Q2 — Does the chain check membership independently? Yes — by re-execution, not proof-checking

1. The verifier fetches the **actual on-chain contract state** from its own ledger: `ledger/src/semantics.rs:1382-1383` — `res.index(call.address)` then `QueryContext::new(cstate.data.clone(), call.address)`. That state is pushed as the initial VM stack: `onchain-runtime/src/context.rs:981-987` — `VmValue::new(ValueStrength::Strong, (*self.state.get()).clone())`.
2. Map reads compile to `Dup 0; Idx{path}; Popeq{result}` (e.g. `Cell_read!`, `program_fragments.rs:105-114`; `Counter_read!`, 160-168). During verification `Idx` reads from the **real** map: `onchain-vm/src/vm.rs:203-212` — `map.get(key)...unwrap_or(StateValue::Null)`.
3. `Popeq` then enforces the prover's claimed value (baked into the tx) equals the actual value: `vm.rs:585-596` → `ResultModeVerify::process_read` at `onchain-vm/src/result_mode.rs:47-59`:
   ```rust
   if expected != actual {
       Err(OnchainProgramError::ReadMismatch { expected, actual })
   }
   ```
   Spec confirms the two modes: `spec/onchain-runtime.md:87-89` — "In verifying mode, `popeq[c]` arguments are enforced for equality, while in evaluating mode, the results here are gathered instead."
4. Declared effects must equal recomputed effects: `semantics.rs:1401-1406` (`EffectsMismatch`).
5. The ZK proof is verified against public inputs that **include the transcript program itself**: `ledger/src/verify.rs:1844-1850` calls `P::proof_verify(op, &self.proof, self.public_inputs(...), ...)`; `public_inputs` at `verify.rs:1868-1882` serializes every op of both transcripts via `op.field_repr` — `Popeq` contributes its claimed value (`onchain-vm/src/ops.rs:415-418`), `Idx` its key path (`ops.rs:442-459`). Plus `binding_input` (address, entry point, gas, effects, program length, parent binding commitment; `verify.rs:1884-1926`) and `communication_commitment`. Actual PLONK verify: `ledger/src/structure.rs:461-468` with the VK fetched from the on-chain contract operation (`verify.rs:104-119`).

So the chain never trusts envelope fields: it recomputes every read from its own state and rejects on any mismatch, and the proof cryptographically pins which reads were claimed.

## Q3 — Empty/unbound membership fields → reject

The code path that decides is `onchain-vm/src/result_mode.rs:51-56` (quoted above) → error type `onchain-vm/src/error.rs:41` (`ReadMismatch`) → `TranscriptRejected` → `TransactionInvalid::Transcript` via `From` at `ledger/src/error.rs:335-338`. A claim of "key absent" is equally checked: `Idx` returns `Null` only if the real map lacks the key; claiming `Null` for an existing key mismatches and rejects. For the guaranteed segment this invalidates the whole transaction (`semantics.rs:1397-1400`, `?` propagation); for a fallible segment the segment fails and reverts to its checkpoint (`PartialSuccess`, `semantics.rs:147-190`).

If the prover omitted the read ops entirely, the transcript program changes → the public inputs change → proof verification fails, unless the circuit is genuinely satisfiable for that reduced program. The circuit consumes claimed read values in order through the ZKIR `PublicInput` instruction ("Retrieves a public input from the public transcript outputs", `zkir/src/ir.rs:426-434`), fed from the `Popeq` results at proof-preimage construction (`ledger/src/construct.rs:549-554`, `public_transcript_outputs`). One honest caveat: the constraint that a given contract's circuit *requires* a given read to appear in the transcript is generated by the **compact compiler**, which is not in this repo — the ZKIR here only defines the mechanism.

## Q4 — Where the map root enters

- **Contract data maps: no map root enters the proof at all.** There is no per-map Merkle root in transcripts, public inputs, or verification. The "commitment to reads" is the transcript program itself embedded in the public inputs (Q2.5). The containing commitment is the whole-ledger arena hash: `LedgerState::state_hash()` at `ledger/src/structure.rs:3074-3076`; contract state layout at `onchain-state/src/state.rs:728-757`. Block-level commitment to that hash lives in midnight-node (outside this tree).
- The VM `Root` op (`vm.rs:562-578`) exists only for `StateValue::BoundedMerkleTree` (an append-only tree contracts may hold), exposing its root as a cell — again computed locally over the on-chain value.
- Contrast — **zswap shielded coins do use the membership-proof pattern**: `Input.merkle_tree_root` (`zswap/src/structure.rs:218`) is bound into the proof statement (`zswap/src/verify.rs:156-189`, via `HistoricMerkleTree_check_root!` + `field_repr`), the ledger independently rejects unknown roots (`zswap/src/ledger.rs:73-78`, `UnknownMerkleRoot`), and the Merkle path is a private in-circuit witness. Dust likewise injects ledger-known roots (`ledger/src/verify.rs:169-195`, `dust_spend_check`).

## Bottom line

**The chain enforces membership via full re-execution of the transcript program against the verifier's own on-chain contract state, with each claimed read value equality-checked at `onchain-vm/src/result_mode.rs:47-59` (`ReadMismatch` → `TransactionInvalid::Transcript` via `ledger/src/semantics.rs:1397` and `ledger/src/error.rs:335-338`), and with the ZK proof binding the exact transcript op sequence — including every claimed read value and key path — as public inputs at `ledger/src/verify.rs:1844-1882`. This is independent of anything the prover attaches; there are no Merkle-membership envelope fields for contract maps in this architecture.** The `membershipProof`-style fields from the question, if they exist, live in off-chain tooling (compact compiler / midnight.js / proof assembly in midnight-node), not in consensus verification. Residual caveat: the wiring that forces a contract's circuit to require its logical reads in the transcript is emitted by the compact compiler (repo `midnightntwrk/compactc` / compiler tooling), which is outside this tree.