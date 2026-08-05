# M1 progress — `compile_from_cps`

**Branch / worktree:** `family/m1-backend-extract` @ `/Users/angerman/Projects/zw3rk/cabol-m1`  
**Authority:** `M1-BRIEF.md`, `PROGRAMME-PLAN.md` §2.2, `GUARDRAILS.md`

## Status

| Phase | State | Notes |
|-------|-------|-------|
| **A** inventory + package skeleton | **done** | BE-001 doc + `cabol.backend` stub |
| **B** implement `compile_from_cps` | **done** | real §2.2 body + BE-E010 |
| C fixtures + Mock + determinism | pending | |
| D migrate CABOL call sites | pending | |
| E Cps_builder + BACKEND-CONTRACT | pending | |
| F reference evaluator skeleton | pending | |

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

- Source maps: `Backend_input` has no precomputed loc/name tables yet; `emit_source_map` uses empty loc maps (CPS-span / unlocated). Phase D/E should thread CABOL (or FE) loc data.
- Process-global counters remain; parallel in-process compiles still unsafe until per-call name supply (seed field reserved on config).
- `emit_blueprint` / `emit_manifest` config flags are reserved; not assembled inside pure compile.
- Call sites still use pre-backend glue (Phase D migration).

### Commands

```bash
make build
```

Outcome (2026-08-05): **green** — `make build` exit 0.

### Next (Phase C)

Fixtures + Mock + determinism: C00 accept/reject, BE-E010 negative, O0–O3, byte-identical double compile, `make test-backend` (or unit wire).
