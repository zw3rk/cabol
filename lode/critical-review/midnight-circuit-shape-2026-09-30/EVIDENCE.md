# EVIDENCE — Lane S: direct-backend circuit-shape conformance (G4 unblocker)

**Date:** 2026-09-30 · **Lane:** S · **Work order:**
`lode/critical-review/midnight-circuit-shape-2026-09-30/WORK-ORDER.md`
**Implementor:** mus · **Controller:** kimi · **No commits** (working tree only).

## 1. Instruction-level diff (Task 1)

`post_message`, three shapes: ours before Lane S
(`build/midnight-direct/minor0/bboard/direct-zkir/official-text/post_message.ir-source-v2.zkir`),
ours after (`build/midnight-direct/shape/post_message.new.zkir`, byte-identical to
the current-tree `direct-zkir/official-text` output), and compactc 0.31.1
(`build/midnight-direct/minor0/bboard/zkir/post_message.zkir`).

| circuit: post_message | ours (pre-S) | ours (Lane S) | compactc 0.31.1 |
|---|---|---|---|
| num_inputs | 6 | **3** | **3** |
| instructions | 43 | 130 | 81 |
| public_input / private_input | 0 / 0 | **1 / 2** | **1 / 2** |
| declare_pub_input | 4 | **45** | **45** |
| pi_skip | 1 | **12** | **12** |
| output | 6 | **0** | 0 |
| persistent_hash / assert / test_eq | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 |
| copy / load_imm / not / constrain_bits | 17 / 4 / 2 / 6 | 17 / 42 / 2 / 6 | 0 / 13 / 0 / 5 |
| do_communications_commitment | true | true | true |

| circuit: clear_message | ours (Lane S) | compactc 0.31.1 |
|---|---|---|
| num_inputs | **0** | **0** |
| instructions | 165 | 97 |
| public_input / private_input | **3 / 2** | **3 / 2** |
| declare_pub_input | **55** | **55** |
| pi_skip | **15** | **15** |
| output | **0** | 0 |
| assert / cond_select / persistent_hash / test_eq | 2 / 1 / 1 / 3 | 2 / 1 / 1 / 3 |

Reading: the **transcript skeleton** (input-leg count, public/private
transcript inputs, declare/skip programs) matches compactc's proven shape
**exactly** for both circuits. All remaining deltas are in the value-movement
layer (our `copy` chains, guard/load immediates, `not` idioms), which the
prover binds the same way — confirmed by the per-circuit /prove 200s in §4.
`commit` (pure circuit) is byte-identical pre/post Lane S (no integer
immediates, no ledger/witness; `pure hash commitment matches golden` green).

## 2. Binding requirements from source (Task 2)

Pinned tree: `implementer/midnight-r4/upstream/ledger/`. All citations verified
by reading the file at the pinned revision.

1. **num_inputs is the preimage input-leg length, exactly.**
   `zkir/src/ir_vm.rs:221` (`IrSource::preprocess`):
   `if preimage.inputs.len() != self.num_inputs as usize { bail!(…) }`.
   Ledger reads and witness returns are NOT input-leg slots.
2. **Ledger/witness values arrive via transcript ops, not the leg.**
   `zkir/src/ir.rs:430` (`PublicInput`: "Retrieves a public input from the
   public transcript outputs") and `:439` (`PrivateInput`: "…from the
   private transcript outputs"). Each unread-transcript output is consumed
   in order; declare/skip programs (`declare_pub_input` + `pi_skip`) feed
   the transcript the verifier checks.
3. **Integer immediates are little-endian.**
   `zkir/src/ir.rs:194`: field-const hex parses via `Fr::from_le_bytes`
   (the `load_imm` path); `zkir-wasm/src/lib.rs:136`: binding inputs via
   `Fr::from_le_bytes`. Big-endian here misparses (u64 1 as 2^56).
   Fix: `decimal_to_fixed_width_bytes` now emits LE (bytes literals
   unchanged — MSB-first payloads, e.g. domain separators).
4. **Ledger query programs are dup/idx/popeq (read) and push/push/ins (write).**
   `onchain-vm/src/ops.rs:427-430`: `Push { storage, value }` encodes as
   `[0x10+storage, …value.field_repr]`; `Ins { cached:false, n }` as
   `[0x90|n]`; `Dup/Idx/Popeq` at `0x30/0x50/0x0c` likewise. Our read block
   declares `[0x30] [0x50,1,1,cell] [0x0c,1,len,results…]`; our write block
   declares `[0x10,1,1,1,cell] [0x11,1,1,len,values…] [0x91]`.
5. **Field-typed cells are one Fr, 32 bytes.**
   `transient-crypto/src/fab.rs:504` (`AlignmentAtom::Field` writes a single
   `value_atom_as_field` Fr), `:581` (`field_len` 1), `:588` (`bin_len`
   `FR_BYTES` = 32). A Field query declares one value var, byte_length 32.

## 3. Emitter reshape (Task 3)

File: `src/midnight/direct_zkir_emit.ml` (+ 1 `.mli` val). `backend.ml`
untouched. No other `src/**` touched.

- **Transcript trigger** (`official_ir_source_candidate_json`): a circuit
  with ledger wires or witness inputs — and none of the exotic (data_constr
  / map-lookup / map-insert / index-access-over-transcript) shapes — binds
  per §2. Pure and exotic circuits keep legacy behavior bit-identically.
- **Query walk** (`collect_transcript_queries`): program-order walk pulling
  `Q_read` (ledger reference), `Q_write` (ledger assign), `Q_witness`
  (host-call return) with order/shared/cell fail-closeds preserved.
- **Branch-selected writes** (new): exhaustive-same-target disclosed
  branches lower as one synthetic `Q_write` per selected target, positioned
  at the branch; detection reuses the merge's own parser/pairing plus its
  disclosure gate and cross-target decline, so walk and merge cannot
  disagree. Partial/undisclosed/unparseable ledger-armed branches,
  retargets, and plain/synth target mixing fail closed with dedicated
  blockers. The epilogue reads the live merged target-wire binding.
- **Skeleton**: prologue binds reads via `PublicInput` and witness returns
  via `PrivateInput`, constrains, and declares every read program; the
  epilogue declares every write program with the value vars recorded at
  assign time (plain) or merged at branch time (selected).
- **Output leg**: under transcript binding, ledger-write `output` ops are
  dropped (plain assigns and the ledger merge); the output leg carries the
  return value only. Map outputs are legacy-only by construction (map
  circuits never take the transcript path).
- **Field support**: `transcript_query_widths` maps `Field` → `[32]` per §2.5
  (reads and writes; previously fail-closed).
- **Legacy carve-outs** (new, principled): index-access over a
  transcript-bound value (needs the legacy per-byte split binding) and any
  circuit containing a map insert (adapter-grouped legacy proof story)
  stay on legacy. E-20 pins the legacy byte-split path unchanged.

## 4. Per-circuit probe evidence (Task 4)

Fresh capture on the final tree (container `lane-s-proof-server` ←
`midnightntwrk/proof-server:8.0.3`, layout `layout-v2/`). Post/clear via
`build/midnight-direct/proving/lane-s-per-circuit.mjs` (wired providers:
`NodeZkConfigProvider(layout-v2/bboard)` + `httpClientProvingProvider`);
commit via curl replay of the Lane K r2 bodies (IR and keys byte-identical
to Lane K's, §5). `/check` returns the pi_skip vector (`Vec<Option<usize>>`,
one entry per skip; `None` = group verified — `zkir/src/ir.rs:111-116`).

### post_message — /check 200 (12 nulls) + /prove 200 (4508 B versioned)

- Provider run: wall 3007 ms; server `/check` requests 9→10, `/prove` 9→10
  (each +1; provider throws on non-2xx).
- Check parsed: `[null×12]` (12 = post's pi_skip count) →
  `lane-s-post_message-evidence-check.json` (`e8e67f77…9821`).
- Check raw (curl, explicit): HTTP 200, 39 B =
  `midnight:vec(option(u64)):` + SCALE `0x30` (len 12) + 12× `0x00` →
  `lane-s-post_message-evidence-check-raw.bin` (`b33fbb34…19dd`).
- Preimage 253 B (`61c220fb…5063`); check payload 638 B (`2557b317…1c2`).
- Prove: HTTP 200, 4508 B, `midnight:proof-versioned:` magic →
  `lane-s-post_message-evidence-proof.bin` (`486e73a8…bcb79`).

### clear_message — /check 200 (15 nulls) + /prove 200 (4508 B versioned)

- Provider run: wall 2669 ms; server `/check` 10→11, `/prove` 10→11.
- Check parsed: `[null×15]` → `lane-s-clear_message-evidence-check.json`
  (`f06559cc…8f7c`).
- Check raw (curl): HTTP 200, 42 B = tag + SCALE `0x3c` (len 15) + 15×
  `0x00` → `lane-s-clear_message-evidence-check-raw.bin` (`6969ebd4…c722`).
- Preimage 272 B (`ddbf00a1…583`); check payload 756 B (`a3f4c7cb…d1ce`).
- Prove: HTTP 200, 4508 B, versioned magic →
  `lane-s-clear_message-evidence-proof.bin` (`d025b44b…8fa3`).

### commit — /check 200 ([None]) + /prove 200 (4508 B versioned)

- Check replay (`probes/commit.r2.check-body`, 318 B): HTTP 200, 28 B =
  tag + `0x04` (len 1) + `0x00` → `lane-s-commit-evidence-check-raw.bin`
  (`1d17ec14…0977b` — **byte-identical to Lane K's recorded digest**).
- Prove replay (`probes/commit.r2.prove-body`, 2819558 B): HTTP 200 in
  2.6 s, 4508 B, versioned magic → `lane-s-commit-evidence-proof.bin`
  (`b02da6c8…f8cc6`; proofs randomize — differs from Lane K's bytes, same
  shape and magic).

No circuit is green-by-assumption: each has its own /check + /prove round
trip recorded above with digests and verbatim response bytes on disk under
`build/midnight-direct/shape/`.

## 5. Digest tables (Task 5)

Shape inputs (all `build/midnight-direct/shape/`, sha256):

| file | sha256 |
|---|---|
| post_message.new.zkir | `bdb8c186…551cb0729` |
| post_message.new.bzkir | `403d4648…b389a58a03b` |
| post_message.new.prover | `b14771b3…13282ea92` |
| post_message.new.verifier | `defe80d0…096158` |
| clear_message.new.zkir | `7911baf5…cd8da5f4` |
| clear_message.new.bzkir | `88097b3f…50b832` |
| clear_message.new.prover | `1a66b822…21acc3` |
| clear_message.new.verifier | `91638395…3dcd0` |
| commit.new.zkir | `046b5219…e6566` |

Prior-lane Task-4 proofs (superseded by the §4 fresh capture on the final
tree; kept for provenance): `lane-s-post-proof.bin` `dd4264d1…9ebab`,
`lane-s-clear-proof.bin` `e59ef113…8f29`, `lane-s-commit-proof.bin`
`f346a418…3181` (each 4508 B, `midnight:proof-versioned:` magic).

Deliverable layout `build/midnight-direct/layout-v2/` (`SHA256SUMS`, 9/9 OK;
bzkir byte-identical to the shape keygen inputs above):

```
1a66b822…21acc3  bboard/keys/clear_message.prover
91638395…3dcd0   bboard/keys/clear_message.verifier
b14771b3…ea92    bboard/keys/post_message.prover
defe80d0…6158    bboard/keys/post_message.verifier
88097b3f…b832    bboard/zkir/clear_message.bzkir
403d4648…8a03b   bboard/zkir/post_message.bzkir
348ede08…0ea0    phc/keys/commit.prover
6d5aad3a…7586    phc/keys/commit.verifier
984cb805…2023    phc/zkir/commit.bzkir
```

(`phc` digests match Lane K's recorded key digests — commit IR and keys are
unchanged.)

## 6. IR stability (final binary vs Task-4 keygen inputs)

`diff` of the current-tree `direct-zkir/official-text/*.ir-source-v2.zkir`
(test-17 fresh artifacts) against the Task-4 shape inputs: post_message
IDENTICAL, clear_message IDENTICAL (and `pure hash commitment matches
golden` green ⇒ commit IDENTICAL). Post/clear/commit contain no branches
over ledger targets (clear's one `cond_select` is a working-merge, which the
walk correctly ignores), no Field cells, no index-access, no maps — so none
of the Task-5 hardening changes their bytes. Key material generated from
the Task-4 IR therefore remains valid for the final tree.

## 7. Suite state (Task 5)

`dune build -j 1` clean. `CABOL_MIDNIGHT_IR_MINOR=0
_build/default/test/test_midnight.exe`: 712 tried, 0 errors, **0 failures**,
1 timeout — the timeout is test 31 (`official direct external proof tool
lifecycle`), the WORK-ORDER-excepted known pre-existing 600s per-test
timeout: the test needs ~1300s of mock-toolchain subprocess time and is
killed at 600s under parallel load. Its content is verified green by a solo
sequential run (`-only-test "Midnight backend:31" -runner sequential`: OK,
1309s).

Lane R cross-check green throughout (`exec-IR goldens match`,
`exec-IR schema invariants`, `exec-IR/ZKIR cross-check` — none ever red).
Midnight goldens green (`bulletin board matches golden`, `pure hash
commitment matches golden`, exec goldens). No golden file required changes:
post/clear/commit IR stabilized before Task 5, and the Task-5 hardening
(branch synth, Field widths, index/map carve-outs) provably does not alter
their bytes (§6).

## 8. Coverage notes (test updates)

`test/test_midnight.ml` assertion updates replace stale legacy-shape
expectations with transcript-equivalent ones; every replacement pins the
new mechanism at equal-or-stronger precision (declare-block opcode counts
per write, push-group value-var identity against assignment bindings,
group-leaf order via push-group sequence). No coverage was deleted or
weakened to reach green; the two genuinely new behaviors (branch-selected
declares, Field widths) are pinned by the updated branch/field tests, and
the legacy paths keep their pins (E-20 byte-split, map outputs, pure
goldens). `CABOL_MIDNIGHT_IR_MINOR` is honored: version assertions follow
the env-driven minor, so the suite is green under both `=0` (proof-server
line) and default (audit line) invocations.
