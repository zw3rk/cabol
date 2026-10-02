# WORK ORDER — Midnight backend: fail-closed for platform-unprovable pure circuits (compactc parity)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** GAPS HIGH (`lode/GAPS.md`, "2026-10-02 Midnight backend
marks platform-unprovable pure circuits provable — OPEN") +
CURRENT-LIMITATIONS §9. Lane A of a two-lane sequential queue (A then B
`property-replay-schema-iter72-2026-10-02`).

## Defect

For a circuit with no ledger interactions (stateless/pure), the direct
backend emits exec-ready `provableCircuits={...}`, IrSource
`Ready`/`ir_source_ready=true` status, and keygen-able text IR —
artifacts that claim provability the platform denies. Proven on preprod
(flip+verify LANE 3, dossier
`lode/critical-review/midnight-onchain-r7-native-2026-10-02/`,
controller-verified): deploy `SucceedEntirely` (block 2800696) but the
first call can never prove — proof-server 8.0.3 `/check` 400 `Public
transcript input mismatch expected=None computed=Some(..)`,
deterministic. Mechanism + upstream citations are in the GAPS entry
(`zkir/src/ir_vm.rs:425-449` public-input cross-check;
`ledger/src/construct.rs:527-541` transcript ops). compactc 0.31.1
refuses this class at compile time: `"pure": true, "proof": false`, no
zkir/keys emitted. Keygen success ≠ provability.

## Decided fix shape (controller architecture decision — compactc parity)

Direct route only (the managed route inherits honesty from compactc's
own `pure/proof` markers — verify and pin that, mission 4). For each
circuit classified **pure** (no transcript-producing operations):

1. `official_ir_source_candidate.ir_source_ready` → `false` with a
   stable, loud blocker string (propose
   `midnight-pure-circuit-platform-unprovable`; pin the exact string in
   tests).
2. JS package emission (`src/midnight/midnight_js_package.ml:548`,
   `provableCircuits`) must not advertise pure circuits as provable:
   mark `"pure": true, "proof": false` (compactc parity) or exclude
   them, with the manifest carrying the parity markers. Pin the exact
   JSON shape in tests; document it in the dossier.
3. No keygen-able provability claims for pure circuits anywhere in the
   artifact set (exec-ready sets, candidate statuses, summaries).
   **Text IR itself stays emittable** — the LANE-6 renderers
   properties and official-emitter golden pins compile pure model
   programs and must keep working; we fix the provability *claims*,
   not IR emission. If you find a claim that can ONLY be fixed by
   withholding text IR, STOP and report — controller decides.

## Missions

1. **Classification predicate (cited):** enumerate which IR operations
   are transcript-producing, grounded in the upstream citations above
   plus our emitter (`src/midnight/direct_zkir_emit.ml` — which emitted
   ops map to ledger transcript ops). Implement `is_pure` (or
   equivalent) on that basis; document the predicate + citations in
   EVIDENCE.md.
2. **Implement the parity shape** (decided fix shape 1–3).
3. **Audit + honest re-pins:** find every test/property/golden that
   compiles a pure circuit and asserts exec-ready / `ready=true` /
   provable claims today; re-pin to the parity shape. Known-suspect
   areas: `test/property/test_generated_properties.ml` (official
   emitter pins, replay-schema scenarios),
   `test/midnight/**` golden families,
   `src/midnight/failure_surface_inventory.ml` expectations. No
   assertion weakening — re-pins must ADD the honest markers, not
   delete checks.
4. **Negative controls (pin both):** (a) a circuit WITH ledger ops
   (e.g. the ledger-vector scenarios, `disclosed_scalar_ledger_write`)
   keeps `ir_source_ready=true` and full provability claims; (b) the
   managed route's pure-circuit output carries compactc's
   `pure:true/proof:false` honesty (delegation check, not new code).
5. **Docs:** GAPS entry → RESOLVED (leave commit ref placeholder for
   controller); CURRENT-LIMITATIONS §9 stays as platform truth but
   gains a "backend now fails closed at compile time" note; dossier
   EVIDENCE.md in this directory.

## Acceptance

- Predicate with upstream citations; parity markers + blocker
  implemented; pure-circuit compile refuses Ready/keygen claims loudly;
  ledger-op circuits unaffected; audit re-pins done; midnight OUnit
  suite + property harness green (`dune build -j 1`,
  `OUNIT_RUNNER=sequential`); dossier complete. Controller then
  independently re-verifies and commits.

## Boundaries

Writes: `src/midnight/**`, `test/**`, `lode/GAPS.md`,
`lode/CURRENT-LIMITATIONS.md`, this dossier. STOP if shared substrate
(kernel/cps/backend-generic) is needed. No commits. Load discipline:
`-j 1`, sequential OUnit, heavy runs only when 5-min load < 40.
Sequential queue: this lane, then lane B; batch suite runs where
sensible, keep dossiers separate.
