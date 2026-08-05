# M1 progress — `compile_from_cps`

**Branch / worktree:** `family/m1-backend-extract` @ `/Users/angerman/Projects/zw3rk/cabol-m1`  
**Authority:** `M1-BRIEF.md`, `PROGRAMME-PLAN.md` §2.2, `GUARDRAILS.md`

## Status

| Phase | State | Notes |
|-------|-------|-------|
| **A** inventory + package skeleton | **done** | BE-001 doc + `cabol.backend` stub |
| B implement `compile_from_cps` | pending | |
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
   - `Compile.compile_from_cps` returns `{ artifacts = None; diagnostics = [BE-000 not-yet-implemented] }`
3. **Package registration:** single dune package `cabol` already covers `public_name cabol.*` (same pattern as `cabol.cps` / `cabol.uplc`); no `dune-project` change required.
4. **Diagnostics reuse note:** LSP uses linol `Diagnostic.t`; validation uses `Validator.validation_error`. Backend envelope is new and edge-mappable (no LSP dependency).

### Commands

```bash
make build
# also: dune build @install  (confirms lib install path)
```

Outcome (2026-08-05): **green** — `make build` exit 0; `_build/install/default/lib/cabol/backend/` present with `cabol_backend` cma/cmxa and public modules.

### Next (Phase B)

Wire §2.2 sequence into `compile_from_cps` reusing `cabol.cps` / `cabol.uplc` (no clone): reset counters → admit field strategy (BE-E010) → CPS opt → CPS WF → codegen → structural pre → UPLC opt → structural post → print → optional maps → artifacts.
