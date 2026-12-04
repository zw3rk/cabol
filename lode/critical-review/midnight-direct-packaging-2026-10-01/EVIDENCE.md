# EVIDENCE — Lane X: packaging & policy (2026-09-30/10-01)

**Work order:** `lode/critical-review/midnight-direct-packaging-2026-10-01/WORK-ORDER.md`
(four items + dossier). **Implementer:** mus. **Controller:** kimi.
**No commits** (working tree; controller commits after verification).
**Scope kept:** `src/midnight/**`, `test/test_midnight.ml`,
`test/golden/midnight/**`, this dossier, `build/midnight-direct/package/`
scratch. `dune build -j 1` throughout; 5-min load held under 40 for every
heavyweight step.

Preconditions met: G4 GREEN (`3c6f8ea71`) — compactc-free on-chain cycle
with real proofs, controller hard-verified.

## Verdict summary

| Item | Claim | Evidence |
|------|-------|----------|
| 1 | OCaml JSON→bzkir serializer, byte-equal to JS `jsonIrToBinary` | 11 golden circuits + synthetic vectors, byte-exact + sha256-pinned, both IR minors; fail-closed subset documented in `.mli` |
| 2 | `binaryZkirOutputPolicy` honest (serializer owns bzkir, tool owns keys) | Contract diff + policy string + test-31 lifecycle shape (solo rerun, see §Suite) |
| 3 | Backend emits midnight-js-consumable package; smoke GREEN A–D | Fresh + pkg-real smokes rerun this session, outputs below |
| 4 | `official-direct-zkir` promoted to selectable (default unchanged, honest diagnostics) | Code + `backend mode selection is explicit` green; fail-closed preserved |

Suite: GREEN under both configs — default 718/718 OK (1472 s),
`CABOL_MIDNIGHT_IR_MINOR=0` 718/718 OK (1628 s); test-31 green in-run
in all full passes (see §Suite).

## Item 1 — OCaml JSON→bzkir serializer

**Module:** `src/midnight/zkir_binary_emit.ml/.mli` (new). Implements the
ZKIR binary encoding (SCALE-compact lengths, alignment, field immediates)
for the IrSource-JSON the emitter produces. Anything outside the covered
subset returns `Error` with a machine code — no silent partial coverage;
the covered/excluded boundary is written down in the `.mli`.

**Byte-equality bar:** for every golden-family circuit on the transcript
path, OCaml output is byte-identical to the deployed-line JS
`jsonIrToBinary` reference. Pinned two ways per (family, circuit, minor):
exact `.bzkir.golden` bytes + sha256 in `midnight_bzkir_pinned_digests`.

**Coverage** (`test_midnight_zkir_binary_serializer_matches_golden`):
11 circuits across 10 families, both IR minors —

- `privacy_bulletin_board`: `post_message`, `clear_message`
- `pure_hash_commitment`: `commit`
- `scalar_public_return`: `identity`
- `field_public_return`: `run`
- `ledger_group_leaf_read`: `read_balance`
- `ledger_read_abi`: `read_status`
- `disclosed_scalar_ledger_write`: `set_counter`
- `vector_boundary`: `run`
- `r7_inspect_replacing`: `run`
- `map_insert_abi`: `update_balance`

plus synthetic vectors (`test/golden/midnight/zkir_serializer_vectors/`)
covering the 13 ops no golden family emits, every SCALE-compact arm,
every alignment shape, and field-immediate edges (zero, modulus-1,
negative); reference bytes are node `jsonIrToBinary` output.
`test_midnight_zkir_binary_serializer_fails_closed` pins the fail-closed
behavior outside the subset.

Sample pins (minor 0): `post_message`
`403d4648…58a03b`, `clear_message` `88097b3f…0b832` — the same digests
reappear in the pkg-real contract-info below, tying the shipped package
to the pinned serializer output.

**Wiring** (`src/midnight/backend.ml`, promotion stage): the serializer
runs behind the WO gate — commanded + available serializer tool
(`CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL`, proven by successful external
validation) AND a verified serializer-contract pin
(`officialSerializerToolContractPinned`). Every candidate is serialized
*before* anything is written, so a serializer failure fails closed with
no partial promotion
(`official-irsource-serializer-failed:<circuit>:<code>`).

## Item 2 — binaryZkirOutputPolicy fix

The old contract claimed the proof tool writes `<circuit>.bzkir`; the
real `zkir compile` writes keys only. With item 1 the contract is honest
(`src/midnight/official_external_contract.ml`):

- serializer evidence `generatedOutputExtensions` gains `.bzkir`
  (serializer-owned);
- proof-tool evidence `acceptedInputExtensions` gains `.bzkir`,
  `generatedOutputExtensions` drops `.bzkir` → `[.prover, .verifier]`
  (keys only);
- `compileCommandTemplate`: `zkir compile <official-zkir-binary>
  <prover-key-output> <verifier-key-output>`.

Lifecycle record (`backend.ml` proof-tool section):

- `binaryZkirOutputPolicy`:
  `serializer-writes-<circuit>.bzkir-before-tool-invocation;tool-reads-bzkir-writes-keys-only`
- `requiredOutputs`: `[prover-key, verifier-key]`
- `serializerOwnedOutputs`: `[binary-zkir]`

Test-31 (`official direct external proof tool lifecycle`) exercises the
new shape end to end with fake tools (serializer script emits `.bzkir`
via the real OCaml serializer path; proof script asserts keys-only
outputs): see §Suite for the solo-rerun content proof.

## Item 3 — midnight-js-consumable package

**Module:** `src/midnight/midnight_js_package.ml/.mli` (new). Every
compile emits, beside the existing artifacts:

- `contract/index.js` — generated (never hand-written): Lane E executor
  sources embedded byte-exact (sha256-pinned against the Lane E files)
  + the compile's exec-IR bundled + `{ Contract, ledger, pureCircuits,
  contractReferenceLocations }` exports;
- `zkir/` + `keys/` — serializer bzkir + proof-tool keys when the
  lifecycle produced them, else honestly absent rows;
- `compiler/contract-info.json` — `compiler.name: CABOL`,
  `compiler.version: cabol-0.1.0` (never impersonates compactc),
  per-circuit availability + digests + `trustedForCurrentCompile`,
  witnesses marked `not-included-dapp-provided`.

Pinned by `test_midnight_js_package_emitted` (byte-exact `index.js` +
minor-suffixed `contract-info.json` goldens for both families; executor
sha256 pins; compactc-absence; `proofBundleAvailable: false` with no
tools) and `test_midnight_js_package_official_populates_proof_bundle`.

**Fresh-emission check (this session):** `cabol compile
privacy_bulletin_board.cabol -o /tmp/lanex-pkg-fresh` → emitted
`contract/index.js` and `compiler/contract-info.json` are byte-identical
to the pinned goldens (`cmp` clean). The pkg-real `contract/index.js`
likewise matches the golden, so the smoke below exercises current
backend output.

**Smoke, rerun this session (original `/tmp/lane-x-smoke.mjs`, unmodified
except a scratch-local copy for ESM resolution) against
`build/midnight-direct/pkg-real/privacy_bulletin_board` — the package's
OWN real keys** (2.8 MB prover keys, real keygen 2026-10-01; bzkir
digests equal the item-1 minor-0 pins; `trustedForCurrentCompile: true`,
mode `official-direct-zkir`, minor 0):

```
A: bundle OK — provable circuits clear_message,post_message
B1: initialize OK — VKs embedded match package key files
B2: unproven deploy tx OK — address 3db44535…e8fc2c9f6f
C: unproven call tx OK — input/output/private/public legs match frozen oracle 01
D: levelPrivateStateProvider roundtrip OK
SMOKE GREEN: midnight-js accepts the backend-emitted package
```

**Second smoke (fresh compact-managed package + layout-v2 keys):**
`LOAD` (clean import, all exports present) + `INFO` (CABOL identity)
+ A–D all GREEN, deploy address `85027b2c…78e6afe`, all four call legs
match frozen oracle 01. Consumer-side `node_modules` only (same as any
dapp install); zero hand edits to emitted files.

## Item 4 — official-direct-zkir promotion

Controller decision APPROVED (WO §4). `default_backend_mode` stays
`Compact_managed_zkir` — promotion makes the direct mode *selectable*,
never default. Per-compile trust still requires the full success
conjunction (serializer promotion + proof-tool lifecycle + verified
proof-runner replay + digest binding).

**Code** (`src/midnight/backend.ml`, `.mli` re-exported):

- `supported_backend_modes` gains `Official_direct_zkir`;
  `unavailable_backend_modes` is now `[]`.
- `backend_mode_status` / `effective_backend_mode` return
  `"selected"` / `Some Official_direct_zkir`; the `_for_compile`
  variants delegate (signatures unchanged; the old success-conditional
  append would have duplicated the mode).
- Retired `MIDNIGHT-BACKEND-MODE-UNAVAILABLE` (Error). Replacement:
  - Info `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY` naming the
    supported subset (transcript-path circuits proven through
    proof-server 8.0.3 per Lane S/G4; legacy-path carve-outs for map
    inserts and index-access-over-transcript; map membership MZK-K
    upstream-blocked + R7 unrolled loops per CURRENT-LIMITATIONS §6
    stay open). Same subset text in the policy + mode JSON messages.
  - Error `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED`, appended only when
    official mode was requested but the gate chain did not fully pass —
    fail-closed preserved (`has_errors` still true; machine-row phase
    `configuration`, same json_path as before).
- Toolchain report keeps status `skipped-backend-mode` with honest text
  (Compact toolchain skipped; artifacts come from the serializer +
  proof-tool gate chain). Success report/message untouched.
- Consistency contradictions updated to promotion semantics
  (`official-mode-has-no-effective-backend`,
  `official-mode-not-marked-selected`; the four pre-promotion codes
  removed — none were pinned anywhere).
- Five stale human messages reworded (serializer / key lifecycle /
  proof-runner replay are implemented now; the retired "backend-
  availability promotion gate" no longer referenced). All machine
  status strings (`promoted-official-direct-zkir`,
  `blocked-before-official-backend-promotion`, readiness cascade)
  deliberately stable — "promotion" there means per-compile success
  promotion, which still exists.

**Tests** (`test/test_midnight.ml`, `backend mode selection is
explicit` — GREEN this session): fail-closed kept via the FAILED code;
availability code + subset text + `configuration` phase pinned;
`backendModeStatus: selected`, `effectiveBackendMode:
official-direct-zkir`, `officialDirectAvailable: false`,
`unavailableModes: []` pinned; verified-replay success manifest pins
the absence of both new codes. Failure-surface inventory
`compile-backend-mode` entry rewritten (new codes, retired code noted);
inventory-closed test GREEN.

**Out-of-scope observation (controller follow-up, not touched per WO
boundaries):** `src/midnight_audit/midnight_official_audit.ml:5` still
comments that the CLI "refuses this mode outright
(MIDNIGHT-BACKEND-MODE-UNAVAILABLE)". The `cabol` CLI itself already
accepts `--midnight-backend official-direct-zkir` (passthrough,
`src/cli_args.ml:149`) — only the stale audit comment remains.

## MZK-P golden maintenance (4 files)

Regeneration-backed digests shifted for intended reasons; blessed only
after byte-level old-vs-new verification, not by assumption.

**Method:** a scratch probe (`build/midnight-direct/package/probe/`,
dune exe, removed after use) calls the exact replay entry points
(`ledger_map_lookup_artifacts`, `ledger_map_proof_output_artifacts`)
and dumps bytes. Run against the worktree (new) and a clean HEAD
worktree `/tmp/cabol-head` @ `3c6f8ea71` (old). Both endpoints
reproduce their digests exactly:

| Artifact | Old (HEAD = golden pins) | New (worktree = replay) |
|----------|--------------------------|-------------------------|
| map-lookup ABI | 25811 B, `8409c1b6…` | 25826 B, `21dbfa52…` |
| map-lookup evidence | 52011 B, `aeaf9fad…` | 51971 B, `af9a80ee…` |
| proof-output ABI | 90178 B, `75afd5f7…` | 90193 B, `62c31500…` |

**Semantic diffs (complete — no other hunks):**

- Both ABIs: exactly `.backendModeStatus: unavailable → selected` and
  `.effectiveBackendMode: null → official-direct-zkir` (Item 4; +15 B
  each, matching the byte deltas to the byte).
- Evidence: `officialSerializerImplemented` false→true (×2);
  `officialSerializerBlockers` and contract `blockers` each drop
  `official-zkir-serializer-unimplemented`; serializer evidence gains
  `.bzkir` in generated outputs; proof-tool evidence gains `.bzkir` in
  accepted inputs, drops it from generated outputs, and
  `compileCommandTemplate` flips `<official-zkir-text>` →
  `<official-zkir-binary>` (items 1–2; −40 B). No Item-4 strings in
  the evidence path.

**Bless:** `mzk-p-map-abi-contract.json`,
`mzk-p-map-proof-spoof.json`, `mzk-p-map-lookup-fail-closed.json`
(4 lines each), `mzk-p-map-proof-output.json` (2 lines) — digest +
byteLength rows only, no formatting churn. All 9 MZK-P replay goldens
verify `ok` via `cabol replay` post-bless; the 4 in-suite legs rerun
GREEN (see §Suite).

## Suite

- Default config, full sequential:
  `test_midnight.exe -runner sequential` — RUNNING at draft time
  (started 2026-09-30T21:12:58Z): 718 tried in 1610 s, 0 errors,
  0 timeouts, **1 failure**: `MZK-P replay map proof output` (13:7),
  which ran *before* the §MZK-P bless and pins exactly the Item-4
  +15 B ABI digest blessed since. Selectively rerun GREEN post-bless
  (`OK: Cases: 718 Skip: 717`). Test-31 (`official direct external
  proof tool lifecycle`) completed GREEN in-run (1261 s) — the item-2
  lifecycle content proof.
- `CABOL_MIDNIGHT_IR_MINOR=0`, full sequential: **718/718 OK in
  1628 s** (0 failures, 0 timeouts; test-31 green in-run; blessed
  MZK-P digests reproduced under minor 0, confirming the §MZK-P
  minor-invariance probe).
- Test-31 timeout convention: an earlier processes-runner solo attempt
  hit the conventional in-suite 600 s timeout under host load ~30 —
  recorded INCONCLUSIVE per the WO-excepted rule, now decided by the
  sequential in-run GREEN above (same standing as R13's solo-green
  decider; no separate solo rerun needed).
- Default full re-run post-bless: **718/718 OK in 1472 s** (0
  failures, 0 timeouts) — the single-run timing gap is closed.

## Files changed (working tree, no commits)

- `src/midnight/zkir_binary_emit.ml/.mli` (new), `midnight_js_package.ml/.mli`
  (new), `backend.ml/.mli`, `direct_zkir_emit.ml`, `dune`,
  `failure_surface_inventory.ml`, `midnight_test_support.ml`,
  `official_external_contract.ml`
- `test/test_midnight.ml`, `test/golden/midnight/**` (serializer +
  package goldens new; 4 MZK-P digest rows updated)
- this dossier; `build/midnight-direct/package/` scratch (probe +
  smoke copies — removed before handoff)
