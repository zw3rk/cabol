# Final dossier review — midnight-membership reverse engineering (2026-10-04)

**Reviewer:** dossier-reviewer (GLM-5.3, fresh context, not an author of any
dossier file). **Scope per ask:** WORK-ORDER.md, RE-PLAN.md (incl. §0a
reframe), EVIDENCE-M1.md, EVIDENCE-M2.md, ANALYSIS.md, DETERMINATION.md,
REPORT.md; artifacts under `SCRATCH/midnight-membership-re-2026-10-04/`
(node_modules symlink not descended). Read-only spot-checks only: no git, no
dune, no docker, no network, no writes outside this file.

**Verdict: ACCEPT** — with four minor (non-blocking) findings listed below.
Nothing blocking; the A′ determination's load-bearing claims all verified
against the artifacts and the pinned upstream tree.

---

## 1. What I verified (every item below was executed in this session)

### 1.1 Op-shape citations (EVIDENCE-M2 §0.2, ANALYSIS §2.1, op-tables)

- **C1 map read** — read `contracts/C1-map-rw/out/contract/index.js:212-229`:
  ops are exactly `dup{n:0}; idx{cached:false,pushPath:false,path:[value
  fieldIdx 0n]}; idx{cached:false,pushPath:false,path:[value k_0]};
  popeq{cached:false,result:undefined}` — matches EVIDENCE-M2 §0.2, ANALYSIS
  §2.1 row 2, and `analysis/op-tables.md` verbatim.
- **C1 insert** — `index.js:192-208`: `idx{cached:false,pushPath:true,path:[value
  0n]}; push{storage:false,key k_0}; push{storage:true,value v_0};
  ins{cached:false,n:1}; ins{cached:true,n:1}` — matches all three documents.
- **C2 member guard** — `contracts/C2-member-guard/out/contract/index.js:153-190`:
  block 1 is `dup{n:0}; idx{...}; push{storage:false,key k_0}; 'member';
  popeq{cached:true}` wrapped in `assert(!<block>.value, 'key exists')` — the
  negation is JS-wrapper code, not a transcript op; the bare `'member'` string
  is at line 167 exactly as op-tables.md cites. Matches EVIDENCE-M2 §0.2/§2.4.
- **op-tables.json structure** — 4+8+8+8 = **28 blocks**; reconciles with the
  "4/7/7/7 queryLedgerState sites" (25 sites) plus 3 zero-op
  `[Symbol.iterator]` accessor blocks (`ops=0`), each explicitly marked
  ANOMALY in the json. The §1 vs §2 "28 blocks / 25 arrays" wording is
  consistent, though subtle (see §3.5 below).

### 1.2 HTTP outcomes (EVIDENCE-M2 §0.4–0.5, §1 proof table, REPORT pointer 3)

- `wc -c` over all 14 files in `proofs/`: c0read 30/2940, c0read-lie 30/2940,
  c1read 31/2940, c1read-lie 31/2940, c1insert 32/2940, c2guarded 37/2940,
  c2guarded-lie-member **9/9** — byte sizes match `proofs/http-log.txt` line
  for line.
- Content: every accepted /prove body starts `midnight:proof-versioned:`
  (hexdump-checked); both c2guarded-lie-member bodies are exactly the ASCII
  `bad input` — the **member-lie rejection (400 on both endpoints)** is real.
- `proofs/decode.txt` shows the official `parseCheckResult` decodes:
  c0read `[null,null,null]`, c1read `[null×4]`, c1insert `[null×5]` — matches
  the §1 table; the decode attempt on the 400 body honestly shows the decoder
  throwing (`expected header tag ... got 'bad input'`). The c2guarded `[null×10]`
  claim is arithmetically consistent (37 B = 25-byte header + 2 + 10×1).
- Smoke negative controls: `smoke/get.doctored.{check,prove}-resp` = 9 B
  `bad input` (internally-inconsistent lie → 400, §0.5.1);
  `smoke/get.lie.{check,prove}-resp` = 31 B / 2940 B versioned (fully-consistent
  lie → 200, §0.5.2). Both match the dossier.

### 1.3 Abort + replay evidence (EVIDENCE-M2 §0.3, §1 s2/s3/s5/s6)

- `scenarios/s2-c1-insert-read-present/replay-controls.log` (3 lines):
  `replay OK` / `THREW: mismatch between expected (<[2a]: b8>) and actual
  (<[2b]: b8>) read` / `THREW: expected a cell, received null` — matches §0.3
  and REPORT pointer 2 verbatim.
- `scenarios/s5-c3-read-absent-fresh/gather.log` and
  `scenarios/s6-c3-read-absent-other-seeded/gather.log`: both show the verbatim
  gather-side abort `CompactError: Error: expected a cell, received null` at
  compact-runtime `circuit-context.js:145` and C3 `index.js:205`, with s6 first
  seeding a non-empty map (`0d…0d -> 01`) — the "absent read aborts even on a
  non-empty map" claim in `scenarios/s5-s6-ABSENT-SEMANTICS.md` is backed.
- `scenarios/s3-c2-guarded-insert-absent/replay-controls.log`: member-block
  replay OK vs absent state; `mismatch between expected (<[-]: b1>) and actual
  (<[01]: b1>)` vs k2-present state; full transcript at gas×1 THREW
  `ran out of gas budget`, at ×10 OK — matches EVIDENCE-M2 §1's s3 row and
  DETERMINATION E2's gas note exactly.

### 1.4 IR-level claims (EVIDENCE-M2 §1, ANALYSIS §2.3)

- `jq` over `C1-map-rw/out/zkir/read.zkir`: 29 instructions, histogram
  14×declare_pub_input / 7×load_imm / 4×pi_skip / 2×constrain_bits /
  1×public_input / 1×output, `num_inputs: 2`, version {2,0}, cc true — exact.
  Same histogram for `smoke/out/zkir/get.zkir` (ANALYSIS §2.3's "smoke
  get.zkir" citation).
- **C1.read ≡ C3.read_absent**: `shasum -a 256` — both `.zkir` and `.bzkir`
  pairs are hash-identical (`a32e5799…`, `ffeaf110…`); `jq -S` diff empty.
  The "byte-identical (jq-diff empty)" claim is verified (and is actually
  stronger: sha-identical).
- `assert`/`cond_select` occur **only** in `C2-member-guard/.../
  guarded_insert.zkir` (1 each; 0 in all six other circuits) — the
  "cond_select + assert occur ONLY here; the member boolean enters as
  public_input{guard:null} and feeds the assert" claim holds, which is the
  in-circuit guard behind the member-lie 400s.

### 1.5 Upstream file:line citations (M1/M2/ANALYSIS/DETERMINATION)

All verified by direct reads in
`implementer/midnight-r4/upstream/ledger/`:

- `onchain-vm/src/ops.rs:160` = `Member,` (exact line).
- `ops.rs` FieldRepr impl: Popeq `0x0c + cached` (→0x0c/0x0d) + result;
  Push `0x10 + storage` (→0x10/0x11) + value; Member `0x18`; Dup `0x30|n`;
  Idx base `0x50/0x60cached/0x70pushPath/0x80both` OR `(len-1)` + path
  entries; Ins `0x90|n` / `0xa0|n(cached)`; Ckpt `0xff` — ANALYSIS §2.2 and
  DETERMINATION E4's encoding table is verbatim-correct.
- `onchain-vm/src/vm.rs:671-698` = Member exec (pops key+map, pushes
  `contains_key` boolean); `vm.rs:203-212` = Idx on Map returns
  `StateValue::Null` for absent keys.
- `onchain-vm/src/result_mode.rs:47-59` = `ResultModeVerify::process_read`
  returns `ReadMismatch{expected, actual}` on inequality;
  `ledger/src/error.rs:335-338` = `From<TranscriptRejected>` →
  `TransactionInvalid::Transcript`.
- `transient-crypto/src/proofs.rs:697-729` = `ProofPreimage` with exactly the
  seven fields claimed (inputs, private_transcript, public_transcript_inputs,
  public_transcript_outputs, binding_input, communications_commitment,
  key_location) — no membership vocabulary.
- `ledger/src/verify.rs` `public_inputs()` (within 1844-1882) pushes
  `field_repr` of every op of guaranteed + fallible transcripts;
  `ledger/src/construct.rs:549-554` = popeq results →
  `public_transcript_outputs` via `value_only_field_repr`; `:556-558` =
  `binding_input = 0u8` with the "populated correctly during proving" comment.
- `ledger/src/semantics.rs:1382-1383` (verifier indexes actual contract
  state) and `onchain-runtime/src/context.rs` `to_vm_stack` (pushes
  `self.state.get()` as VM stack) — the replay-verification anchors.
- **M1's zero-hit claim re-run:** `grep -rni` for
  `membershipProof|membership_proof|MembershipProof|selectedValueMembershipBinding|`
  `selected_value_membership_binding` over the pinned tree → **0 hits**, with
  a positive control (`ProofPreimage` → 337 hits) proving the grep works. The
  phantom-binding premise of §0a is independently confirmed; the fields do
  exist in CABOL's own tree (`src/midnight/{backend,direct_zkir_boundary,
  direct_zkir_emit,failure_surface_inventory,replay_file}.ml` +
  `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md`), as M1 states.

### 1.6 Our-tree citations (ANALYSIS §3, DETERMINATION E1/E3/E4/E6)

- `src/midnight/failure_surface_inventory.ml:556-557` = the exact
  `membershipProofBound=false` / `selectedValueMembershipBindingBound=false`
  strings.
- `src/midnight/direct_zkir_emit.ml:4135-4141` = the Lane S
  transcript-binding-model comment (ledger reads via PublicInput ops, per-op
  query programs, num_inputs = input leg only).
- `src/midnight_audit/proof_adapter/src/lib.rs:849-857` = ProofPreimage built
  with `private_transcript: Vec::new()` / outputs empty, inputs =
  hash-commitment values — "no Dup/Idx/Popeq/Member/Ins construction" holds.
- `test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`
  circuits[0] `status: "unavailable"` + `unknown-compact-type:
  Map<Bytes<32>, Uint<64>>`; the golden dir contains only
  `replay.malformed.json` (no positive replay) and the compact-managed
  `zkir.update_balance.bzkir.golden` — matches ANALYSIS §3 / REPORT pointer 5.

### 1.7 Re-runnability (ask item 5 — three recorded commands re-run)

1. **Inventory check** (EVIDENCE-M2 §2 recorded command):
   `cd SCRATCH/midnight-membership-re-2026-10-04 && shasum -a 256 -c
   INVENTORY.sha256` → **304/304 `: OK`, exit 0** — exactly the recorded
   result.
2. **Coverage grep** (op-tables.md header): `grep -n "queryLedgerState"
   contracts/{C0..C3}/out/contract/index.js` → C0: 154,172,185,214; C1:
   173,192,212,251,273,299,328; C2: 135,154,171,210,232,258,287; C3:
   165,185,205,244,266,292,321 — **identical to the recorded line lists**.
3. **jq over a .zkir** (EVIDENCE-M2 §1 claims): the C1/C0/smoke instruction
   histograms, num_inputs, version fields in §1.4 above — all reproduce.

Bonus, read-only: re-ran the §2 regeneration pipeline
(`find . -type f -not -path "./node_modules/*" -not -path "./.zcode/*"
-not -name INVENTORY.sha256 | sed 's|^\./||' | sort | while read f; do
shasum -a 256 "$f"; done | diff - INVENTORY.sha256`) via process substitution
(no files written): the **only** drift is `runC-dossier-review.workflow.ts`
(created 14:17, after the 14:13 inventory) — the stored inventory is a
faithful snapshot of everything else. Also re-verified RE-PLAN §1's toolchain
pin: both zkir binaries sha256 `38977b58…88db5`, byte-identical,
`midnight-zkir 2.1.0`.

---

## 2. Verdict-letter assessment (ask item 2)

**A′ stands; nothing in the pack argues for B or C.**

- **Against B** (a convention our emitter cannot express without upstream
  change): every ingredient the capture exposes is either plain data or
  public API — the op programs are JS object lists in the generated
  `index.js` (read directly), the field-repr encoding is a fixed table in
  `ops.rs` (read directly), the IR wiring uses only
  declare_pub_input/load_imm/pi_skip/constrain_bits/public_input/output
  (instructions the emitter already emits under Lane S,
  `direct_zkir_emit.ml:4135-4141`), and the preimage/bodies were built live
  via deployed-line APIs (`proofDataIntoSerializedPreimage`,
  `createCheckPayload`, `createProvingPayload` — present in
  `smoke/gather.mjs` and exercised by the scenario drivers). No step required
  patched code.
- **Against C**: the entire chain ran live in this pack — compactc compiled
  all four contracts first-try-except-C3-fix (log shows 4× exit 0, 7
  circuits), all honest bodies got 200s with 2940-B proofs, and every
  negative control behaved exactly as the replay architecture predicts.
- **The phantom-binding reframe (§0a) is sound and independently verified**:
  zero upstream occurrences of the membership field names (with positive
  control), the 7-field ProofPreimage schema, and our gates at
  `failure_surface_inventory.ml:556-557` guarding fields that exist nowhere
  upstream. The A′ reading — "replicate the official op conventions, which is
  the opposite of inventing a private encoding" — follows from M1 §4 and is
  what E1–E6 specify.
- **Open points are honest and none is B-evidence**: EVIDENCE-M2 §4's gaps
  (2 of ~11 load_imm constants ungrounded; pi_skip==num_inputs correlation;
  no stack-keyed Idx observed; envelope internals not dynamically decoded; no
  local-node tx) are capture-completeness limits, each with a named closure
  path (E3 goldens; capture-before-ship rule in DETERMINATION E2; M1 static
  schema carrying the envelope layer). They are correctly kept OUT of the
  verdict's confident claims, and REPORT's "weakest link" paragraph names
  them.
- **Soundness argument anchored**: statically (ReadMismatch at
  result_mode.rs:47-59; public_inputs binding every op field-repr at
  verify.rs; verifier pushes its own state per semantics.rs/context.rs) and
  dynamically (s2/s3 replay THROWS; fully-consistent lie proves 200 but dies
  on replay; member-lie dies at both endpoints via the C2-only
  assert/cond_select). No soundness alarm existed to report, and the dossier
  says so correctly.

## 3. Findings (all minor; none changes the determination)

1. **[minor] EVIDENCE-M2 §1 — "C0.read 21 instr" is wrong; it is 20.**
   Passage: "C1.read = 29 instr … ; C0.read 21 instr, num_inputs 0". My `jq`
   over `C0-scalar-control/out/zkir/read.zkir` gives 20 instructions
   (9 declare_pub_input + 6 load_imm + 3 pi_skip + 1 public_input +
   1 output), and the pack's own artifacts say the same
   (`analysis/ir-inventory.md`: "C0.read | 2.0 | true | 0 | 20";
   `ir-diff-C1-C0.md`: "declare_pub_input×9, load_imm×6, pi_skip×3,
   public_input×1, output×1"). 21 is C0.write's count. Fix: change 21→20.
   Not blocking: E3's normative reference is the C1 29-instruction IR, which
   is correct, and the ground-truth artifact carries the right number.
2. **[minor] Stale rule citation — `MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479`.**
   WORK-ORDER.md ("Directive"), RE-PLAN §0, and EVIDENCE-M1 §4 all cite the
   standing no-private-encoding rule at lines 1472-1479; the actual rule text
   ("CABOL must not invent a private map proof contract and call it official")
   now sits at **1636-1637** (1472-1479 currently hold R6 history notes). The
   substance quoted is accurate; the line reference has drifted. Fix: update
   the citation in the three files (or add "now at 1636-1637" notes).
3. **[minor] DETERMINATION §5 bullet 2 is misleading about the absent-read
   shape.** Passage: "The absent-read claimed shape (Null vs default-cell) is
   recorded from the capture [W EVIDENCE-M2 §1 s5]; the E1 cell design must
   match it exactly." The capture records that **no claimed shape exists** —
   the gather aborts before any popeq result (ABSENT-SEMANTICS.md: "No honest
   popeq result (null or cell) exists for an absent-key read"). E2's
   mandatory lowering rule states the correct requirement. Fix: reword §5 to
   defer to E2 (e.g. "the capture records that absent-key reads abort
   client-side with no claimed shape; E1/E2 must member-guard or replicate
   the fail-closed abort").
4. **[minor] The C3 compile fix round is asserted but not in the named
   artifact.** EVIDENCE-M2 §1 ("C3 needed one fix round (attempt 2 of 3) …
   documented") and REPORT ("C3 fixed on attempt 2/3,
   `contracts/compile-attempts.log`") point at that log, but it contains only
   the four successful compiles (24 lines, all `[exit 0]`) — the failed
   attempt-1 error text is absent (the Run A journal was GC'd per §2 item 7).
   Fix: append the failed attempt's verbatim output if recoverable, or reword
   to cite the journal/GC note instead of implying the log documents it.
5. **[observation, no action needed]** "28 gather blocks" (EVIDENCE-M2 §1,
   REPORT pointer 1) vs "all 25 queryLedgerState op arrays" (§2): these
   reconcile exactly (28 = 25 call sites + 3 zero-op iter accessor blocks;
   op-tables.json holds 4+8+8+8=28). Consistent, just subtle.
6. **[observation, no action needed]** Run A's journal
   (`dwfrun-1002cc8c`) is no longer under `.zcode/workflow-runs` (only
   `bd122901`, `b86aeab7`, one eval remain) — consistent with the disclosed
   GC in EVIDENCE-M2 §2 item 7; the [W] claims rest on the sha-inventoried
   artifacts plus the Run B verification reports, which the dossier states
   accurately.

## 4. Cross-document consistency (ask item 3) — verified

- **Op tables ↔ EVIDENCE-M2 §1 ↔ ANALYSIS §2.1 ↔ DETERMINATION E2**: the
  read/member/insert/init op sequences are identical across all four
  statements and match the generated `index.js` byte-for-byte in parameters
  (cached/pushPath/path tag/n/storage literals; popeq cached:false for value
  reads vs cached:true for booleans).
- **Absent-read abort rule**: consistent in EVIDENCE-M2 §1 (s5/s6),
  ANALYSIS §2.1 row 3, DETERMINATION E2's mandatory lowering rule (with the
  §5 wording wobble = finding 3).
- **Member-lie in-circuit assert**: consistent in EVIDENCE-M2 §1(c),
  ANALYSIS §4, DETERMINATION §1.5; backed by assert/cond_select occurring
  only in C2 and the 9-byte 400 bodies on both endpoints.
- **REPORT's five strongest pointers all resolve**: (1)
  `analysis/op-tables.{json,md}` + `scenarios/s5-s6-ABSENT-SEMANTICS.md`
  exist and carry the claimed content; (2) `smoke/gather.mjs` +
  `scenarios/s2-c1-insert-read-present/replay-controls.log` exist with the
  exact quoted lines; (3) `proofs/http-log.txt` matches all 14 resp files;
  (4) EVIDENCE-M2 §0.6 + `transient-crypto/src/proofs.rs:697-729` verified;
  (5) golden status unavailable + `direct_zkir_emit.ml:4135-4141` +
  `lib.rs:850-852` verified.

## 5. Honest-dossier hygiene (ask item 4) — verified

- Unresolved gaps stay in EVIDENCE-M2 §4 (five items, none softened
  elsewhere).
- The reconstructed-file note is in EVIDENCE-M2's header (deletion ~13:39,
  reconstruction, "scratch artifacts are the ground truth"); the off-scope
  deletion is disclosed again in REPORT process notes. Consistent.
- Provenance is accurate and consistent across EVIDENCE-M2 header, §1 [W],
  §2, DETERMINATION §5, REPORT header: Flash cells for mechanical capture,
  GLM-5.3 fresh-context verification (Run B reports present under `reviews/`),
  controller [C] claims with re-runnable commands — I re-ran representative
  ones and they reproduce.
- "Official" discipline: DETERMINATION claims *capability* ("official-capable
  via emission-only work", "the mechanism to replicate IS Midnight's official
  mechanism"), never current official status for CABOL map reads; E6
  explicitly gates official-status diagnostics behind user sign-off, and §5/§6
  keep the preprod confirmation as future roadmap work. No overclaim found.

## 6. Checks I could not run

- No docker (per instructions): the proof-server /check+/prove calls and the
  container lifecycle were NOT re-executed by me; I verified them through the
  captured response bodies, `proofs/container-note.txt` (load 39.71 at
  attempt 9, container stopped), `decode.txt`, and the verification run's
  independent re-run record (`reviews/verify-controls.md`). The HTTP status
  codes themselves rest on the journaled log + body consistency (200-class
  bodies are `midnight:`-tagged; both 400 bodies are exactly `bad input`).
- No node execution of the gather/replay scripts by me (they mutate scratch
  state); I verified them through source reads (`smoke/gather.mjs` mechanics
  match §0.3's description) plus the verification run's sandboxed re-runs.

## 7. Bottom line

The dossier does what the WORK-ORDER asked: the A/B/C question is answered
with a re-scoped A′ whose every load-bearing claim I could check reproduces —
op conventions byte-exact against compactc's own output, enforcement surface
mapped with live negative controls, the phantom premise independently
re-falsified, our gap located at exact file:lines, and the E1–E6 spec keyed
to real code. The four minor findings are transcription/wording fixes that
can ride along with the controller's commit; none affects the determination.
ACCEPT.
