# M1 progress — `compile_from_cps`

**Branch / worktree:** `family/m1-backend-extract` @ `/Users/angerman/Projects/zw3rk/cabol-m1`  
**Authority:** `M1-BRIEF.md`, `PROGRAMME-PLAN.md` §2.2, `GUARDRAILS.md`

## Status

| Phase | State | Notes |
|-------|-------|-------|
| **A** inventory + package skeleton | **done** | BE-001 doc + `cabol.backend` stub |
| **B** implement `compile_from_cps` | **done** | real §2.2 body + BE-E010 |
| **C** fixtures + Mock + determinism | **done** | OUnit `test/backend` + `make test-backend` |
| **D** migrate CABOL call sites | **done** | CLI compile + batch + LSP via backend |
| **E** Cps_builder + BACKEND-CONTRACT | **done** | light builder + ADR-031 draft note |
| **F** reference evaluator skeleton | **done** | BE-009 MV + honest BE-009-CONF |

## Phase A — done

### Delivered

1. **`lode/language-family/m1/BE-001-orchestration.md`** — matrix of CLI compile/run/blueprint, batch, LSP `compile_to_uplc`: counter reset, opt level, field analysis, validators, sourcemaps, print modes, divergences for BE-007.
2. **Library `cabol.backend`** under `src/backend/`:
   - `dune`: `(public_name cabol.backend)`, libraries `cabol.cps cabol.uplc cabol.common`
   - modules + `.mli`: `backend_config`, `backend_input` (`No_fields | Cabol_fields of Field_analysis.field_info`), `diagnostic` (ADR-034-shaped), `backend_artifacts`, `compile`
   - Phase A stub returned `BE-000 not-yet-implemented` (replaced in Phase B)
3. **Package registration:** single dune package `cabol` already covers `public_name cabol.*` (same pattern as `cabol.cps` / `cabol.uplc`); no `dune-project` change required.
4. **Diagnostics reuse note:** LSP uses linol `Diagnostic.t`; validation uses `Validator.validation_error`. Backend envelope is new and edge-mappable (no LSP dependency).

### Commands

```bash
make build
# also: dune build @install  (confirms lib install path)
```

Outcome (2026-08-05): **green** — `make build` exit 0; `_build/install/default/lib/cabol/backend/` present with `cabol_backend` cma/cmxa and public modules.

## Phase B — done

### Delivered

1. **`Compile.compile_from_cps`** real body in `src/backend/compile.ml`:
   - reset: `Transform_utils.reset_var_counter`, `Span_tree_enhanced.reset_span_counter`, `Uplc_ast.reset_names`
   - field strategy: `No_fields` walks CPS for `TSelect` → hard `BE-E010` via `error_be_e010`; `Cabol_fields info` passed through; empty `Field_analysis.empty_field_info` for clean `No_fields`
   - CPS `Optimize.optimize_at_level` → `Cps_validator.validate_program` → `Codegen_textual.generate_validator_program_with_field_info`
   - structural pre-opt → UPLC opt → structural post-opt → optional `Validator.validate_program` when `config.validate_semantics`
   - print (`Uplc_pp` pretty/compact, or `Span_final_complete.generate_complete` when `emit_source_map`) → optional Source Map v3 → `Backend_artifacts.t`
   - BE-006 invariant: `artifacts = None` iff any `Error` diagnostic; warnings (e.g. structural) allowed with artifacts
2. **Public helper** `error_be_e010` on `compile.mli` for Phase C negative fixtures.
3. **Pure:** no pluc, no external process, no filesystem I/O.
4. **Reuse only** `cabol.cps` / `cabol.uplc` (no cloned codegen).

### Known API gaps (for later phases)

- Source maps: Phase D threads `Backend_input.source_map_locs` (optional); when `None`, maps still use empty loc tables.
- Process-global counters remain; parallel in-process compiles still unsafe until per-call name supply (seed field reserved on config).
- `emit_blueprint` / `emit_manifest` config flags are reserved; not assembled inside pure compile.
- Residual Cardano glue still outside backend: `run_command`, `blueprint_command`, `cip171_command` (pluc / packaging side effects).

### Commands

```bash
make build
```

Outcome (2026-08-05): **green** — `make build` exit 0.

## Phase C — done

### Delivered

1. **`Cabol_backend.Mock`** (`src/backend/mock.ml` + `.mli`) — same package, same
   `compile_from_cps : Backend_config.t -> Backend_input.t -> Compile.compile_outcome`
   signature as real compile:
   - `No_fields` + any `TSelect` → `Compile.error_be_e010` diagnostics, `artifacts=None`
   - otherwise synthetic success with deterministic `uplc_text` / fingerprint
     (for testing callers without real codegen)
2. **OUnit suite** `test/backend/test_backend.ml` (dune `@test/backend/runtest`):
   - Mock: C00 accept, C00 reject (synthetic success), BE-E010, determinism×2,
     interleaved determinism
   - Real `Compile`: outcome invariant helper (`artifacts=None` iff Error),
     BE-E010 hand CPS with `TSelect`, C00 accept hand CPS (`THalt VUnit`),
     success-path determinism (identical `uplc_text` + diagnostic codes)
3. **Makefile** target `test-backend` → `dune build @test/backend/runtest --force`
4. Hand CPS construction is lightweight (no full CABOL parse); C00 reject via
   real compile left for later (Mock documents synthetic behaviour only).

### Commands

```bash
make build
make test-backend
# equivalent: dune build @test/backend/runtest --force
```

Outcome (2026-08-05): **green** — `make build` exit 0; backend suite **9/9** OK
(Mock 5 + Compile 4) after Phase B body available.

## Phase D — done

### Delivered

1. **`Backend_input.source_map_locs`** — optional precomputed `loc_map` /
   `use_locs` / `use_site_names` / `output_file` so CABOL Class A maps
   survive `compile_from_cps` (snapshot *before* backend counter reset).
2. **`src/cabol.ml` `compile_command`** — Cardano path:
   transform → field analysis (`Cabol_fields`) → pack `Backend_input` →
   `Compile.compile_from_cps` → write UPLC / optional map / Blaster from
   artifacts; Midnight path unchanged.
3. **BE-007-ROLLBACK** — `CABOL_LEGACY_COMPILE=1` restores pre-backend
   inline Cardano glue for `compile_command` only.
4. **`src/batch_compile.ml` `compile_cardano_file`** — same backend path
   (also gains CPS WF + structural pre/post that batch previously skipped;
   `validate` flag now wired to `validate_semantics`).
5. **`src/lsp/compile_helper.ml` `compile_to_uplc`** — backend path, O1 +
   pretty + source map (legacy LSP preview policy).
6. **Dune deps:** `cabol.backend` on `cabol` executable and `cabol.lsp`.

### Residual (still old glue)

- `run_command` (pluc eval)
- `blueprint_command` (pluc flat + CIP-57)
- `cip171_command`
- Midnight paths (out of M1 extract)

### Commands

```bash
make build
make test-backend
dune exec cabol -- compile test/contracts/always_accept.cabol \
  -o /tmp/cabol_phase_d_always_accept.uplc
# Class A: CABOL_LEGACY_COMPILE=1 vs default → byte-identical UPLC (+ maps
# when --source-map and same -o path)
```

Outcome (2026-08-05): **green** — `make build` exit 0; backend **9/9**;
smoke always_accept writes `(program 1.1.0 (lam ctx (con unit ())))`;
hello_world backend ≡ legacy (UPLC + source map at same path).

## Phase E — done

### Delivered

1. **`Cabol_backend.Cps_builder`** (`src/backend/cps_builder.ml` + `.mli`):
   - Mandatory `span` (`Diagnostic.loc`) on term helpers; `synthetic_span` for fixtures
   - `unit` / `int` / `bool` / `string` / `var` / `value`
   - `halt` / `error` / `let_` / `letcont` / `app` / `cont_app` / `if_` / `prim`
   - `program`, plus `c00_accept` / `c00_reject` fixture helpers
   - **No `TSelect` constructor** (No_fields / ADR-039); documented that spans are
     not yet stored on `Cps_ast.term`
2. **`lode/language-family/m1/BACKEND-CONTRACT.md`** — versioned contract draft
   (`0.1.0-provisional`, ADR-031 shape):
   - `compile_from_cps` / `compile_outcome` + BE-006 invariant
   - `Backend_config` / `Backend_input` / `field_strategy`
   - Diagnostic codes: `BE-E010`, `BE-CPS-WF`, `BE-CODEGEN`, `BE-UPLC-STRUCT`,
     `BE-UPLC-STRUCT-W`, `BE-UPLC-SEM`; **`BE-000` removed**
   - Artifact fields; explicit non-goals (no pluc/eval inside)
   - Version labels provisional / stable-candidate / stable
   - Source map limitations (empty loc maps today)
3. Backend tests use `Cps_builder` for C00 accept/reject program shells.

### Commands

```bash
make build
make test-backend
```

Outcome (2026-08-05): **green** — `make build` exit 0; backend suite **9/9** OK
(C00 fixtures via `Cps_builder`).

## Phase F — done

### Delivered

1. **`Cabol_backend.Eval_reference`** (`src/backend/eval_reference.ml` + `.mli`):
   - Outcomes: `Success of value | Failure of string | Unsupported of string`
   - Values: `VConst` / `VClosure` (named + de Bruijn env)
   - `run` — evaluate program term in empty env
   - `run_applied` — apply constant args left-to-right then reduce (C00 shape)
   - `evaluate_artifacts` — `run arts.uplc_program`
   - Fragment: constants, lambda, apply, var, `Error`; Force/Delay/Builtin →
     `Unsupported`; step budget 10_000; **uncosted**
2. **OUnit** (backend suite): trivial unit program; C00 accept applied → unit;
   C00 reject applied → Failure; Builtin → Unsupported
3. **`lode/language-family/m1/BE-009-CONF.md`** — honest coverage: C00 / stubs
   only; full Plutus conformance suite **not** done; M3 gate blocked until
   real suite run

### Limits (documented, intentional)

- No Script_context injection, no costing, no CEK parity, no public
  plutus-conformance vectors executed.
- Do **not** use as BE-009-CONF pass for FE e2e / M3 semantic exit.

### Commands

```bash
make build
make test-backend
```

Outcome (2026-08-05): **green** — `make build` exit 0; backend suite **13/13** OK
(prior 9 + eval 4).

### M1 phase board

Phases **A–F** for this extract session are **done** at MV level. Residual
product work outside Phase F (BE-009-CONF full suite, residual CLI glue for
run/blueprint, per-call name supply) is backlog, not Phase F scope.
