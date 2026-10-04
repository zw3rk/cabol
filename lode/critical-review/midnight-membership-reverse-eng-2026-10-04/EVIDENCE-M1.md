# EVIDENCE-M1 — synthesis: the membership-binding premise was phantom

**Date:** 2026-10-04 · **Method:** three independent read-only
explore agents (fresh contexts, identical tree, non-overlapping
questions) over the pinned upstream tree
`implementer/midnight-r4/upstream/ledger/` (midnight-ledger @
`b3551952593f44e82308ca4802bfb849453ea199`, workspace 8.1.0).
Verbatim reports: `EVIDENCE-M1-R1-binding-population.md`,
`EVIDENCE-M1-R2-verifier-enforcement.md`,
`EVIDENCE-M1-R3-entry-points.md` (this dir).
Controller cross-check: the membership field names exist ONLY in
CABOL's own tree (`src/midnight/backend.ml`,
`src/midnight/direct_zkir_boundary.ml`,
`src/midnight/failure_surface_inventory.ml`,
`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md`) — grep-verified 2026-10-04.

## §0. The three agents converge on one finding

**Ledger-owned `Map` reads on Midnight are not proven by membership
proofs at all — not in compactc's pipeline, not anywhere.** There is
no Merkle-membership envelope field, no in-circuit membership
instruction, and no verifier that would check one, because the
architecture uses a different mechanism entirely:

1. Map reads compile to **transcript VM ops** —
   `Dup; Idx{path}; Popeq{claimed}`; `.member()` compiles to the
   `Member` op (`onchain-vm/src/ops.rs:160`, exec
   `onchain-vm/src/vm.rs:671-698`).
2. Off-chain (gather mode) the read executes against local state;
   results enter the public transcript.
3. The ZK circuit consumes read values via ZKIR `PublicInput`
   instructions fed from `public_transcript_outputs`
   (`ledger/src/construct.rs:549-554`).
4. The proof binds the exact transcript op sequence — key paths and
   claimed values — as public inputs
   (`ledger/src/verify.rs:1844-1882`, `ops.rs:415-418,442-459`).
5. On-chain verification **re-executes the transcript against the
   verifier's own ledger state**; `popeq` asserts claimed == actual
   (`onchain-vm/src/result_mode.rs:47-59`; `ReadMismatch` →
   `TransactionInvalid::Transcript` via `ledger/src/error.rs:335-338`).
   Effects must match recomputed effects
   (`ledger/src/semantics.rs:1401-1406`).

**Soundness answer (the spike's alarm question):** the chain
enforces reads by deterministic re-execution, independent of
anything the prover attaches. An empty "membership field" is not a
hole — the field does not exist; a wrong claimed value is rejected
by `ReadMismatch`; omitting read ops changes the public inputs and
fails proof verification. No soundness alarm.

## §1. R1 — the named fields do not exist upstream

Exhaustive case-insensitive grep (all ~1178 files, incl.
git-ignored): `membershipProof`, `membership_proof`,
`selectedValueMembershipBinding`, and all naming variants — **zero
hits**. The ZKIR proof schema is exactly
`ProofPreimage{inputs, private_transcript,
public_transcript_inputs, public_transcript_outputs, binding_input,
communications_commitment, key_location}`
(`transient-crypto/src/proofs.rs:697-729`). The only binding field,
`binding_input`, is a per-transaction call-binding hash
(`ledger/src/verify.rs:1884-1926`), hardcoded `0` at construction
(`ledger/src/construct.rs:556-558`, with the comment "This gets
populated correctly during proving") and injected at prove time
(`ledger/src/prove.rs:355-364`). Real Merkle-path data enters a
preimage in exactly one place: the builtin zswap spend circuit
(`zswap/src/construct.rs:194-214`) — shielded-coin internals, not
contract maps.

## §2. R2 — replay is the check

The verifier fetches the actual on-chain contract state
(`ledger/src/semantics.rs:1382-1383`), pushes it as the VM's initial
stack (`onchain-runtime/src/context.rs:981-987`), and re-runs the
transcript in verify mode; `Idx` reads the real map
(`onchain-vm/src/vm.rs:203-212`) and `popeq` enforces equality
(`result_mode.rs:47-59`). Claimed-absent is equally checked (`Idx`
returns `Null` only if the real map lacks the key). **No map root
enters the proof at any point** — contract data maps have no Merkle
commitment in transcripts, public inputs, or verification (contrast:
zswap shielded coins DO use the Merkle-membership pattern,
`zswap/src/verify.rs:156-189`). Caveat R2 flags honestly: the
convention forcing a circuit to consume exactly its logical reads is
emitted by compactc (not in this tree) — which is why Phase M2
(capturing compactc's exact op layout) remains necessary.

## §3. R3 — no entry point carries membership (none needs to)

Every prove-from-ZKIR entry point inventoried (Rust
`LocalProvingProvider`, `zkir-wasm`/`zkir-v3-wasm` `prove`,
proof-server `/prove` `/check` `/prove-tx`): the sole witness
carrier is `ProofPreimage`; the only mutation hook is the
single-scalar `overwrite_binding_input`. No parameter, flag, or
feature gate can attach map-membership data — **and none is needed
for ledger maps**, because replay-verification handles reads (§2).
compactc's proving flow (reconstructed from in-tree evidence):
compactc → ZKIR + keys; compact-runtime JS executes, gathers
transcripts, builds the preimage via
`proofDataIntoSerializedPreimage`
(`onchain-runtime-wasm/src/primitives.rs:186-235`) /
`construct_proof` (`ledger/src/construct.rs:514-574`); proving via
the JS `ProvingProvider` interface — all public API in the pinned
tree. R3's "B would be a protocol fork" analysis applies only to the
(phantom) official-Merkle-binding design, not to replay-verified
reads.

## §4. Consequence for the CABOL blocker

Our fail-closed gate (`ir_source_ready=false` for lookups;
`membershipProofBound=false` /
`selectedValueMembershipBindingBound=false` hardcoded in
`src/midnight/failure_surface_inventory.ml:556-557`) was built on a
**phantom upstream requirement**: the named fields are
CABOL-internal staging contracts from our own design doc, not
upstream schema. The actual official mechanism — transcript ops +
public-input plumbing + replay — is the same one our **scalar**
reads already use, and scalar reads are proven official on preprod
(bulletin board, `SucceedEntirely`). The real remaining work for
official map reads is therefore emission-side engineering:

1. Emit the transcript ops compactc emits for map reads / member
   checks / inserts (exact op sequence, path encoding, ordering) —
   **M2 captures this from real compactc artifacts.**
2. Feed read values into circuit `PublicInput`s in the exact order
   the preimage's `public_transcript_outputs` expects.
3. Bind dynamic keys: the key must appear as public input so the
   proof ties the circuit's key to the transcript's `Idx` path.
4. Keep the existing duplicate-key boundary policy
   (`MIDNIGHT-INPUT-004`) and fix the two known emission bugs
   (per-generation output wires for unrolled inserts; DATA-valued
   map lowering — already prescribed, held for codex).

None of this invents a private proof contract — it replicates the
official op conventions, which is precisely what the standing rule
(`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479`) requires. **The
stop-gap framing is superseded: this is not a workaround, it is the
official mechanism, gated behind emission work we have not yet
done.** The RE-PLAN's M2 phase proceeds with sharpened objectives
(see RE-PLAN addendum); determination B/C now apply only if M2
reveals a compactc convention our emitter genuinely cannot express
(e.g. a ZKIR instruction we don't emit, or an ordering tied to
compact-runtime internals).

<!-- CORRECTION 2026-10-04 (final dossier review, finding 2): the
     MIDNIGHT_ZKIR_TARGET_DESIGN.md rule cited above at lines 1472-1479 has
     moved to lines 1636-1637; the quoted substance is unchanged. -->
