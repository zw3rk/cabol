# EVIDENCE-M2 — compactc 0.31.1 map-op conventions (Phase M2)

**Date:** 2026-10-04 · **Executor:** controller (GLM-5.3) + workflow runs
`dwfrun-1002cc8c` (GLM-5.3-Flash mechanical cells) and `dwfrun-bd122901`
(GLM-5.3 verification). **Scratch:**
`SCRATCH/midnight-membership-re-2026-10-04/` (every artifact sha256'd in
`INVENTORY.sha256` there). **Upstream tree:** pinned
`implementer/midnight-r4/upstream/ledger/` @ `b3551952593f44e82308ca4802bfb849453ea199`.

Evidence status legend: **[C]** controller-verified directly (commands below
re-runnable), **[W]** workflow-captured (artifacts under scratch; verified by
the GLM-5.3 verification run before entering this file). NOTE: this file was
deleted from the dossier at ~13:39 by an off-scope write during the capture
window and reconstructed verbatim from the controller's context at 13:4x —
if the reconstruction hash differs from any earlier copy, the scratch
artifacts are the ground truth, not this file.

## §0. Controller pre-validation — the entire M2 chain, before any workflow cell ran

Purpose: de-risk the workflow briefs; every "known-good command shape" handed
to the Flash cells was first proven by the controller. All artifacts under
`SCRATCH/midnight-membership-re-2026-10-04/smoke/` and `smoke2/`.

### §0.1 compactc compiles minimal map contracts [C]

Command (from `SCRATCH/midnight-membership-re-2026-10-04/smoke/`):

```bash
/Users/angerman/Projects/zw3rk/cabol/build/midnight-tools/compact-0.31.1/compactc \
  smoke.compact out/
```

- `smoke.compact` = `export ledger m: Map<Bytes<32>, Uint<64>>` with
  `put(k,v)` (`m.insert(disclose(k), disclose(v))`) and `get(k)`
  (`return m.lookup(disclose(k))`), empty constructor, language_version 0.23.
  Compiled FIRST TRY, 0.9 s, exit 0 ("Compiling 2 circuits:").
  Emitted tree: `out/contract/index.js{,.map,.d.ts}`, `out/zkir/{put,get}.{zkir,bzkir}`,
  `out/keys/{put,get}.{prover,verifier}`, `out/compiler/contract-info.json`.
- `smoke2/member.compact` = same map with
  `assert(!m.member(disclose(k)), "key exists"); m.insert(...)` — compiled
  first try, exit 0.

**compactc acquisition note (WO M2.1):** no re-acquisition was needed —
`build/midnight-tools/compact-0.31.1/compactc` (+ `compactc.bin`, original
`compactc_v0.31.1_aarch64-darwin.zip`) was already on host per RE-PLAN §1;
`--version` prints `0.31.1` (journaled; see also `contracts/compile-attempts.log`).

### §0.2 The exact gather-op conventions (from the generated `contract/index.js`) [C]

Extracts verbatim from `smoke/out/contract/index.js` (controller-read;
systematized per-circuit by Run A into `analysis/op-tables.{json,md}` [W]):

- **Map read** (`_get_0`, lines 205–223): ops
  `dup{n:0}; idx{cached:false, pushPath:false, path:[{tag:'value', value:<field index 0>}]}; idx{cached:false, pushPath:false, path:[{tag:'value', value:<key k_0, Bytes<32> aligned>}]}; popeq{cached:false, result:undefined}`.
  The KEY is a `value` path element (the disclose makes it a known value at
  gather time), not a stack key.
- **Map insert** (`_put_0`, lines 185–203): ops
  `idx{cached:false, pushPath:true, path:[<field index>]}; push{storage:false, newCell(key)}; push{storage:true, newCell(value)}; ins{cached:false, n:1}; ins{cached:true, n:1}`.
  `pushPath:true` re-pushes the traversed map; the final cached `ins` writes
  the map back into the contract-state array.
- **Member check** (`smoke2`, `_guarded_put_0`): ops
  `dup{n:0}; idx{cached:false, pushPath:false, path:[<field index>]}; push{storage:false, newCell(key)}; 'member'; popeq{cached:true, result:undefined}`.
  `.member()` lowers to the `Member` VM op (the bare `'member'` op in the JS
  op list; Rust side `onchain-vm/src/ops.rs:160`, exec `vm.rs:671-698`:
  pops key+map, pushes `contains_key` boolean). Note the popeq `cached:true`
  (vs `cached:false` for the value read).
- **Initial state** (`initialState`): the map field is created by
  `push{storage:false, newCell(field index)}; push{storage:true, newMap(new StateMap())}; ins{cached:false, n:1}`
  — an empty map inserted into the state array (scalar cells instead push
  `newCell` per field).
- Auto-generated `ledger()` accessors for map fields: `size()` =
  `dup; idx; 'size'; popeq{cached:true}`, `isEmpty()` adds `push 0; 'eq'`
  before the popeq, `member(k)` mirrors the circuit member op sequence.

### §0.3 Official JS pipeline: gather → preimage → bodies, end-to-end [C]

`smoke/gather.mjs` (kept verbatim in scratch; imports
`@midnight-ntwrk/compact-runtime@0.16.0` and `@midnight-ntwrk/ledger-v8@8.1.2`
via the `node_modules` symlink at the campaign scratch root — the exact
runtime version compactc 0.31.1 pins via `checkRuntimeVersion('0.16.0')`).

```text
put result: [] | state after: Array(1) [Map {<[abab...ab]: b32>: <[2a]: b8>}]
get result: 42n (expect 42)
preimage bytes: 151 | check body: 282 | prove body: 148362
replay-vs-correct-state : replay OK
replay-vs-wrong-value-state(k=43) : replay THREW: Error: mismatch between expected (<[2a]: b8>) and actual (<[2b]: b8>) read
replay-vs-absent-key-state(empty map) : replay THREW: Error: expected a cell, received null
```

Mechanics used (all official deployed-line APIs, no patched code):
- Context shape: `{currentQueryContext: new QueryContext(chargedState, dummyContractAddress()), costModel: CostModel.initialCostModel()}` (the `costModel` field is required — discovered empirically).
- State built with `StateValue.newArray().arrayPush(StateValue.newMap(new StateMap()))`; mutations observed at `context.currentQueryContext.state.state` after each gather call.
- Preimage: `ledger-v8 proofDataIntoSerializedPreimage(input, output, publicTranscript, privateTranscriptOutputs, key_location=circuit name)`; bodies: `createCheckPayload(preimage, bzkir)` and `createProvingPayload(preimage, undefined, {proverKey, verifierKey, ir})`.
- Local replay-verify (the on-chain `ResultModeVerify` mechanism, JS binding):
  `QueryContext.runTranscript({gas, effects, program}, CostModel.initialCostModel())` — the two THROWS above are the dynamic confirmation of M1's static finding
  (`onchain-vm/src/result_mode.rs:47-59` ReadMismatch; absent-key ⇒ `Idx`
  returns Null and the cell-claimed popeq errors).

### §0.4 proof-server 8.0.3 live: /check + /prove accept the map-read proof [C]

Container: `docker run -d --rm --name mre-smoke-proof-server -p 6300:6300
midnightntwrk/proof-server:8.0.3` (stopped and removed after the probe; logs
show actix `listening on: 0.0.0.0:6300`; first boot downloads parameters, be
ready to wait ~30 s). Requests from `smoke/`:

```bash
curl -s -X POST http://localhost:6300/check --data-binary @get.check-body \
  -H 'Content-Type: application/octet-stream' -o get.check-resp
# → HTTP 200, 31 bytes: midnight:vec(option(u64)): 10 00 00 00 00
curl -s -X POST http://localhost:6300/prove --data-binary @get.prove-body \
  -H 'Content-Type: application/octet-stream' -o get.prove-resp
# → HTTP 200, 2940 bytes: midnight:proof-versioned:01 ...
```

Official decode of the check response via
`@midnight-ntwrk/ledger-v8 parseCheckResult` → `[undefined, undefined,
undefined, undefined]` (4 instruction slots, none failed).

### §0.5 Enforcement-surface mapping — the two negative controls [C]

1. **Internally-inconsistent lie** (popeq claims 43, circuit output still 42;
   `smoke/doctor.mjs`): **both /check and /prove reject with HTTP 400**
   `bad input` (9 bytes). The proof-server executes the ZKIR against the
   preimage — the IR wires the transcript outputs into the circuit and the
   communications commitment — so a transcript/output mismatch cannot prove.
2. **Fully-consistent lie** (popeq claims 43 AND output 43 while the local
   state really holds 42; `smoke/doctor2.mjs`): **both /check and /prove
   ACCEPT (HTTP 200; proof 2940 bytes)** — the proof-server has no ledger
   state and cannot see the lie. The lie is caught only by verify-mode
   replay: the §0.3 `runTranscript` control throws
   `mismatch between expected (<[2a]: b8>) and actual (<[2b]: b8>) read`
   against the k=42 state. **This is the M1 architecture confirmed
   dynamically: soundness of map reads lives in on-chain re-execution
   (`ReadMismatch`), not in any prover-attached membership data.** No
   soundness alarm: a wrong/absent claimed read does NOT verify against real
   state; there is no membership-binding field to leave empty (M1 §1: the
   ProofPreimage schema is exactly `transient-crypto/src/proofs.rs:697-729`).

### §0.6 Request-body dissection (does /prove carry map root / key / membership path?) [C]

The /prove request body is the tagged tuple
`(ProofPreimageVersioned, Option<ProvingKeyMaterial{prover,verifier,ir}>, None)`
(ir20-compat EVIDENCE task-4 shape, byte-compatible with what
`createProvingPayload` builds). Its preimage fields, from the gather values
that built `get.prove-body`: `inputs` = circuit args (none for `get` beyond
the declared pub-input wiring), `private_transcript` = [] (no witnesses),
`public_transcript_inputs` = field-reprs of the ops — including the `Idx`
key-path values (the key IS in the public transcript, per
`ledger/src/verify.rs` `public_inputs()` which pushes `field_repr` of every
op), `public_transcript_outputs` = the popeq claimed read value,
`binding_input`, `communications_commitment`, `key_location = "get"`.
**No map root, no Merkle path, no membership witness exists anywhere in the
request** — matching M1 (contract data maps carry no Merkle commitment;
contrast zswap shielded coins `zswap/src/construct.rs:194-214`).

## §1. Systematic capture (Run A `dwfrun-1002cc8c`, GLM-5.3-Flash cells, journaled gates) [W]

**Compile evidence:** all four contracts compiled (7 circuits; the
successful compiles are logged verbatim in `contracts/compile-attempts.log`).
C3 needed one fix round (attempt 2 of 3) for a syntax slip — inside budget.
NOTE: the attempt-1 failure text lived in the Run A journal, which the
harness GC'd after the run (see §2 item 7); `compile-attempts.log` holds only
the final successful pass, so the fix round is attested by the journal record
at capture time and the attempt-2 success, not by a retained error transcript
(corrected per `reviews/final-review.md` finding 4).

**Op conventions** (`analysis/op-tables.{json,md}`; 28 gather blocks across
4/7/7/7 queryLedgerState sites, coverage grep-verified by the cell): the
tables confirm §0.2's shapes and add:
- scalar-cell WRITE shape (C0.write): `push{storage:false,key cell}; push{storage:true,value cell}; ins{cached:false,n:1}` — no idx/ins(cached) wrapper (contrast map insert);
- accessor ops `'size'`/`'eq'` with popeq{cached:true} for size/isEmpty;
- `[Symbol.iterator]` emits NO transcript ops (local state read only);
- the assert-negation of `.member()` happens in the JS wrapper, NOT in
  transcript ops (the transcript claims the raw boolean);
- uniform parameters: field index always `Uint<8>` value 0n; dup n:0;
  idx always cached:false; popeq cached:false ⇔ value lookups, cached:true ⇔
  boolean results (member/size/isEmpty).

**C1/C2/C3-vs-C0 diffs** (`analysis/info-diff.md`, `ir-diff-C{1,2,3}-C0.md`,
`ir-inventory.md`; exclusive/surplus instruction multisets with indices):
- ledger section: `"storage": "Map"` with key/value types vs `"storage": "Cell"`;
- C1.read = 29 instr (14 declare_pub_input, 7 load_imm, 4 pi_skip, 2
  constrain_bits, 1 public_input, 1 output), num_inputs 2; C0.read 20 instr
  (9 declare_pub_input, 6 load_imm, 3 pi_skip, 1 public_input, 1 output),
  num_inputs 0 — the map read's extra pub-input wiring covers key + claimed
  value;
- **C1.read and C3.read_absent IRs are byte-identical** (jq-diff empty) —
  the IR does not encode key-presence; presence is gather/runtime semantics;
- C2.guarded_insert: `cond_select` + `assert` occur ONLY here; the member
  boolean enters as `public_input{guard:null}` and feeds the assert — the
  in-circuit guard; C2's insert body is op-for-op C1.insert's body with
  renumbered vars (the guard is a pure preamble);
- **load_imm immediates carry the transcript-op opcode constants** (30=Dup0,
  50=Idx, 70=Idx{pushPath}, 0C/0D=Popeq, 11=Push{storage}, 18=Member,
  91/A1=Ins) matching ANALYSIS §2.2's field_repr table — the circuit binds
  the op program's constant structure; dynamic key/value ride public inputs
  in transcript order (end-to-end consistency proven by /check acceptance).

**Scenario gathers** (`scenarios/s1..s6/`): 6/6 scenarios captured. s1
(c0read 7n + lie), s2 (c1read 42n + c1insert + lie + replay-controls.log:
replay OK vs correct state; THROW `mismatch ... <[2a]: b8> and actual
(<[2b]: b8>)` vs k=43 state; THROW `expected a cell, received null` vs
absent state), s3 (c2guarded + member-lie + member-transcript replay: OK vs
absent, THROW `mismatch ... <[-]: b1> and actual (<[01]: b1)>` vs k2-present;
full-transcript replay needs >1x gasCost, OK at 10x), s4 (verbatim abort
`CompactError: failed assert: key exists`, exit 1, no bodies by design).

**s5/s6 ABSENT-READ SEMANTICS** (`scenarios/s5-s6-ABSENT-SEMANTICS.md` —
four reproductions incl. probes on non-empty maps): **absent-key `lookup`
ABORTS the gather client-side** (`CompactError: expected a cell, received
null` at compact-runtime circuit-context.js:145) — no default value, no
transcript, no proofData; `StateMap.insert` even rejects null values
(`missing field 'value'`), so no state shape yields an absent/null read
transcript. Official examples member-guard before lookup for this reason.
Consequently c3read/c3read2 bodies are **unbuildable by design** and were
dropped from the proof targets (controller ruling on the cell's escalation
`dwfq-1002cc8c-1`).

**Proof-server outcomes** (`proofs/http-log.txt`, responses + decode +
envelope-hexdump + sizes; every call a journaled curl):

| target | /check | /prove |
|---|---|---|
| c0read (scalar control) | 200, 30 B, `[null,null,null]` | 200, 2940 B proof |
| c0read-lie (consistent lie) | 200 | 200, 2940 B |
| c1read (map read present) | 200, 31 B, `[null×4]` | 200, 2940 B |
| c1read-lie (fully-consistent lie) | 200 | 200, 2940 B |
| c1insert (map insert) | 200, 32 B, `[null×5]` | 200, 2940 B |
| c2guarded (member-guard insert, absent) | 200, 37 B, `[null×10]` | 200, 2940 B |
| c2guarded-lie-member (claim member=true, absent) | **400, 9 B `bad input`** | **400, 9 B `bad input`** |

Reading of the table (with §0.5): (a) the official preimage/bodies built
from JS gather transcripts are accepted end-to-end for reads, inserts, and
member-guarded inserts; (b) unasserted read values are NOT checkable
off-chain — a fully-consistent lie proves (200), guarded only by chain
replay; (c) **an asserted member claim IS guarded in-circuit** — the lie
that flips the member boolean trips the IR's `assert` and both endpoints
reject; (d) all accepted proofs are exactly 2940 B `midnight:proof-versioned:`
(k=13 class), honest vs lie byte-size-identical.

**Inventory:** 168 files hashed (`INVENTORY.sha256`). Five "missing"
completeness items are all in abort scenarios (s4/s5 transcript/input-output;
s5 replay-controls) — structurally impossible because the gather aborts
before any transcript exists; the abort logs + ABSENT-SEMANTICS.md are the
intended evidence. zkir-v2 exposes no proof deserializer (only
`Zkir.fromJson/deserialize/getK/serialize`) — deeper dynamic envelope decode
is unavailable on the deployed npm line; the envelope dissection is
therefore hexdump + sizes + the preimage-side dump (§0.6), with the static
schema from M1.

## §2. Verification pass (Run B `dwfrun-bd122901`, GLM-5.3 fresh contexts) [W]

**Verdicts:** controls **verified** (28 checks — gather/doctor scripts re-run
in a sandbox copy under `reviews/controls-rerun/`, both replay THROWS
reproduced verbatim, HTTP log cross-checked byte-for-byte against response
files, non-mutation re-hash clean); claims **verified** (13 checks — every
upstream and our-tree file:line claim in §0/§3 re-read at its cited
location); op-tables and inventory cells reported discrepancies — all
adjudicated by the controller as wording/stale-expectation issues, none
semantic:

1. *s5 transcript.json does not exist* — correct and already the recorded
   finding: the absent-read gather aborts before any transcript exists
   (§1 ABSENT-SEMANTICS). The verifier's brief predated the controller
   ruling (`dwfq-1002cc8c-1`); no artifact defect. The verifier's positive
   restatement is now the emission-spec datum: the only boolean-shaped
   popeq in the pack is the guard-first member popeq{cached:true}
   (s3, `{value:[[]], alignment: b1}`).
2. *op-tables.md "byte-identical" accessor claim* — the accessor's op
   SEQUENCE is identical but not the bytes (binds `key_0` vs circuit `k_0`).
   **Fixed in the artifact** (amended wording pointing at
   `reviews/verify-op-tables.md`; the reviewer independently verified
   whitespace-stripped equality across all 778 fields).
3. *whitespace-collapse claim precision* — 31 fields normalize minor inner
   spacing; content-equality verified. **Meta amended in op-tables.json.**
4. *C2 guard block line-range convention* — ops end at 169, line 170 is the
   wrapper assert; cosmetic, recorded in the review.
5. *s4/s5 transcript/input-output "missing"* — structurally impossible
   (abort scenarios; §1). Stale expectation list in the verifier brief.
6. *one post-capture file (`smoke/decode-c2.mjs`, controller's c2guarded
   decode)* — created after the Run A inventory was hashed.
7. *deterministic hash gate exit 1* — root-caused to two transient
   `.zcode/workflow-runs/*` files the inventory clerk had wrongly listed
   (harness-internal, GC'd between capture and gate); every real artifact
   verified 168/168 at check time.

**Post-verification regeneration (controller, 2026-10-04):** after applying
amendments 2–3, the inventory was regenerated over the full current tree
excluding the `node_modules` symlink and `.zcode/`:

```bash
cd SCRATCH/midnight-membership-re-2026-10-04
find . -type f -not -path "./node_modules/*" -not -path "./.zcode/*" \
  -not -name INVENTORY.sha256 | sed 's|^\./||' | sort | \
  while read f; do shasum -a 256 "$f"; done > INVENTORY.sha256
shasum -a 256 -c INVENTORY.sha256   # 304/304 OK
```

304 files (now including the verification reports under `reviews/`,
scenario drivers, and the controller decode helper), all re-verified. The
verification reports themselves are at `reviews/verify-{op-tables,inventory,
controls,claims}.md` + the verifier's independent extraction script and
output (`reviews/verify-op-tables.extract.{mjs,json}` — all 25
queryLedgerState op arrays re-parsed textually, 0 unparsed ops).

## §3. Relation to our direct-route emitter [C + W]

- Our golden map circuit is `status: unavailable` —
  `exec-ir-cells-unavailable: unknown-compact-type: Map<Bytes<32>, Uint<64>>`
  (`test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`
  circuits[0], read 2026-10-04); the sibling `zkir.update_balance.bzkir.golden`
  is a compactc-managed artifact (ABI: backendMode compact-managed-zkir), not
  our direct emission. replay bundle is malformed-only.
- compactc's C1.read IR (29 instr, §1) vs our emitter's Lane S machinery
  (`src/midnight/direct_zkir_emit.ml:4135-4141`): we already bind ledger
  reads via PublicInput ops with per-op query programs under
  `transcript_binding_model` — the map gap is (i) map-typed exec cells,
  (ii) the map op programs of §0.2/§1, (iii) transcript-bearing preimages
  (proof adapter builds only hash-commitment preimages today,
  `src/midnight_audit/proof_adapter/src/lib.rs:850-852`).
- The phantom-field gates (`src/midnight/failure_surface_inventory.ml:556-557`)
  guard fields that do not exist upstream (M1 §1); they must be replaced by
  the real completion gates (DETERMINATION E6).

## §4. Gaps and anomalies (unresolved, kept honest)

0. Citation drift (per `reviews/final-review.md` finding 2): the
   no-private-encoding rule quoted as `MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479`
   in WORK-ORDER.md, RE-PLAN.md §0 and EVIDENCE-M1.md §4 has moved; at review
   time it sits at lines 1636-1637. The quoted substance is accurate.

1. The `20` and `01` load_imm immediates in the read circuits are not
   directly grounded as op opcodes (they are consistent with
   path-entry/value encodings); the opcode subset (30/50/70/0C/0D/11/18/91/A1)
   IS grounded against the ANALYSIS §2.2 table. Full per-block IR semantics
   are labeled as occurrence-pattern inference in `analysis/ir-inventory.md`.
2. pi_skip guard == num_inputs in all seven circuits — observed correlation,
   not documented semantics.
3. No stack-keyed (`tag:'stack'`) Idx path was observed in any minimal
   contract (all keys were disclosed values); dynamic-key surfaces that
   gather before disclosure may need one — capture before shipping such a
   surface.
4. Proof envelope internals beyond the 2940-B size + versioned tag are not
   decoded dynamically (no npm deserializer exists); M1's static schema +
   preimage dissection carry that layer.
5. No on-chain/local-node tx was run (proof-server only, per WO scope);
   verify-mode replay via `runTranscript` is the strongest local analog of
   chain verification available.
