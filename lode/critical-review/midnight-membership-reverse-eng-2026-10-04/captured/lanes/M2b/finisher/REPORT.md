# Lane M2b / finisher — complete the transcript cell's phase-2 work

**Date:** 2026-10-05 · **Cell:** finisher (m2b-finisher). The wirer
(transcript) cell landed the emit-side core and stalled before any
test/registration/report work; this cell surveyed the landed core
(`transcript/REPORT.md`, reconstructed), applied the phase-1 handoffs,
registered + authored the two families, regenerated the lane-affected
goldens, and ran the verification suites.

## Controller-approved ACL exception (recorded per approval)

`src/midnight/midnight_js_package.ml` is outside this cell's ACL
("landed cells own it; escalate if it needs more work"). Work item 3
requires applying the accessor cell's digests to
`executor_source_digests` (that file, :966-974) — the package suite
asserts module-list == test-pin-list, so it cannot go green otherwise.
Escalated and **approved**: "apply exactly the three verified sha256
string substitutions … nothing else in that file". Applied values
(each independently recomputed this session by an OCaml scratch exe
hashing the module's own `executor_sources` —
`transcript/digest_probe.exe`, values match the accessor REPORT §2d):

- descriptors.mjs `5720b3c61c83142c93937a7401f011f646afb68a6a3a1009d00a2c5cc59d8ed9`
- runner.mjs      `af4e9e7849bf2322a4f30516f410b78be0dd01f0ec8d8bf653bf0409dcf45ed4`
- contract.mjs    `e8e56e390aa050dbd6c27e3b1c2de21994f8574968094e118a506acd406f23de`

`git diff` on the file shows exactly 3 changed lines (the pin list) on
top of the accessor cell's own diff.

## 1. Survey of the landed core (work item 1)

Written as `../transcript/REPORT.md` (marked "reconstructed by finisher
cell — wirer stalled"). Sources: the working-tree diff
(`git diff --numstat`: emit +497/-684, draft +35/-9, js-package
+155/-12), phase-1 reports, and fresh renders via the wirer's own
scratch harness `../transcript/render_one.exe` (rebuilt this session,
exit 0; NOT the test binary). Headlines:

- **Readiness flip:** `map_read_js/read_balance` renders
  `"officialIrSourceJsonCandidateReady": true` (was blocked on the E6
  semantic blockers); `insert_and_read` fail-closes on
  `official-irsource-query-order-interleaved` (read-after-write).
- **Map read op-immediate sequence** (rendered, `read_balance`):
  `load_imm 30` (dup) / `00,01,01 → 50` (idx cell path) /
  `01,20 → 50` (idx key-as-Value, 32-byte key) / `01,08 → 0C` (popeq,
  8-byte claimed result), with declare_pub_input/pi_skip groups in op
  order (key fields then result fields).
- **Map insert op-immediate sequence** (rendered,
  `map_insert_twice/update_balance`, emitted once per generation):
  `70` (idx{pushPath}) / `10` (key push) / `11` (value push) / `91`
  (ins) / `A1` (ins cached).

## 2. Family registration (work item 2)

- `src/midnight/mzkr_readiness_inventory.ml`
  `supported-source-shapes`: added `golden:map_data_insert` (before
  `map_insert_abi`) and `golden:map_insert_twice` (after it) — sorted
  position. Required by `MZK-R readiness live pins`, which asserts the
  matrix list equals the on-disk golden corpus (the two fixture dirs
  already existed on disk from the bugs cell).
- `test/test_midnight.ml` `midnight_exec_families`: added
  `map_insert_twice`; `map_data_insert` after `map_read_js` — the
  exec-goldens / schema-invariants / crosscheck loops now cover both.
- `midnight_exec_crosscheck_skipped`: removed
  `("map_read_js", "read_balance")` (now Ready — the lock applies and
  holds); added `("map_data_insert", "update_registry")` with the
  DATA-identity blocker rationale; updated the `insert_and_read`
  comment to the real blocker (query-order-interleaved).

## 3. Digest application (work item 3)

- `midnight_package_executor_pins` (test): the three values above,
  with provenance comment.
- `executor_source_digests` (module): applied under the recorded
  controller approval (see top).
- Verification: `../transcript/digest_probe.exe` (OCaml sha256 over the
  module's own `executor_sources`) printed exactly the three accessor
  values. A first python-based extraction disagreed; the OCaml oracle
  is authoritative and matches the accessor cell — the python method
  (not the bytes) was wrong.

## 4. Family tests authored (work item 4)

- ABI goldens in the `map_insert_abi` pattern:
  `test_midnight_map_insert_twice_abi_matches_golden`,
  `test_midnight_map_data_insert_abi_matches_golden` (suite labels
  "map insert twice ABI matches golden (Lane M2b)" /
  "map data insert ABI matches golden (Lane M2b)").
- `test_midnight_map_insert_twice_versions_per_generation` — asserts
  per-generation wires: draft `valueVersioning.versioned =
  [("balances", 2)]`, `blocked = []`, wireTable carries
  `balances@v1`/`balances@v2`; official text Ready with empty blockers
  and NO `official-duplicate-output-wire` anywhere; the candidate emits
  exactly one `ins` (`imm 91`) + one cached `ins` (`imm A1`) per
  generation. Draft marker pre-verified via `../transcript/draft_one.exe`
  on the same inline source (`versioned [{"balances",2}], blocked [],
  wires balances@v1/@v2`).
- `test_midnight_map_data_insert_field_widening` — asserts BUG-2's fix:
  `official-irsource-map-insert-value-type-unsupported` (and key
  variant) ABSENT; the honest residual blockers PRESENT
  (`official-irsource-data-boundary-semantics-not-lowered`,
  `official-irsource-map-transcript-value-unbound`); candidate
  not-ready. Matches the rendered state (also
  `official-irsource-type-unsupported` renders — pinned via the
  not-ready assertion + the two named tokens).

## 5. Golden regeneration (work item 5) — see `goldens/JUSTIFICATIONS.md`

Scoped sequential runs (exact commands in §8): exec write created the
two new `contract.midnight-exec.json.golden`; ABI write created the two
new `contract.midnight-abi.json.golden`; package write refreshed
`package.index.js.golden` + `package.contract-info.minor1.json.golden`
for `privacy_bulletin_board` + `pure_hash_commitment` (accessor code in
the bundle + executor digest bump). Beyond the env-var families (all
diffs saved under `goldens/`):

- `map_insert_abi` bzkir goldens (minor0 + minor1) regenerated via
  scratch `../transcript/bzkir_write.exe` (the test's exact byte path:
  official-text candidate text → `Zkir_binary_emit.serialize_json_text`);
  sha256 pins updated in `midnight_bzkir_pinned_digests`
  (minor0 `3bae38a3a8a04c23751d8d49f71ab3b3c61d9e27da1e813af35a4491cdb23608`,
  minor1 `aa22c13323e5f90589d06d3484c394472e71d78f6836ef5e8f8d56f63531ffd5`).
  Reason: single disclosed inserts now lower transcript-bound (no legacy
  adapter-grouped key/value proof outputs).
- Three MZK-P fixtures (`mzk-p-map-abi-contract`, `mzk-p-map-proof-spoof`,
  `mzk-p-map-lookup-fail-closed`) — pinned
  `artifactDigests.officialDirectMapLookupEvidence` moved to
  byteLength 65935 / sha256 `4a6557011ee391d72e94651f3dc898a9c4167685da8a9a53c6e423efb3707afc`
  (evidence artifact now embeds the Ready candidate; old phantom fields
  retired). Independently recomputed via scratch
  `../transcript/evidence_digest.exe`
  (`Replay_file.ledger_map_lookup_artifacts`); all three fixtures replay
  `ok … exactReplay=1` via `_build-mre/default/src/cabol.exe replay`.
- Byte-stability verified: `git status test/golden/midnight` shows ONLY
  the 9 goldens above + the 2 new family dirs (no existing exec/ABI
  golden moved).

## 6. MZK-K suite semantics (work item 5, honest adjustment)

The "map membership stays blocked (MZK-K)" era ended for the EMIT side:
a disclosed ledger map read is now transcript-bound. Adjustments (noted
for the review as instructed):

- Suite label renamed: `map membership stays blocked (MZK-K)` →
  **`map membership replay policy (MZK-K)`** (test paths shift:
  `Midnight backend:6:map membership replay policy (MZK-K):*`).
- Test renamed: `MZK-K map lookup emitter stays not ready` →
  **`MZK-K map lookup emitter binds transcript read (M2b)`**
  (`test_midnight_map_lookup_emitter_stays_not_ready` →
  `test_midnight_map_lookup_emitter_binds_transcript_read`); it now pins
  Ready + candidate present + the transcript evidence fields + the
  unchanged duplicate-KEY policy surface, and keeps the single-
  map-lookup-instruction (no per-entry unroll) pin.
- **Still holding unchanged (verified green this session):**
  `MZK-K map replay rejects duplicate keys`
  (`official-proof-runner-replay-duplicate-map-key` at the input
  adapter) and `MZK-K map replay failure blocks runner invocation`
  (runner uninvoked, named status
  `proof-runner-replay-input-validation-failed`). The key-sensitive
  duplicate-KEY policy is backend-level and untouched by the lane.

## 7. Other shifted pins outside the ask's target list (all lane-affected, all fixed + green)

The pre-edit full run (`/tmp/m2b-fullrun-before.log`, 760 tests, 17 min)
enumerated exactly 14 failures; beyond the target suites and the items
above, these were also honestly re-pinned:

- `FU1 map handle blocked` → **`FU1 map inserts version per generation`**
  (the bugs cell's predicted flip: `versioned [(balances,2)]`,
  `blocked []`, `@v` wires present).
- `CLI summary projects map lookup evidence` — summary now reports
  blockedRowCount 0 / candidateBlockerCount 0 and the row carries the
  transcript fields (row schema = the new
  `map_lookup_evidence_lowering_summary_json` projection).
- `linkage map lookup is pure direct ready` — IrSource section re-pinned:
  pure circuit fail-closes (`official-irsource-map-lookup-transcript-unbound`
  + `official-irsource-wire-memory-unbound`), num_inputs 11 → 2 (phantom
  padding retired).
- `map lookup proof boundary records selected evidence` — official-text
  section re-pinned to the Ready candidate + transcript evidence rows;
  the boundary/ABI/proof-runner-contract sections (untouched modules)
  kept as-is and still pass.
- `direct handoff allows disclosed map insert` — structured key/value
  proof-output pins replaced by the transcript insert program pins
  (idx/push/push/ins/ins immediates present; num_inputs 2).
- `MZK-N serializer blocked candidates` — its premise program (LEDGER map
  lookup) became Ready; the blocked-candidate leg now pins the LINKAGE
  map lookup (pure circuit, still fail-closed), preserving the test's
  subject (serializer candidate-input validation of a blocked
  candidate).

## 8. Verification (commands run this session, sequential OUnit)

- Build (ask's check):
  `direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe`
  — exit 0 (repeated after each edit round).
- Full pre-edit run (failure surface):
  `OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe`
  → 760 cases, 14 failures (enumerated in §6/§7 and the target list).
- Target suites (all green, exact paths):
  - `Midnight backend:249:exec-IR goldens match`
  - `Midnight backend:250:exec-IR schema invariants`
  - `Midnight backend:251:exec-IR/ZKIR cross-check`
  - `Midnight backend:615:midnight-js package emitted` (after the
    approved digest application + package-golden regeneration)
  - `Midnight backend:252:map-read-js executor (Lane M2a)`
  - `Midnight backend:14:S7 readiness inventory (MZK-R):1:MZK-R readiness live pins`
  - `Midnight backend:6:map membership replay policy (MZK-K):1:MZK-K map replay rejects duplicate keys`
  - plus the new `:253/:254/:257/:258` family tests and the re-pinned
    suites of §6/§7 (49-case combined run: `OK: Cases: 764 Skip: 715`).
- Golden writes: `CABOL_MIDNIGHT_EXEC_GOLDEN_WRITE=1` (suite 249),
  `CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1` (suites 257+258),
  `CABOL_MIDNIGHT_PACKAGE_GOLDEN_WRITE=1` (suite 615).
- MZK-P fixtures re-verified: `_build-mre/default/src/cabol.exe replay
  test/golden/midnight/mzk_p_replay/<fixture>.json` → `ok … exactReplay=1`
  for all three.
- **Not run:** `scripts/test/midnight_unlowered_guard.sh` against the
  lane state — its harness requires `_build_midnight/default/src/cabol.exe`,
  which is a Sep-29 stale binary in this worktree; refreshing that build
  dir is the guard's own CI wiring, outside this lane's scoped runs. The
  guard was started, observed to be running the stale compiler, and
  stopped; no guard verdict is claimed.
- Final full-suite run: see FINAL RUN appendix below.

## 9. Files changed by this cell

- `src/midnight/mzkr_readiness_inventory.ml` (+2 golden entries)
- `test/test_midnight.ml` (+364/-527: family registration, 4 new tests,
  skip-set update, digest pins, bzkir digest pins, 6 re-pinned suites,
  2 renames)
- `test/golden/midnight/`: 2 new family dirs (4 new goldens), 9
  regenerated goldens/fixtures (§5)
- `src/midnight/midnight_js_package.ml` — the 3 approved digest strings
  only (§ top)
- SCRATCH lane dir: this report, `../transcript/REPORT.md`,
  `goldens/{JUSTIFICATIONS.md,* diffs,*.old}`,
  `../transcript/{dune,render_one,draft_one,digest_probe,bzkir_write,backend_probe,evidence_digest}.ml`
  (scratch harnesses; `new_evidence.ml` was the wirer's).

## FINAL RUN appendix

Command (run 2026-10-05, after all edits and golden regeneration):

```
OUNIT_RUNNER=sequential _build-mre/default/test/test_midnight.exe
```

Verdict (log `/tmp/m2b-fullrun-after.log`):

```
Ran: 764 tests in: 936.48 seconds.
OK
FULL RUN EXIT: 0
```

764 cases (the pre-edit run's 760 + this lane's 4 new tests), **zero
failures** — the whole midnight suite is green, not just the target
suites. The pre-edit failure surface was 14 failures
(`/tmp/m2b-fullrun-before.log`, 1017.51s, exit 1); all 14 are closed by
this cell's work (§5–§7). The run's stdout also carries a third
independent confirmation of the MZK-P evidence digest (the lane-x
digest-probe test printed `byteLength 65935, contentDigest 4a655701…`
from inside the test binary, matching `evidence_digest.exe` and the
fixture pins).
