# EVIDENCE — generated-model-positive-renderers root-cause (LENGTH OF immediate)

**Date:** 2026-10-02 · **Lane:** LANE 6 of the flip+verify campaign ·
**Implementor:** mus · **Controller:** kimi · **No commits.**

**Verdict: STALE EXPECTATION — fixed on the correct side; property
green. PLUS one required flip-fallout pin (comparison property) and
one STOP-and-report second independent cause (replay-schema).**

## 1. Failing expectation vs actual (Mission 1)

- Failing expectation (`test/property/test_generated_properties.ml:7436`,
  `midnight fixed-byte LENGTH OF renderer length official immediate`):
  `"op": "load_imm", "imm": "0000000000000020"` (big-endian 32).
- Actual (dumped via temporary assert instrumentation, since reverted):
  `"op": "load_imm", "imm": "2000000000000000"` (little-endian 32),
  plus `"imm": "01"` guards. Exact bytes in
  `build/renderers/` notes; the dump file itself was `/tmp`-local.
- The sibling branch (:7435, vector-length model) expects
  `...0003` (BE 3); actual is `0300000000000000` (LE 3) — same drift.

## 2. Root cause: STALE EXPECTATION (producer correct)

Three independent authorities agree the renderer (LE) is right and
the expectation (BE) is wrong:

1. **Pinned upstream decoder** (`implementer/midnight-r4/upstream/
   ledger/zkir/src/ir.rs`): `LoadImm.imm: Fr` deserializes via
   `field_deser` = `Fr::from_le_bytes`. A BE `0000000000000020`
   would parse as 0x2000000000000000 (wrong length, catastrophic);
   LE `2000000000000000` parses as 0x20 = 32 (correct).
2. **The renderer's own contract** (`src/midnight/direct_zkir_emit.ml:4006`):
   "load_imm hex parses via Fr::from_le_bytes (zkir-wasm), so integer
   immediates must be little-endian. Big-endian here would misparse
   (e.g. u64 1 as 2^56)". `emit_uint64_imm` pads to 8-byte LE.
3. **OUnit pins** (`test/test_midnight.ml:2026-2097`): minimal
   single-byte immediates (`30`, `0C`, `91`, ...) — LE-consistent
   (single bytes are endian-neutral, which is why OUnit stayed green).

**Bisect (commit-level):**

- `05ba5618b` (2026-07-06, "test(midnight): generate length replay
  ownership"): introduced the BE expectation `0000000000000020`.
- `2a4e131b5` (2026-10-01, "midnight: Lane S circuit-shape
  conformance"): flipped `decimal_to_fixed_width_bytes` from
  prepend-digits + leading-zero-pad (BE) to append-digits +
  trailing-zero-pad (LE) — correctly per `from_le_bytes` — WITHOUT
  updating the property expectation. (The WO's "Lane X" candidate
  is close; the actual commit is Lane S.)
- The expectation passed pre-Lane-S (renderer emitted BE then) and
  broke at Lane S; OUnit stayed green because its pins are
  single-byte (endian-neutral). No producer/golden/pin moves needed.

## 3. Fix (expectation side) + regression pin (Mission 3)

`test/property/test_generated_properties.ml` only:

- Re-pinned both immediates to LE (`0300000000000000`,
  `2000000000000000`) with a contract comment citing Lane S
  `2a4e131b5` + `Fr::from_le_bytes` (so the next reader knows WHY
  LE, preventing silent re-drift to BE).
- No producer change (producer correct per §2).
- R11-shape regression pin: this property is a FIXED (non-iterated)
  assertion bundle — `assert_generated_model_positive_renderers ()`
  runs deterministically on every harness invocation, independent of
  seed/count — so the corrected assertions ARE the pin (R11's
  "executes explicitly, independent of seed/count" in this property's
  native shape). Negative control: the BE prediction fails in the pin
  at default seed (the as-found state, reproduced before the fix).
- Byte-string immediates in the same property (`4142434445`, `2D`,
  `4142` — ASCII content order, not integers) are unaffected by the
  integer-endianness flip and pass.

Verification: `generated-model-positive-renderers` ok at default AND
at explicit `--seed 51888` (identical fixed bundle both ways).

## 4. Required flip-fallout pin (same file, found while verifying)

Unmasking renderers revealed `midnight-direct-comparison-machine-schema`
failing (`disclosed-bytes-missing-managed-proof-reference compiled
with errors`). Dumped errors: `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-
AVAILABILITY` + `...-FAILED` — the environmental gate error, because
`compile_direct_comparison_scenario` uses the default backend (now
direct post-flip) and asserts `has_errors = false`.

- Proven flip fallout: temporarily reverting the default to managed
  makes the property pass (ok at iteration 118); restoring the flip
  re-breaks it. (An earlier stash-based control was VOID — the
  controller had already committed the flip, so there was nothing to
  stash. Recorded honestly; the edit-based control supersedes it.)
- Fix (LANE-1 shape, same as the ~50 `test_midnight.ml` pins):
  `~backend_mode:Compact_managed_zkir` on both comparison compile
  calls. Semantically correct: the scenarios exercise the managed
  leg (fake compact tool) either way.
- Masked since the flip (and since 2026-10-01 behind the renderers
  abort before that).

## 5. STOP: second independent cause (WO STOP rule invoked)

With renderers + comparison fixed, the full harness reaches
`midnight-proof-runner-replay-schema` iteration 72, scenario
`verified-ledger-vector-success`: "compileResult.hasErrors expected
false but got true". Dumped errors: the environmental gate pair
(AVAILABILITY + FAILED) despite full mock delegation configs (fake
serializer/proof-tool/runner) that the scenario expects to satisfy
the gate (`scenario_official_success = true`).

- Proven pre-existing AND independent: fails identically with the
  old lexer (lexer-revert control, byte-exact restore verified),
  with LANE 5+6 changes stashed, and with/without the flip pin (it
  pins direct explicitly + mocks). Not caused by any flip-campaign
  lane. Masked since ≤2026-10-01 (never reached: renderers abort
  hid it, then comparison fallout hid it).
- Per the WO ("second independent cause → STOP with a ranked suspect
  list"), I STOP here — no weakening, no speculative fix.

**Ranked suspects for the follow-up WO:**

1. **Mock-delegation drift (prime):** the fake configs no longer
   satisfy a gate link — suspect a recently-added link (digest
   binding? tightened lifecycle check?). Evidence: gate FAILED with
   full mocks; NO validation errors in the dump (only the two gate
   diagnostics), so the program itself is clean.
2. **Scenario-program drift:** the generated
   `verified-ledger-vector-success` program trips a NEW validation
   refusal — DISFAVORED (no validation diagnostics in the dump, but
   re-check when the mocks are refreshed).
3. **Environmental dependency:** a PATH/network input the mocks don't
   cover — DISFAVORED (sibling mock scenarios 0–71 pass in the same
   environment).

Full-harness-green acceptance: BLOCKED on this follow-up (plus any
further masked failures behind it). This lane delivers renderers
green + comparison green + the ranked list.

## 6. GAPS.md (Mission 4)

The `2026-10-01 property harness — generated-model-positive-renderers
...` entry → RESOLVED by this lane (done in `lode/GAPS.md`, R11
resolution shape). The replay-schema second cause is recorded HERE
(§5) for controller triage — no new GAPS entry written unilaterally.

## 7. Honesty ledger

1. Temporary debug instrumentations (assert-haystack dump,
   diagnostics-printing failwiths) were all REVERTED — final diff is
   exactly the re-pin + comment and the two managed pins + comment
   (21 diff lines, verified).
2. The void stash control (§4) is disclosed, not hidden; the valid
   edit-based control supersedes it.
3. Controller commits landed mid-lane (LANEs 1–5 + W7 work); my
   remaining uncommitted footprint is this test file + dossier only.
   Other worktree modifications (examples/*, migration-ledger.json,
   `src/cps/optimize.ml` UU) are other sessions' — untouched.
4. `migration-ledger.json` untouched. No commits.
