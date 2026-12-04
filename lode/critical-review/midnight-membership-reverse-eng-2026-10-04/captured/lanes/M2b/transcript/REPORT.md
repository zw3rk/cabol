# Lane M2b / transcript — map read/insert transcript wiring — **reconstructed by finisher cell — wirer stalled**

**Date:** 2026-10-05 · **Status:** this report was NOT written by the
wirer cell (stopped by provider stalls before writing its report). The
finisher cell reconstructed it from the on-disk working tree (the landed
uncommitted diff), phase-1 cell reports, and fresh renders of the
landed code. Every claim below cites file:line in the current working
tree or a command run this session.

## 1. What landed (surveyed from `git diff`, working tree)

`git diff --numstat` (run 2026-10-05, working tree):

```
35    9    src/midnight/direct_zkir_draft.ml     (M2b/bugs cell, BUG-1)
497  684    src/midnight/direct_zkir_emit.ml     (the wirer's core)
155   12    src/midnight/midnight_js_package.ml  (M2b/accessors cell)
```

The emit-side core (`src/midnight/direct_zkir_emit.ml`):

1. **Phantom map-lookup evidence retired.** The five phantom proof-input
   families (`map_lookup_selected_value_inputs`,
   `map_lookup_snapshot_commitment_inputs`,
   `map_lookup_selected_entry_commitment_inputs`,
   `map_lookup_membership_proof_inputs`,
   `map_lookup_selected_value_membership_binding_inputs`) no longer
   allocate input indices (`initialize_proof_inputs`, diff hunk at
   :5041-5128 pre-image) and no longer pad `num_inputs` (exotic-widths
   list, diff hunk at :12672+). The commitment/membership ASSERTION
   emitters remain in the file only because the hand-written .mli still
   exports them (retirement comment at :8474-8481).
2. **Map reads lower transcript-bound.** `lower_map_lookup_instruction`
   (:8615+) checks the output wire is bound by the skeleton prologue and
   otherwise fail-closes on the new token
   `official-irsource-map-lookup-transcript-unbound` (:8250) —
   never silently prove an unbound read.
3. **Transcript query machinery.** New query constructors `Q_map_read`
   (:11734+) and `Q_map_insert` (:11759+) with pullers
   `map_lookup_pull`/`map_insert_pull` (:12003+); eligibility
   (`map_lookup_transcript_eligible` :11210+), key disclosure
   (`map_lookup_key_wire_disclosed` :11203+), ledger-cell resolution
   (`ledger_cell_of_map_wire` :11240+, `storage_base_name` strips the
   M2b/bugs `@v<N>` version suffix); map reads obey the same
   reads-before-writes closure discipline as scalar reads and map
   inserts set `seen_write` (order-interleaving fail-closes as
   `official-irsource-query-order-interleaved`).
4. **Op programs** (rendered encodings per onchain-vm `Op::field_repr`):
   - `emit_transcript_map_read_block` (:12296+): `dup -> [0x30]`;
     `idx(field/cell path) -> [0x50, 1, 1, cell]`; `idx(key-as-Value)
     -> [0x50, 1, byteLen(key), key fields...]`; `popeq -> [0x0C, 1,
     byteLen(result), result fields...]`. The disclosed key rides the
     second idx as a Value; the popeq claims the result fields; public
     inputs enter the preimage in op order (key fields then claimed
     result fields).
   - `emit_transcript_map_insert_block` (:12321+):
     `idx{pushPath} -> [0x70, 1, 1, cell]`; `push{storage:false} (key)
     -> [0x10, 1, 1, byteLen(key), key fields...]`; `push{storage:true}
     (value) -> [0x11, 1, 1, byteLen(value), value fields...]`;
     `ins -> [0x91]`; `ins{cached} -> [0xA1]`. Key/value fields are
     declared as public inputs; the epilogue emits the program
     (:12446+) with width-mismatch fail-closed tokens.
5. **Map circuits leave the forced-legacy set.** `map_insert_present`
   and the phantom exotic-input tests are removed from
   `uses_exotic_inputs` (:12599+); a map shape that cannot be
   transcript-bound fails closed in lowering instead of silently
   staying legacy.
6. **Map-reference lowering skips map-shaped aliases** (:5213+): maps
   carry no scalar memory (`Wire_no_slots` :4984-4995) — the transcript
   op programs address the map by ledger cell index.
7. **BUG-2 (Field widening)** landed by the bugs cell inside the same
   diff: `map_insert_type_width_blocker`/`map_insert_type_widths`
   (:8743+) and the map-lookup key/value width checks route through
   `field_byte_widths_for_identity_type`.

## 2. Rendered evidence (scratch harness, NOT the test binary)

The wirer left a render harness in this dir (`dune` + `render_one.ml`;
executables built this session with
`direnv exec . dune build -j 1 --build-dir _build-mre SCRATCH/.../render_one.exe`,
exit 0). Commands and renders (all run 2026-10-05):

```
_build-mre/default/SCRATCH/.../render_one.exe test/golden/midnight/map_read_js/map_read_js.cabol
_build-mre/default/SCRATCH/.../render_one.exe test/golden/midnight/map_insert_twice/map_insert_twice.cabol
_build-mre/default/SCRATCH/.../render_one.exe test/golden/midnight/map_data_insert/map_data_insert.cabol
```

### 2a. Readiness flip (a map circuit is now ir_source_ready)

`map_read_js` official text, per circuit:

| circuit | officialIrSourceJsonCandidateReady | blockers |
|---|---|---|
| `insert_and_read` | **false** | `official-irsource-query-order-interleaved` (disclosed insert = write precedes the read; reads-before-writes discipline) |
| `read_balance` | **true** | `[]` — 37 instructions, num_inputs 2 |

`read_balance` is the M2b readiness flip: at HEAD the map-lookup E6
semantic blockers kept every map-read candidate not-ready (the M2a
cross-check skip set listed BOTH circuits — test_midnight.ml
`midnight_exec_crosscheck_skipped`, pre-M2b). Other renders this
session: `map_insert_twice/update_balance` **true** (83 instructions,
num_inputs 5); `map_data_insert/update_registry` **false** on
`official-irsource-data-boundary-semantics-not-lowered`,
`official-irsource-type-unsupported`,
`official-irsource-map-transcript-value-unbound` (the open DATA-identity
gap; the BUG-2 token `…map-insert-value-type-unsupported` is gone);
inline `LEDGER-MAP-LOOKUP/lookup_balance` (MZK-K program) **true**;
inline `LINKAGE-MAP-LOOKUP` (pure circuit, public-argument map)
**false** on `official-irsource-map-lookup-transcript-unbound` +
`official-irsource-wire-memory-unbound`.

### 2b. One map circuit's official text (read program, `read_balance`)

The ir-source candidate's op-immediate sequence (37 instructions; JSON
rows as rendered; `load_imm` of the opcode byte starts each op's
declare/pi_skip group — `emit_transcript_op` :12218-12222):

```
constrain_bits var0 8 ; constrain_bits var1 248        (input-leg key split)
load_imm 01 ; public_input ; constrain_bits var3 64     (guard + claimed result)
load_imm 30                                             dup
load_imm 00 ; load_imm 01 ; load_imm 01 ; load_imm 50   idx [1, 1, cell 0]
load_imm 01 ; load_imm 20 ; load_imm 50                 idx [1, 32, key fields]
  declare_pub_input 11,9,10,0,1 ; pi_skip count 5       (key as Value vars)
load_imm 01 ; load_imm 08 ; load_imm 0C                 popeq [1, 8, result]
  declare_pub_input 14,12,13,3 ; pi_skip count 4        (claimed result vars)
copy 0 ; copy 1 ; output 3
```

`map_insert_twice/update_balance` (83 instructions) carries the insert
program twice — once per generation — each
`load_imm 70` (idx{pushPath}) / `load_imm 10` (key push) /
`load_imm 11` (value push) / `load_imm 91` (ins) / `load_imm A1`
(ins cached); the two key pairs get distinct field vars (6,7 vs 9,10)
while the shared value var (8) rides both. `map_insert_abi/update_balance`
(single insert) now emits the same transcript program (42 instructions,
num_inputs 2) where HEAD emitted the legacy adapter-grouped key/value
proof outputs — this is why its bzkir goldens were re-pinned (see
finisher/REPORT.md).

## 3. Judgment calls observed in the landed core (reconstructed)

- The evidence row (`map_lookup_lowering_evidence_json` :11297+) reports
  SHAPE eligibility (`transcriptBound`, `mapReadKeyDisclosed`,
  `mapWireLedgerBacked`, `mapReadOpProgram`) while emission-time
  failures surface in the candidate's blockers list — documented in the
  code comment (:11312-11320). Consequence: the LINKAGE circuit's
  evidence row reads `transcriptBound: true` (shape) while the candidate
  fail-closes (pure circuits never activate the transcript skeleton).
- `map_lookup_required_evidence` narrowed to
  `[disclosed-key; claimed-value-public-input; duplicate-key-rejection]`
  (:8253-8259); `adapterBoundEvidence` is exactly
  `[duplicate-key-rejection]` — the duplicate-KEY policy
  (input-adapter, key-sensitive) is deliberately unchanged and still
  enforced by the replay/runner layer (MZK-K legs stay green).
