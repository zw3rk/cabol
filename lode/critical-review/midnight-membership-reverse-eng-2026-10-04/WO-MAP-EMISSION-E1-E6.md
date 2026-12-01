# WO — MAP-EMISSION (E1–E6): official map reads via emission-only work

**Issued:** 2026-10-04, controller (GLM-5.3 session), post-determination.
**Authority:** user directive "yes, accept and go!" (2026-10-04) accepting
verdict A′ of `DETERMINATION.md` and authorizing option §6.1: E1–E6 as
regular (non-stop-gap) compiler work, first landing wave behind an opt-in
flag. **Parent dossier:** this directory (EVIDENCE-M2 conventions are the
normative source). **Scratch:** `SCRATCH/midnight-membership-re-2026-10-04/`
(read-only reference; M2 capture artifacts are the pinning source).

## Objective

CABOL's direct Midnight route emits map read / Member-check / insert with
the EXACT conventions compactc 0.31.1 emits (op tables
`SCRATCH/.../analysis/op-tables.{json,md}`; IR diffs `analysis/ir-diff-*`;
absent semantics `scenarios/s5-s6-ABSENT-SEMANTICS.md`), builds
transcript-bearing preimages, and un-gates map lookups behind real
completion gates — no upstream code changes.

## Lanes (ordered; each = Flash implementation cells + GLM-5.3 review + controller merge)

- **Lane M-S (scoping, GLM-5.3, read-only):** produce the implementation
  map: for each E-item, the exact modules/functions/line anchors to change,
  the wire-row vocabulary inventory (rows consumed by `exec_ir_emit.ml` and
  their producer), where `Expr_map_lookup` flows today, where the phantom
  hashtables (`direct_zkir_emit.ml:4134-4147`) feed the emitted JSON, the
  two known emission bugs' sites (per-generation output wires for unrolled
  inserts; DATA-valued map lowering — r4 REPORT), and the OCaml-side
  preimage construction site for E4. Deliverable: `LANES.md` in this dir.
- **Lane M1 (E1):** map-typed exec cells — `parse_compact_type` Map support
  (recursive key/value descriptors), map descriptor JSON (storage "Map" +
  key/value types per `analysis/info-diff.md`), MapInsert row mapping,
  state-array layout per compactc (one array slot per ledger field).
- **Lane M2 (E2+E3):** transcript op programs + IR public-input wiring —
  emit read/member/insert op programs into the runtime-driver artifacts;
  wire transcript outputs as public inputs in preimage order under the
  Lane S `transcript_binding_model` (`direct_zkir_emit.ml:4135-4141`);
  REPLACE the phantom-binding hashtables (4134-4147) with the real op
  wiring; member-guard-before-lookup lowering rule (absent reads abort);
  fix the two known emission bugs while there.
- **Lane M3 (E4):** preimage transcript builder — extend the OCaml preimage
  construction to full op lists (field_repr opcode table = ANALYSIS §2.2),
  `public_transcript_outputs` = popeq results in op order, keys as public
  inputs via Idx path field-reprs.
- **Lane M4 (E5):** replay bundles + goldens — positive replay JSONs for
  map surfaces; golden transcripts + IR pinned from the M2 capture;
  golden tests asserting our emitted op programs equal compactc's captures.
- **Lane M5 (E6):** un-gate honestly — replace phantom codes in
  `failure_surface_inventory.ml` (~556-557) with real completion gates;
  `CABOL_MIDNIGHT_MAP_READS=1` opt-in for the first wave (fail-closed
  default); diagnostics never claim official status without user sign-off.

## Gates (binding)

- `direnv exec . dune build -j 1 src/midnight` GREEN after every lane
  (build-dir lock is shared with gap-closure — retry on contention, never
  weaken).
- Midnight test suite green (`-j 1`, sequential OUnit; load < 40 for the
  heavy gate).
- GLM-5.3 fresh-context review per lane (reviewer ≠ author) before merge.
- Controller commits named paths only (`src/midnight/*`,
  `src/midnight_audit/*`, `test/midnight*`, this dossier dir). Never touch
  other campaigns' files (karda/pascard/cardalog/adabasic, gap-closure lanes).

## Provenance law

Implementation cells: GLM-5.3-Flash via dynamic workflows (bounded briefs
with exact anchors from Lane M-S's map). Reviews: GLM-5.3 fresh context.
Controller: scopes, reviews artifacts, merges serially, commits. Every
workflow script passes the GLM-5.3 script-review gate before submission.

## Corrections (Lane M-S, 2026-10-04 — controller-verified)

Per `LANES.md` (verified anchors + contradictions, spot-checked by the
controller):

1. Lane M1's cells work anchors in **`src/midnight/exec_ir_emit.ml`**
   (parse_compact_type :276-304, error :352, zero_value/resolve_initial
   :401-441, statement mapper :1136-1243, cells construction :1533-1687) —
   not `direct_zkir_emit.ml`.
2. Lane M2's runtime-driver artifact producer is
   **`src/midnight/midnight_js_package.ml`** (readProgram/writeProgram
   :243-303, publicTranscript :396-416, constructor :591-616), not
   `direct_executor_template.ml`. The map-lookup ir_source_ready decision
   is `direct_zkir_emit.ml` `lower_map_lookup_instruction` :8659-8781 +
   ready gate :12878-12890 (the failure_surface_inventory comment's
   backend.ml pointer is cosmetic drift).
3. The two known emission bugs are prescribed by **EVIDENCE-M1.md §4
   (:128-131)** and `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/REPORT.md`
   items 2–3, recorded OPEN in `lode/GAPS.md:28-34` — NOT the r4 REPORT
   (its map table is the blocked-state verification). Lane M2 briefs cite
   those.
4. **No OCaml ProofPreimage builder exists** (grep-verified: only the Rust
   `src/midnight_audit/proof_adapter`). Lane M3 therefore = extend the Rust
   adapter's preimage construction to transcript op lists (audit/verify
   side) + OCaml replay-bundle fields (`replay_file.ml` :1045-1111,
   :1684-1698) for the compiler side. DEETERMINATION E4's "OCaml mirror"
   wording is corrected by this note.
5. Member checks have **no IR statement and no wire row kind today**
   (`Midnight_ir.stmt` has MapInsert only; `direct_zkir_plan.ml` has no
   member row) — Lane M2 introduces the member op row / derived
   member-guard lowering per ANALYSIS §2.1.

Lane briefs are generated from LANES.md sections, not from the prose above.

## Lane booking (controller, 2026-10-04)

- **Lane M1 (E1): LANDED.** Implementation by Flash cell (run
  `dwfrun-8c4f822f`), controller diff/golden review, gates green: scoped
  build exit 0 (separate `_build-mre` dir — the shared `_build` was held by
  the parallel campaign's 47-min `dune test`, never signaled); full midnight
  suite 759/759 OK (855 s, OUNIT_RUNNER=sequential, incl. the lifecycle test
  and the exec/zkir cross-check after the controller removed the stale
  `map_insert_abi` skip entry). Fresh-context GLM-5.3 review (run
  `dwfrun-1a9daaca`, `SCRATCH/.../lanes/M1/REVIEW.md`): 11 checks verified;
  findings — F1 (medium): map-lookup keyWire uses raw payload + stale_subst
  only instead of the closure-prewritten input wire; path is unexercised
  (no map-read fixture yet) — **MUST-FIX in Lane M2** (M2/M4 briefs carry
  it). F2 (low): map-reference eval semantics defined in M2. F3 (low,
  DONE): SCHEMA.md extended with map descriptor/map-initial/query-map steps.
  F4 (low, DONE): keyWire added to the schema-invariant walker, test green.
  F5 (low): report wording noted. F6 (medium, process): the lane landed
  inside the parallel campaign's commit `e850b3a6e` (their broad staging
  swept the working tree; content byte-identical to the reviewed tree) —
  provenance recorded here; future lanes commit before review completes.
- **Lane M2 (E2+E3): NEXT.** Brief from LANES.md E2+E3 sections + F1/F2
  fixes + the two emission-bug prescriptions (EVIDENCE-M1 §4 /
  ledger-loop-demo REPORT / GAPS OPEN items).

- **Lane M2a (E2 part 1 + M1 F1/F2): LANDED** (commit `ec5544a48`, review
  run `dwfrun-86a4b30b` ACCEPT, 7 checks). JS executor builds the captured
  op programs byte-exact; map_read_js e2e family + suite :252 (insert
  round-trip, cross-circuit write-back, absent-read abort verbatim);
  760/760 suite green. Deferred: L2 map accessors (member/size/isEmpty —
  compactc emits them; our ledger() getters are scalar-shaped and fail
  closed) → fold into M2b or an accessor lane; L3 pre-existing
  currentPrivateState write-back gap booked.
- **NEXT: Lane M2b** (E3 + rest of E2): direct_zkir_emit transcript-binding
  IR wiring for map ops, replace the phantom hashtables (:4134-4202),
  member-check vocabulary decision, and the two emission bugs
  (EVIDENCE-M1 §4 / GAPS OPEN). Then M3 (E4), M4 (E5), M5 (E6).

- **Provenance incident (recorded both sides):** the M1 follow-up commit
  intended as a normal commit became MERGE commit `a948f1cb8` (the parallel
  gap-closure session's QR-pascard merge was mid-flight; my message + staged
  files landed on it). Content complete: SCHEMA.md +20, WO +24,
  test_midnight.ml keyWire +1 ride along with their pascard merge. The
  parallel session booked the same commit as theirs (their `ee4edbf3b`).
  Process rule adopted: before ANY git commit in this shared checkout,
  verify no MERGE_HEAD and no foreign staged paths; M2a+ commits
  (`ec5544a48`, `fd58a2c36`) are clean single-parent and scoped.

## Controller rulings before M2b/M3 (2026-10-05)

1. **Member vocabulary (M2b):** CABOL's source surface has no member-check
   construct today (Midnight_ir.stmt has MapInsert only; MAP-NAME(KEY) is the
   only map read). Ruling: M2b lands (a) the JS-side ledger() map accessors
   (member/size/isEmpty — compactc emits them as gather-side transcript-op
   accessors, op-tables rows), and (b) the mandatory absent-read fail-closed
   rule (already in the M2a executor). A NEW CABOL surface construct for
   member checks is a language-design decision for the user — NOT snuck in
   via a lane; recorded here as deferred.
2. **M3 scope (E4):** no Rust toolchain on this host (cargo/rustc absent,
   direnv flake either) — the audit-only proof_adapter crate cannot be
   built/tested here, and untested Rust will not land. M3 therefore lands
   the TESTABLE core: the OCaml field_repr opcode encoder (validated as
   golden tests against the M2 spike's real preimage artifacts under
   SCRATCH/.../smoke/ and scenarios/) + replay-bundle map fields in
   replay_file.ml. The Rust adapter extension is specced in LANES.md E4 and
   stays deferred until a Rust toolchain is available (or the user directs
   otherwise).

## Lane booking: M2b LANDED + routing deviation (2026-10-06)

- **Lane M2b LANDED** (commit `55e653e33`; review ACCEPT at
  `SCRATCH/.../lanes/M2b/REVIEW.md` — op fidelity group-for-group vs the
  decoded C1 reference, 24/24 deletion hunks accounted, digests recomputed,
  22 targeted cases; controller full-suite 764/764 green). Review minors
  deferred: .mli sweep of dead phantom exports; DEMO REPORT invariant-key
  leg; transcriptBound naming; reconstructed-report numeric fix (43 instrs/
  num_inputs 3). Provider incidents recorded: Flash stream stalls on the
  big wirer cell (twice), GLM-5.3 workflow-subagent stalls (twice incl. a
  4.5h zero-progress wedge); recoveries via AmendWorkflow (cache replays),
  a settings-only model switch, a split-into-smaller-cells amendment, and
  one controller-approved ACL exception for the digest pins
  (`dwfq-398dbec1-1`).
- **Routing deviation for M3:** the workflow-subagent path is provider-
  wedged (documented above) while the direct fresh-context Agent path on
  the same model completes reliably; M3's two sequential cells therefore
  dispatch directly with the gate-reviewed briefs from
  runM3-repr.workflow.ts. Same law otherwise: fresh context, reviewer
  never author, controller gates + review before commit.

## Lane booking: M3 LANDED (2026-10-06)

- **Lane M3 (E4 testable scope) LANDED** (commit `16fc4ec4d`; review
  REVISE→fix→ACCEPT at `SCRATCH/.../lanes/M3/REVIEW.md`). transcript_repr
  encoder (constants derived + pinned: C1 multisets exact, claims
  corroborate against the spike preimage bytes at magnitude<<2) + replay
  transcriptOps (validate-not-trust, new mismatch error code, absent =
  byte-identical fail-closed). Both majors from review fixed in-session
  (63-bit skip → full-width Z parse with charset-totality argument; single-
  byte leaf → Z-based byte-identical twins) + the wide/multi-byte
  round-trip test. Gates: FULL 773/773 sequential green. Dispatched via
  the direct-agent fallback per the recorded routing deviation (workflow
  path provider-wedged). Non-blocking minors booked: builder-leg wide
  case before E5; optional unconvertible→failure defense. Rust
  proof_adapter extension remains deferred (no toolchain; LANES.md E4
  spec). Remaining lanes: M4 (E5 replay bundles/goldens) and M5 (E6
  un-gating + opt-in flag).

## Lane booking: M4/M5 + WO-3b deferred items (2026-11-12)

Work order 3b (branch `midnight/map-m4-m5-20261112`, owned files only:
`src/midnight/direct_zkir_emit.{ml,mli}`, `src/midnight/replay_file.{ml,mli}`,
`test/golden/midnight/map_insert_abi/replay.valid.json`,
`test/test_midnight.ml`, this dossier file).

- **Prerequisite repair (pre-existing, required to build):** HEAD did not
  build. Commit `c76aa3076` added `?(ledger_v9) -> unit ->` to
  `Backend.official_replay_input_validation_json` without updating the 11
  call sites in `test/test_midnight.ml` (e.g. `:45640`). Fixed by appending
  the trailing `()` at all 11 sites (mechanical, no semantic change).
  `dune build -j 1 src/midnight test/test_midnight.exe` is green again.
  `src/midnight` callers (incl. `replay_file.ml`) already passed `()`.
- **M2b deferred item 1 (`.mli` sweep of dead phantom exports): DONE.**
  Removed `emit_map_lookup_selected_entry_commitment_assertion` and
  `emit_map_lookup_selected_value_membership_binding_assertion` (bodies +
  `.mli` declarations) and the three dead ctx fields they alone read
  (`map_lookup_selected_entry_commitment_indices`,
  `map_lookup_membership_proof_indices`,
  `map_lookup_selected_value_membership_binding_indices` — record fields in
  `.ml`/`.mli` + `Hashtbl.create` lines). Verified zero references in
  `src/` and `test/` before removal (the hashtables were created but never
  filled). `dune build -j 1 src/midnight` green. Still deferred (out of WO
  3b scope): transcriptBound naming, reconstructed-report numeric fix.
- **M2b deferred item 2 (`DEMO REPORT` invariant-key leg): DONE** via new
  focused test `test_midnight_map_insert_unrolled_perform_key_policy`
  ("map insert unrolled PERFORM key policy (Lane M2b)"). An unrolled
  `PERFORM VARYING` loop writing an invariant key lowers with no
  diagnostics, emits per-generation `balances@v1`/`balances@v2` wires with
  NO `official-duplicate-output-wire`, and the ir-source candidate is
  Ready with empty blockers. The same-key collision is instead governed by
  the duplicate-key policy: this compile's own proof output contract
  carries `reject-duplicate-normalized-map-output-keys-v1`
  (phase `proof-output`, 2 map writes), a synthetic same-key proof output
  is rejected with
  `official-proof-runner-output-duplicate-map-key:proof-output:mapLedgerWrites:balances`,
  and distinct keys validate (`proof-output-valid`). The distinct-keys leg
  uses two top-level disclosed inserts (the map_insert_twice shape):
  conditional keys inside unrolled loops still fail closed
  (`official-irsource-conditional-query-unlowered`) and `OCCURS` key tables
  are unsupported, so a distinct-keys-in-one-loop form is not expressible
  on the current direct path — recorded, not worked around.
- **M3 deferred item (builder-leg wide case before E5): DONE** via new
  test `test_midnight_map_lookup_builder_wide_claim`
  ("M3/replay builder wide Uint64 claim matches Transcript_repr (Lane
  M3)"). `Replay_file.map_lookup_transcript_replay_input_for` with claimed
  `"18446744073709551615"` (2^64-1) and asymmetric
  `"12345678901234567890"` (pins byte ORDER, not just width): the
  transcriptOps popeq result leaves equal the independently computed
  minimal little-endian magnitudes, the parsed program equals
  `Transcript_repr.map_read_program` over the ABI cell/key, and both
  bundles validate cleanly (`replay_input_valid`, `transcriptOpsStatus`
  `validated-map-read`).
- **M4 (E5 positive map-insert replay bundle & golden): DONE.**
  New `test/golden/midnight/map_insert_abi/replay.valid.json` (valid
  `entryArguments` for `update_balance`: 32-byte `account_key`, integer
  `new_balance`; empty `ledgerSnapshots`/`witnessReturns`) plus
  `test_midnight_map_insert_positive_bundle`
  ("M4/map_insert positive bundle validates (Lane M4)"), asserting
  `replay_input_valid = true` via
  `Backend.official_replay_input_validation_json` against the live direct
  ABI. `map_insert_abi` now mirrors `map_read_js` (valid + malformed).
- **M5 (E6 un-gating + opt-in flag): COMPLETE per prior commits,
  verified present** — no new change in this work order.
  `4918b5eb80` + `674f84b6bb` are ancestors of HEAD; the phantom
  `membershipProofBound=false` /
  `selectedValueMembershipBindingBound=false` codes are gone from
  `failure_surface_inventory.ml`, replaced by the `emitter-map-blocked`
  row (real C1 admission/refusal codes, `Covered`, `CABOL_MIDNIGHT_MAP_READS=1`
  opt-in, explicit no-qualification scope). Map promotion stays fail-closed
  by default (e.g. the product CLI still refuses unflagged map circuits).
- Gates: `dune build -j 1 src/midnight test/test_midnight.exe` green; the
  3 new tests plus the neighboring map/transcript/freeze suites pass
  (sequential OUnit, focused runs; the `map-read-js executor` case skips —
  `build/midnight-direct/executor/node_modules` not installed, pre-existing
  environmental skip).
