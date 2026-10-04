# ANALYSIS — how compactc binds map membership/reads, layer by layer (Phase 3)

**Inputs:** EVIDENCE-M1.md (mechanism), EVIDENCE-M2.md (artifacts), the
pinned upstream tree, our direct-route sources (read-only). Written by the
controller (GLM-5.3) from controller-validated evidence [C] and
workflow-verified artifacts [W]. Every claim cites EVIDENCE-M2 §, scratch
artifact path, or upstream file:line.

## 1. The complete data flow of a compactc map read

```
Compact source (m.lookup(k) / m.member(k) / m.insert(k,v))
  └─ compactc 0.31.1 compiles per-circuit:
       • zkir/<circuit>.zkir      — ZKIR IR 2.0 JSON (public-input wiring)
       • zkir/<circuit>.bzkir     — binary IR (WrappedIr)
       • keys/<circuit>.{prover,verifier}
       • contract/index.js        — gather functions = transcript VM programs
                                    (queryLedgerState(context, proofData, ops))
  └─ at call time (off-chain, wallet/dapp side):
       compact-runtime executes the gather function against local contract
       state in GATHER mode; every ledger touch is recorded as an op into
       proofData.publicTranscript; reads return values; writes mutate state.
       (EVIDENCE-M2 §0.3: put/get reproduce this; ops verbatim in §0.2.)
  └─ ledger-v8 proofDataIntoSerializedPreimage(input, output,
       publicTranscript, privateTranscriptOutputs, key_location)
       → ProofPreimage{inputs, private_transcript,
                       public_transcript_inputs = field_repr of every op,
                       public_transcript_outputs = popeq result field_reprs,
                       binding_input, communications_commitment, key_location}
       (upstream: ledger/src/construct.rs:540-560; schema
        transient-crypto/src/proofs.rs:697-729) [C: §0.3/§0.6]
  └─ proof-server /check (IR witness-gen against preimage) and /prove
       (4.5 KB-class versioned proof) — EVIDENCE-M2 §0.4 [C]
  └─ ON-CHAIN: the tx carries the proof + the transcript programs. The
       verifier pushes the ACTUAL contract state as the VM stack
       (ledger/src/semantics.rs:1382-1383 → onchain-runtime/src/context.rs:981-987),
       re-executes the transcript in ResultModeVerify:
       Idx reads the real map (onchain-vm/src/vm.rs:203-212),
       popeq enforces claimed == actual (result_mode.rs:47-59),
       Member recomputes contains_key (vm.rs:671-698),
       effects must match (semantics.rs:1401-1406).
       The proof itself is bound to the transcript op sequence via
       public_inputs() (verify.rs:1844-1882: field_repr of every op).
```

**Where the "binding" lives:** in the public transcript itself — key paths
(`Idx.path` values, incl. the disclosed map key) and claimed results
(`Popeq.result`) are public inputs of the proof, and the chain re-executes
exactly those ops against its own state. There is no membership witness, no
map root, no Merkle path anywhere in the compactc pipeline (EVIDENCE-M2
§0.6 dissection; M1 §1–2).

## 2. The exact conventions (the emission spec inputs)

### 2.1 Gather-op programs (from contract/index.js) [C §0.2; systematized W §1]

| operation | op sequence (compactc 0.31.1, Compact 0.23) |
|---|---|
| scalar ledger read (C0) | `Dup{0}; Idx{cached:false,pushPath:false,path:[Value(fieldIdx)]}; Popeq{cached:false,result:claimed}` |
| map read, present key (C1 read) | `Dup{0}; Idx{cached:false,pushPath:false,path:[Value(fieldIdx)]}; Idx{cached:false,pushPath:false,path:[Value(key)]}; Popeq{cached:false,result:claimed}` |
| map read, absent key (C3) | **gather ABORTS client-side** — `CompactError: expected a cell, received null` (onchain-runtime 0.16.0); there is no default-value claim, no transcript, no proof. `StateMap` cannot even represent a null-valued entry (insert of Null rejects). This is why the official examples member-guard before lookup. An emitter must lower possibly-absent reads as member-guarded reads (Run A s5/s6 + probes [W]) |
| `.member(k)` guard (C2) | `Dup{0}; Idx{cached:false,pushPath:false,path:[Value(fieldIdx)]}; Push{storage:false,Cell(key)}; Member; Popeq{cached:true,result:claimedBool}` |
| map insert (C1 insert / C2 tail) | `Idx{cached:false,pushPath:true,path:[Value(fieldIdx)]}; Push{storage:false,Cell(key)}; Push{storage:true,Cell(value)}; Ins{cached:false,n:1}; Ins{cached:true,n:1}` |
| constructor map init | `Push{storage:false,Cell(fieldIdx)}; Push{storage:true,newMap(empty)}; Ins{cached:false,n:1}` (per map field; state array built like scalars) |

Key details an emitter must replicate: the KEY of a read goes in the `Idx`
path as a `Value` (not a stack key) — because `disclose(k)` fixes it at
gather time; `Member` takes the key as a pushed cell instead; insert writes
back through a cached `Ins` into the state array; reads claim through
UNCACHED popeq, member booleans through CACHED popeq. (C1-vs-C0/C2-vs-C0
IR diffs [W §1] isolate the circuit-side counterparts.)

### 2.2 field_repr opcode table (what public_transcript_inputs encodes)

upstream `onchain-vm/src/ops.rs` FieldRepr impl (read verbatim 2026-10-04):
`Popeq` = 0x0c/0x0d(cached)+result; `Push` = 0x10/0x11(storage)+value;
`Member` = 0x18; `Dup n` = 0x30|n; `Idx` = (0x50|0x60cached|0x70pushPath|
0x80both)|(len-1), then each path entry (Key::Value → its AlignedValue
fields; Key::Stack → nothing extra); `Ins` = 0x90|n / 0xa0|n(cached);
`Ckpt` = 0xff. Claimed values ride `Popeq.result.field_repr` into BOTH
public_transcript_inputs (op encoding) and public_transcript_outputs
(result-only, construct.rs:549-554).

### 2.3 Circuit-side wiring (ZKIR IR)

compactc's map-read circuit (smoke `get.zkir` [C §0]): 29 instructions —
14×declare_pub_input, 7×load_imm, 4×pi_skip, 2×constrain_bits, 1×
public_input, 1×output; version {2,0}, num_inputs 2, cc true. The read
value + key enter as public inputs consumed in transcript order (Run A
ir-diff files quantify per C0/C1/C2/C3 [W §1]).

## 3. What CABOL's direct route can emit today vs what needs new code

Today (verified read-only in src/):
- **Emitted & official:** scalar circuits end-to-end — IR 2.0/2.1 texts,
  keys via zkir CLI, bzkir via zkir-v2, /check+/prove acceptance
  (ir20-compat EVIDENCE; bulletin board proven on preprod). The emitter has
  a transcript-binding model switch (`direct_zkir_emit.ml:4135-4141`
  "Lane S": ledger reads bind via PublicInput ops, per-op query programs,
  num_inputs = input leg only — proof-server 8.0.3 binding rules).
- **The map gap, precisely:**
  1. **Exec/IR layer cannot type maps** — golden map circuit status
     `unavailable: exec-ir-cells-unavailable: unknown-compact-type:
     Map<Bytes<32>, Uint<64>>` (`test/golden/midnight/map_insert_abi/
     contract.midnight-exec.json.golden` circuits[0]). The compact-managed
     golden `.bzkir` there is a compactc artifact, not our emission.
  2. **No map op vocabulary at the transcript layer** — the proof adapter
     (`src/midnight_audit/proof_adapter/src/lib.rs:850-852`) builds
     ProofPreimage with empty/private-only transcripts; it has no
     Dup/Idx/Popeq/Member/Ins construction. Our golden replay bundle for
     maps is malformed-only (`replay.malformed.json`).
  3. **Fail-closed gates built on the phantom premise** —
     `failure_surface_inventory.ml:556-557` hardcodes
     `membershipProofBound=false` / `selectedValueMembershipBindingBound=false`
     for fields that do not exist upstream (M1 §4). Map lookups are gated
     `ir_source_ready=false`.
- **EmitTABLE with new emission code only (A′ scope):** everything in §2 —
  the op programs are data (op lists), the field-reprs are a fixed encoding
  table, the IR-side public-input wiring follows the same declare_pub_input
  /public_input/pi_skip machinery the emitter already has (Lane S), and the
  preimage gains a transcript-op builder. No upstream change is needed:
  every API used is public deployed-line API (compact-runtime, ledger-v8,
  zkir CLI/npm, proof-server endpoints).
- **Lives only upstream:** nothing in the M2 evidence. The only upstream
  coupling is version-pinning (see DETERMINATION breakage matrix).

## 4. Soundness verdict (chain-enforced or not?)

**Chain-enforced, dynamically confirmed.** A fully-consistent lying preimage
(popeq claims 43, output 43, actual 42) is ACCEPTED by /check and /prove
(HTTP 200, 2940-byte proof) — the proof-server cannot see ledger state
(EVIDENCE-M2 §0.5). The same claimed read fails verify-mode replay against
the true state with `mismatch between expected (<[2a]: b8>) and actual
(<[2b]: b8>) read` (§0.3), which is the on-chain ResultModeVerify path
(`result_mode.rs:47-59` → `TransactionInvalid::Transcript`,
`ledger/src/error.rs:335-338`). Internally-inconsistent preimages are
additionally rejected by /check//prove themselves (400 bad input, §0.5).
**A member-guard LIE (claimed member=true on an absent key) is CONFIRMED
rejected by both /check and /prove (400, Run A s3, EVIDENCE-M2 §1)** — the
IR's `cond_select`+`assert` re-checks the member boolean in-circuit, so
asserted member claims get an extra off-chain guard; unasserted returned
reads rely solely on chain replay, exactly as scalar reads already do
officially.

**No soundness alarm was triggered at any point of M2.** The stop-gap
question is moot in the best way: replicating these conventions IS the
official mechanism (EVIDENCE-M1 §4), so A′ work is not a private encoding
but the opposite — see DETERMINATION.md.
