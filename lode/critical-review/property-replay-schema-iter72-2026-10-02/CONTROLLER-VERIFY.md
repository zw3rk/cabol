# CONTROLLER-VERIFY — Lane B: replay-schema iter-72 (Lane S emitter regression + amendment)

Controller: kimi. Date: 2026-10-03. Scope: independent verification of
(a) mus's convicted root-cause (honest STOP, WO mission 3), (b) the
controller-approved amendment, (c) the full acceptance battery. Mus
made no commits; everything below is the controller's own work unless
cited.

## 1. Conviction verification (pre-amendment, done before sign-off)

- **Own RED repro at HEAD:** `--seed 76 --count 1` narrow repro fails
  identically (`verified-ledger-vector-success` hasErrors=true; pin
  `static-readiness` ok). ✓
- **Blame:** `git log -S transcript_binding_model --
  src/midnight/direct_zkir_emit.ml` → exactly ONE introducing commit,
  Lane S `2a4e131b5`. ✓
- **Mechanism sites read and confirmed:** scalar-only
  `field_byte_widths_for_type` (:2505); type-string-only
  `transcript_query_widths` (:12486) with its three call sites
  (prologue Q_read/Q_witness, epilogue Q_write); the init-skip guard
  (:5101-5106) blaming to Lane S; the existing vector-aware helper
  (`wire_vector_field_byte_widths` / `vector_field_byte_widths`). ✓
- **Reconciliation (controller-directed):** L6's dump (compile
  diagnostics: gate pair only) vs mus's courtesy probe (candidate rows:
  structural blockers) — both true, different phases; L6's "program is
  clean" was an over-read of a diagnostics-only dump. Suspects
  re-ranked: Lane S regression CONVICTED, mock drift DEAD (identical
  mocks pass the scalar sibling), environmental disfavored. ✓
- Mus's §9 self-correction (wire_widths masked, not load-bearing;
  first-error-wins + defer) accepted as more precise than its §3 — and
  shape (a) kept as defense-in-depth.

## 2. Amendment diff audit (`git diff src/midnight/direct_zkir_emit.ml`) — PASS

Exactly the approved shape, nothing more:
`transcript_query_widths_for_wire` = scalar first via
`transcript_query_widths`; on failure, vector-typed gate +
`wire_by_id_tables` lookup + `wire_vector_field_byte_widths`; scalar
reason kept on every failure path (missing wire, missing occurs,
unsupported element). Wired at prologue `Q_read`, prologue
`Q_witness`, epilogue `Q_write` (`_circuit` un-ignored). Shape (a)
kept in `wire_widths`. **Invariance holds by construction:** scalar
queries take the identical first branch; emitted ops/layout algorithm
untouched; only previously-blockered vector queries newly bind. No
LANEB/LANEA temporary markers anywhere (grep-verified 0).

## 3. OUnit regression pin audit (`git diff test/test_midnight.ml`) — PASS

New minimal `READ-ONLY-LEDGER-VECTOR` program (OCTET-VECTOR OCCURS 3,
GOBACK RETURNING the vector) + replay input + fake runner, compiled in
the external-proof-tool lifecycle test with `expect_official_success`.
Pins: promoted text+binary, proof-runner succeeded-verified,
`officialIrSourceJsonCandidateReady: true`, `Blockers: []`,
`NumInputs: 0` (Lane S transcript-leg semantics, comment-explained),
`ledger-read-public-input` binding, per-element chunking
`[1, 31, 1, 31, 1, 31]`. Additions only — no existing check touched.
This is the unit lock for the regression that escaped 2 days because
only the long property covered it.

## 4. Controller's own acceptance runs

- Long profile replay-schema `--count 118` (seed 0xCAB0, own run,
  log /tmp/kimi-laneB-verify-long118.log): **119 ok lines, 0
  GENERATED-PROPERTY-FAILED, exit 0** — iteration 72
  (`verified-ledger-vector-success`) green, iterations 70–73 confirmed
  green around it.
- Full midnight OUnit suite (own run, direct exe with
  OUNIT_RUNNER=sequential, log /tmp/kimi-laneB-verify-suite.log):
  **759 tests, OK, exit 0** (1048.82s).

Mus's observed results (EVIDENCE §10): seed-76 green; seeds 4/74
byte-identical; long profile 119 oks zero failures + index-99 probe
green (all 119 indices); suite 759 OK (golden/digest assertions hold —
no green output moved); full property harness green (compiler
properties, fast-24 60 oks, midnight trio 73 oks, replay roundtrips
120/18/122 exact).

## 5. GAPS + docs

Iter-72 entry → RESOLVED with the full honest history (verdict →
scope-STOP → amendment). Controller edits on merge: header names the
dossier instead of a commit hash (amend paradox), amendment bullet
dated 2026-10-03. Newly-reachable-emission validation net recorded in
EVIDENCE §10 (schema + replay-file + lifecycle mocks; proof-server
/check stays environmental, same as all direct-route artifacts).
