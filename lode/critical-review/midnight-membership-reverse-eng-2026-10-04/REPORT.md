# REPORT — map-membership reverse engineering (Lane MRE) — Phase M2 + determination

**Date:** 2026-10-04 · **Controller:** GLM-5.3 (session) · **Mechanical
cells:** GLM-5.3-Flash (runs `dwfrun-1002cc8c` capture, `dwfrun-bd122901`
verification) · **Dossier:** this directory · **Scratch:**
`SCRATCH/midnight-membership-re-2026-10-04/` (304 files, sha256-inventoried).

## Determination

**A′ — official map reads for CABOL's direct route are achievable with
emission-side engineering only** (full spec: `DETERMINATION.md` §2, items
E1–E6). No upstream patch. No private encoding: the mechanism to replicate
IS the official one (public transcript ops + public inputs + on-chain
replay) — the same mechanism our scalar reads already use officially.

## The five strongest evidence pointers

1. **The op conventions, byte-exact** — `SCRATCH/.../analysis/op-tables.{json,md}`
   (28 gather blocks, independently re-extracted by the verification run,
   0 unparsed ops): map read = `dup; idx(field); idx(key-as-value);
   popeq{cached:false}`; member = `dup; idx(field); push(key); 'member';
   popeq{cached:true}`; insert = `idx{pushPath}; push; push; ins; ins(cached)`;
   absent reads ABORT (`scenarios/s5-s6-ABSENT-SEMANTICS.md`).
2. **The chain-enforcement proof, dynamic** — `smoke/gather.mjs` replay
   controls + `scenarios/s2/replay-controls.log` (re-run and reproduced
   verbatim by the verification run): honest replay OK; wrong claimed value
   THROWS `mismatch ... read`; absent THROWS `expected a cell, received null`
   (= on-chain `ReadMismatch`, `result_mode.rs:47-59`).
3. **The enforcement-surface matrix** — `SCRATCH/.../proofs/http-log.txt`
   (+ EVIDENCE-M2 §1 table): honest read/insert/guarded-insert all
   /check+/prove 200 (2940-B versioned proofs); internally-inconsistent lie
   → 400; fully-consistent read lie → 200 (guarded only by chain replay);
   member-claim lie → 400 (in-circuit assert).
4. **The preimage carries no membership data** — EVIDENCE-M2 §0.6: the
   /prove body's ProofPreimage has exactly the seven upstream fields
   (`transient-crypto/src/proofs.rs:697-729`); key + claimed value ride the
   public transcript; no map root, no Merkle path, anywhere.
5. **Our gap is precisely located** — golden map circuit `unavailable:
   unknown-compact-type Map<Bytes<32>, Uint<64>>`; emitter already has the
   Lane S transcript-binding model (`direct_zkir_emit.ml:4135-4141`); proof
   adapter builds transcript-less preimages (`lib.rs:850-852`) → E1–E6.

## STOP conditions

- **Soundness alarm: NONE.** No wrong-or-empty-claim map proof verified
  against real state at any point (the opposite: every replay control
  threw on mismatch).
- compactc failures: none beyond budget (C3 fixed on attempt 2/3; the
  attempt-1 error text lived in the GC'd Run A journal — see EVIDENCE-M2 §1
  note and §2 item 7 — `compile-attempts.log` holds the successful pass).
- No src/ or upstream edits were needed or made. Writes stayed in the
  dossier dir + scratch. No git mutations. Proof-server containers stopped
  when idle (smoke probe + Run A's, both verified stopped).

## Confidence + weakest link

**Confidence: high** on the verdict (three independent lines: M1 static
upstream trace, controller prototype, workflow capture + fresh-context
verification; the mechanism is uniform across all of them). **Weakest
link:** the mapping between ZKIR IR instruction structure and the
transcript op encodings is verified END-TO-END (our preimages pass /check
against compactc's keys) but not BLOCK-BY-BLOCK — the load_imm↔opcode table
is grounded for 9 of ~11 observed constants (EVIDENCE-M2 §4.1), and no
stack-keyed `Idx` path was exercised by the minimal contracts (§4.3). Both
close automatically when E3 lands (golden tests pin the full emitted IR).

## Process notes (for the record)

- Every flash-produced artifact passed a GLM-5.3 fresh-context verification
  cell before entering EVIDENCE-M2; both workflow scripts passed a
  GLM-5.3 script-review gate before submission (the gate caught a
  deterministic macOS-uptime regex blocker, an evidence-clobbering
  verification brief, and a brittle bash-gate wiring).
- One off-scope write occurred during the capture window: the first
  EVIDENCE-M2.md draft was deleted from the dossier dir (~13:39) and
  reconstructed from controller context (noted in the file header; the
  scratch artifacts + journals are the ground truth). All other writes
  respected scope.
- Controller escalations/decisions: `dwfq-1002cc8c-1` (absent-read bodies
  unbuildable by design — recorded as semantics, not failure).
- Final dossier review (run `dwfrun-b86aeab7`, GLM-5.3 fresh context,
  `SCRATCH/.../reviews/final-review.md`): **ACCEPT** — 14 spot-checks all
  verified, verdict-letter reasoning independently endorsed ("A′ stands;
  nothing in the pack argues for B or C"), 4 minor transcription findings,
  all applied (C0.read instruction count 20; rule-citation drift note;
  absent-read §5 rewording; C3 fix-round evidence wording).
