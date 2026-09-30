# WORK ORDER — Lane X: packaging & policy (compactc-free package emission + official-direct-zkir promotion)

**Date:** 2026-10-01 · **Lane:** X of `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`
(packaging & policy; plan marked SMALL, realistically MEDIUM with the
serializer fold-in). **Implementor:** mus · **Controller:** kimi ·
**No commits** (working tree only; controller commits after verification).

**Preconditions met:** G4 GREEN (`3c6f8ea71`, dossier
`midnight-direct-fullcycle-2026-10-01/`) — the direct path produces
provable, deployable, on-chain-verified contracts with zero compactc.

## Scope (four items + dossier)

### 1. OCaml JSON→bzkir serializer (Lane K §5 deferral)

Today the backend cannot emit `.bzkir` itself (`direct_zkir_emit.ml:12899`
disclaims it; Lane K used `@midnight-ntwrk/zkir-v2@2.1.1 jsonIrToBinary`
from JS). Implement the OCaml serializer for the ZKIR binary format so the
backend produces bzkir directly:

- Correctness bar is **byte-equality**: for every golden-family circuit,
  the OCaml serializer's output must be byte-identical to the deployed-line
  JS `jsonIrToBinary` output. Lane K already recorded byte-equal reference
  pairs for post/clear/commit (`layout-v2/` bzkir digests in the Lane S
  dossier §5); extend the comparison set to every golden family that takes
  the transcript path, and pin the digests in tests.
- Wire it behind `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL` + a verified
  serializer pin, then the promotion gate at `backend.ml:16460-16475`
  (per Lane K §5's note).
- If full-format coverage is genuinely unbounded, implement the subset the
  golden families exercise and fail closed on anything outside it — and
  write down precisely what is outside. No silent partial coverage.

### 2. binaryZkirOutputPolicy fix (Lane K §5 deferral)

`backend.ml` ≈5867: the proof-tool contract's `requiredOutputs` includes
`binary-zkir` and the policy string says the tool writes
`<circuit>.bzkir` beside the text — but the real `zkir compile` writes
**keys only**, so wiring the real tool in yields lifecycle-failed. With
the serializer from item 1, make the contract honest: the serializer
produces bzkir, the proof tool produces keys. Fix the policy wording +
`requiredOutputs` to match reality (serializer-owned bzkir, tool-owned
keys). Re-run the test-31 lifecycle shape (the WO-excepted 600s timeout
is about wall-clock, not content — solo-sequential run proves content).

### 3. midnight-js-consumable package emission (plan item 1)

The backend emits the full consumable package per compile:

- `contract/index.js` — Lane E executor glue with the exec-IR bundled
  (the G4 harness `board.mjs`/`run.mjs` pattern, generalized: generated,
  not hand-written per contract);
- `zkir/` + `keys/` — from the serializer (item 1) + proof-tool keygen;
- `compiler/contract-info.json` — HONEST CABOL-valued version fields
  (compiler name/version must say CABOL, not impersonate compactc).

Smoke-validate the emitted package off-chain through the real compact-js
machinery (CompiledContract.make + withWitnesses + levelPrivateStateProvider)
exactly as Lane E/G3 did — the package must load and construct without
hand edits.

### 4. Promote `official-direct-zkir` (controller decision — APPROVED)

Controller decision (kimi, 2026-10-01, post-G4): promote
`Official_direct_zkir` from `unavailable_backend_modes`
(`src/midnight/backend.ml:92` area) to supported/selected. Conditions:

- `default_backend_mode` STAYS `Compact_managed_zkir` — promotion makes
  the direct mode *selectable*, never default.
- Replace the "not available yet" diagnostic/message with an availability
  diagnostic that names the supported subset honestly: transcript-path
  circuits proven through proof-server 8.0.3 (Lane S/G4 evidence);
  legacy-path carve-outs (map inserts, index-access-over-transcript);
  known limits (map membership MZK-K upstream-blocked; R7 unrolled loops
  per CURRENT-LIMITATIONS §6 stay open).
- Update `backend_mode_status`, `effective_backend_mode`,
  `backend_mode_diagnostics`, the toolchain-report strings, and every
  golden that pins the unavailable message.

### 5. Tests + docs

- New goldens for the emitted package surface; serializer byte-equality
  pins; promotion diagnostics updated. Suite green under both
  `CABOL_MIDNIGHT_IR_MINOR=0` and default (test-31 WO-excepted timeout
  rule unchanged).
- Docs: DRAFT the proposed `lode/CURRENT-LIMITATIONS.md` and
  `lode/STATE.md` edits in the dossier (`DOC-PROPOSALS.md`); the
  controller applies them. Do not edit those two files directly.

## Boundaries

- Allowed writes: `src/midnight/**` (backend.ml, direct_zkir_emit.ml/.mli,
  exec_ir_emit.ml if needed, new serializer module), `test/test_midnight.ml`,
  `test/golden/midnight/**`, the dossier dir, `build/midnight-direct/package/`
  scratch. Nothing else under `src/` or `test/`.
- No commits. No changes to Plutus/UPLC backend files — that work runs
  concurrently on this host/repo.
- Load discipline: `sysctl -n vm.loadavg`; hold heavyweight steps if the
  5-min average exceeds 40; `dune build -j 1` only.
- Dossier: `lode/critical-review/midnight-direct-packaging-2026-10-01/EVIDENCE.md`
  (+ `DOC-PROPOSALS.md`).

## Acceptance (controller verifies HARD)

- Serializer byte-equality: on-disk bzkir pairs (OCaml vs JS reference)
  with matching sha256 for every transcript-path golden family, plus the
  fail-closed list if coverage is partial.
- `zkir compile` lifecycle green with the fixed policy (real tool, real
  keys; bzkir from the serializer).
- Emitted package loads through real compact-js machinery off-chain
  (transcript of the load + construct, no hand edits).
- Promotion: `official-direct-zkir` selectable with honest diagnostics;
  default unchanged; goldens updated accordingly.
- Suite: 712+ tried, 0 failures (test-31 WO-excepted; solo-green).
- Dossier with digest tables + DOC-PROPOSALS.md.
