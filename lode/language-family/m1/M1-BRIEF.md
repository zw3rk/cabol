# M1 implementation brief — `compile_from_cps`

**Worktree:** this tree (`family/m1-backend-extract`)  
**Authority:** `lode/language-family/PROGRAMME-PLAN.md` §M1 + §2.2 (wins over dossier if conflict)  
**Also read:** `lode/SUBSTRATE_OVERVIEW.md`, `lode/language-family/m0/M0-EXIT.md`  
**Tag pin:** `family-baseline-0` corpus policy (ADR-032 Class A for BE-007)

## Goal

Extract a pure, deterministic backend service used by CLI/batch/LSP/run:

```ocaml
type compile_outcome = {
  artifacts   : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;  (* always populated; warnings on success *)
}

val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome
```

**Invariant (BE-006):** `artifacts = None` iff diagnostics contain ≥1 Error; no partial artifacts; diagnostic order pure function of input.

**Must NOT** run pluc, costing, or evaluation inside `compile_from_cps`.

## Explicit non-goals this milestone

- New frontends (PasCard etc.)
- Midnight / Blaster changes
- Fixing pre-existing sourcemap goldens / o3-correctness fails / Blaster OUnit fails
- Changing tests to match broken behaviour
- Costing inside compile

## Phases (do in order; commit after each green phase)

### Phase A — inventory + package skeleton (BE-001, start BE-002/004)

1. Diff orchestration paths and document findings in `lode/language-family/m1/BE-001-orchestration.md`:
   - `src/cabol.ml` `compile_command` / `run_command` / blueprint path
   - `src/batch_compile.ml`
   - `src/lsp/compile_helper.ml` `compile_to_uplc`
2. Create library package `cabol.backend` (public name) under `src/backend/` with curated `.mli`s.
3. Types stubs: `Backend_config`, `Backend_input` (field strategy ADT: `No_fields | Cabol_fields of …`), `Backend_artifacts`, `Diagnostic` envelope (ADR-034-shaped), `compile_outcome`.
4. `make build` green.

### Phase B — implement `compile_from_cps` (BE-003, BE-012, BE-013)

Wire the known Cardano sequence from PROGRAMME-PLAN §2.2:
reset per-call state (var counters / span counters currently global — isolate or reset carefully) → admit CPS field strategy (BE-E010 on TSelect under `No_fields`) → CPS opt → CPS WF → UPLC codegen → structural validate → UPLC opt → validate → print → optional source maps → artifact manifest.

Reuse existing `cabol.cps` / `cabol.uplc` modules; do **not** clone codegen.

### Phase C — fixtures + Mock + determinism (BE-006, BE-010, BE-011)

1. `Backend.Mock` same package surface.
2. C00 always-accept/reject hand CPS fixtures via library API.
3. BE-E010 negative fixture.
4. Determinism harness: same input×2 byte-identical UPLC + maps + diagnostic sequence; interleaved compiles.
5. OUnit or dune tests under `test/backend/` (or similar); wire `make test-backend` or include in unit tests.

### Phase D — migrate CABOL call sites (BE-007 + rollback flag)

Migrate `cabol.ml`, `batch_compile.ml`, `compile_helper.ml` Cardano UPLC paths through `compile_from_cps` under ADR-032 Class A intent.

Keep pre-shared path behind a flag / env if needed (BE-007-ROLLBACK) until confidence.

**Do not** silent-update sourcemap goldens. If migration breaks goldens, record delta; prefer Class A identity for UPLC on examples you can check.

### Phase E — Cps_builder + thin docs (BE-005, BE-014 draft)

1. `Cps_builder` helpers: WF-by-construction intent; mandatory spans; no TSelect ctor when building under No_fields.
2. Publish versioned backend contract note: `lode/language-family/m1/BACKEND-CONTRACT.md` (ADR-031 draft-approved shape: versions for input, CPS schema, artifacts, diagnostics). Label **provisional/stable-candidate** until PasCard smoke exists (may note “stable after FE”).

### Phase F — reference evaluator skeleton (BE-009 minimum viable)

Minimal in-tree UPLC reference evaluator sufficient to run C00 accept/reject (slow, uncosted). Full Plutus conformance suite (BE-009-CONF) may be partial with an honest results artifact under `lode/language-family/m1/BE-009-CONF.md` listing coverage gaps — do **not** claim full conformance if incomplete.

## Engineering rules (hard)

- **TDD:** failing test before fix when fixing bugs; for new API write tests with implementation.
- **Never** change goldens/tests to match wrong output without explicit note + human review request.
- Prefer **less code**; reuse `cabol.cps` / `cabol.uplc`.
- OCaml idioms; public APIs in `.mli` only.
- **Commits:** frequent, high-quality, imperative subject; **no** `Co-authored-by` / agent trailers.
- Do **not** `git push`.
- Do **not** mix Midnight/Blaster into this work.
- Ignore untracked SCRATCH/ elsewhere; this worktree should stay clean.
- Use subagents / parallel tools for explore vs implement vs test when helpful.
- After each phase: `make build` at minimum; after C/D: run new backend tests + a small compile-examples subset if feasible.

## Acceptance (M1 exit bar — stretch for full; minimum for this session)

**Minimum success (shippable intermediate):**
- [ ] `cabol.backend` package with `compile_from_cps`
- [ ] C00 + BE-E010 + determinism tests green
- [ ] At least one CABOL entrypoint uses the backend (CLI compile preferred)
- [ ] BE-001 notes + BACKEND-CONTRACT draft written
- [ ] `make build` green; new tests green

**Full M1 (continue if time):** BE-007 all Cardano paths, Mock, Cps_builder, BE-009 skeleton, ADR-031 note, no FE imports of raw codegen.

## Progress tracking

Maintain `lode/language-family/m1/PROGRESS.md` updated every phase with: done / in progress / blocked / next, and exact commands run + outcomes.
