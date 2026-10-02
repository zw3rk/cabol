# CONTROLLER-VERIFY — Lane A: pure-circuit fail-closed (compactc parity)

Controller: kimi. Date: 2026-10-03. Scope: independent verification of
mus's Lane A delivery against WO
`lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/WORK-ORDER.md`
before commit. Mus made no commits; all verification below is the
controller's own (diff reads, own compiles, own suite run).

## 1. Production diff audit (`git diff src/midnight/`) — PASS

- `direct_zkir_emit.ml`: Ready flip keyed on
  `platform_unprovable = not uses_ledger_wires`;
  `ir_source_blockers = ["official-irsource-pure-circuit-platform-unprovable"]`
  when flipped. `ir_source_json`/`ir_source_text`/`ir_source_map` KEPT —
  text IR stays emittable, only the Ready claim flips (WO decided
  shape). Upstream mechanism cited in-comment (construct.rs transcript
  collection, ir_vm.rs PiSkip). Blocker-string deviation (WO proposed
  `midnight-pure-circuit-…`, shipped `official-irsource-…`) confirmed
  forced by the MZK-N stable-token guard; accepting a second namespace
  would have weakened that guard — correct call, ACCEPTED.
- `backend.ml`: package `pure`/`proof` flags derived from the manifest's
  proof-surface root (`Direct_zkir_boundary.proof_surface`); unknown
  circuit names fail closed to `"impure-witness-runtime"`
  (neither-pure-nor-provable). Fail-closed default ✓.
- `midnight_js_package.ml/.mli`: `__cabolCircuitFlags` baked into
  index.js; external `loadExecIr` callers without it default
  `provable={}` (fail-closed) with documented legacy-total `impure`
  exception (R7 harness reads only `circuits`, unaffected).
  `circuits` total; `impureCircuits` excludes pure; `provableCircuits`
  only provable; `pureCircuits` exports witness-free pure fns (exact —
  pure never touches witnesses). Executor digest re-baked (contract.mjs
  changed). Stale "no exec-IR purity signal exists" comment swept.
  contract-info.json rows gain `pure`/`proof`. ✓
- `replay_file.ml/.mli` (416 lines): TABLE-ONLY change. New
  `proof_runner_pure_blocked` constructor (uniform blocked shape;
  3-field missing-digest variant with inputs, 5-field for
  static-readiness); 88 pure expectations converted; 12 runner-stage
  expectations switched to DISCLOSED-LEDGER-WRITE-OFFICIAL with codes
  preserved; ledger expectations (READ-ONLY-*, MAP-LEDGER-WRITE,
  bulletin) untouched; `verified-ledger-vector-success` (Lane B's
  iter-72 frame) byte-untouched. Filtered diff scan: zero lines outside
  constructor calls/strings/comments — the validator LOGIC
  (`proof_runner_raw_expectation_matches`) is unchanged. ✓

## 2. Flagged re-pin classes — all adjudicated HONEST

1. Replay-section omissions (`assert_contains` → `assert_not_contains`
   on replayInputSectionShapeStatus/Shapes): pure-blocked artifacts omit
   proving-tool sections; checks inverted to pin the omission, not
   deleted. ✓
2. Polarity inversion sweep: `rawZkirEmitted: false` correctly asserted
   PRESENT (mus caught its own over-flip mid-lane, visible in pane
   history). ✓
3. `missingDigestFields` [] → non-empty: omitted digest fields honestly
   recorded as missing for pure-blocked artifacts (3-field with-input /
   5-field no-input variants in replay_file.ml table). ✓
4. §4.3 ReturnValue-defect integration DELETED: verified the 5 stable
   codes + ambiguous/ref metadata fragments are re-pinned verbatim in
   new unit test `test_midnight_proof_output_validates_return_value_defects`
   (test/test_midnight.ml:21227, registered :73693). Unreachability
   claim sound: pure blocks before output validation; no ledger circuit
   has return outputs. Codes preserved exactly. ✓
5. versionProbe command-summary restructure: original execution battery
   kept VERBATIM in the else branch; blocked branch asserts
   planned-not-executed with equal rigor (assert_null on digests/codes).
   Strengthening, not weakening. ✓
6. replay_file.ml production validator: see §1 — table-only. ✓

## 3. Independent compiles (controller's own, this host) — PASS

- Pure: `cabol compile --midnight-backend official-direct-zkir
  examples/midnight/r7_dyn_until.cabol` → exit 1 (fail-closed),
  `proofSurface: "pure-runtime"`, `officialZkir: false`, blocker string
  present in 3 artifact files, ZERO keys/zkir/bzkir files emitted,
  gate chain fails loudly (MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED). ✓
- Ledger: `privacy_bulletin_board.cabol` → `proofSurface:
  "provable-zkir"`, NO purity blocker anywhere in artifacts; its gate
  failure is environmental (serializer toolchain absent on this host —
  identical to pre-Lane-A behavior). Classification unaffected. ✓
- Scratch artifact dirs removed after inspection (they were gitignored;
  `--output-dir` is batch-only — artifacts land next to sources).

## 4. Controller's own suite run

`OUNIT_RUNNER=sequential dune exec -j 1 test/test_midnight.exe`
(log /tmp/kimi-laneA-verify-suite.log): **759 tests, OK, exit 0**
(1164.28s, controller's own run on the final tree).

Mus's own gates (EVIDENCE §7): two full clean runs 759 OK exit 0
(955.93s / 1255.16s; one non-reproducing flake recorded honestly);
final-tree reruns of test 36 / M4b / MZK-N guard exit 0; property
harness fast@24 60 oks, schema@59 60 oks, replay-file 120/120,
`cabol replay` 120/120, direct-comparison 18/18, invalid 122/122.

## 5. Lane B handoff notes (accepted, with one reconciliation task)

- Mus's courtesy check: iter-72's scenario (seed 76,
  Verified_ledger_vector_success) carries structural blockers
  (`type-unsupported`, `vector-return-length-missing`,
  `wire-memory-unbound`) and NO purity blocker — flip never fired.
  TENSION with L6 dossier (which recorded ONLY the environmental gate
  pair, no validation errors): Lane B must reconcile whether the
  structural blockers surface at a different phase than L6 inspected,
  and re-rank suspects accordingly (scenario-program drift may promote
  over mock drift).
- Scenario indices unchanged (verified in replay_file.ml diff —
  iter-72's expectation row untouched). ✓
