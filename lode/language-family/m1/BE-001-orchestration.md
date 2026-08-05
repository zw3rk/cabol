# BE-001 — Cardano UPLC orchestration inventory

**Date:** 2026-08-05  
**Branch:** `family/m1-backend-extract`  
**Scope:** Cardano UPLC paths only (Midnight / Blaster noted but out of M1 extract).  
**Sources:** `src/cabol.ml`, `src/batch_compile.ml`, `src/lsp/compile_helper.ml`

This document diffs the glue that Phase B will fold into
`cabol.backend.compile_from_cps` (PROGRAMME-PLAN §2.2).

## 1. Entry points (Cardano UPLC)

| Path | Function | Input | Post-UPLC side effects (out of scope for `compile_from_cps`) |
|------|----------|-------|--------------------------------------------------------------|
| CLI compile | `cabol.ml` `compile_command` | file via `Parse.parse_file` | write UPLC / map / optional Blaster; `exit` |
| CLI run | `cabol.ml` `run_command` | file | temp `.uplc` + `pluc` subprocess |
| CLI blueprint | `cabol.ml` `blueprint_command` | file | `pluc` flat-encode + CIP-57 JSON |
| CLI cip171 | `cabol.ml` `cip171_command` | file | CIP-171 manifest (reuses partial compile) |
| Batch | `batch_compile.ml` `compile_cardano_file` | per-file parse | write `<out>/<base>.uplc` [+ `.map`] |
| LSP preview | `compile_helper.ml` `compile_to_uplc` | buffer string | returns `{uplc; sourcemap}` in memory |

Frontend-only steps (parse, CABOL semantic validator, type-checker warnings,
AST→CPS `Transform.transform_program`) stay **outside**
`compile_from_cps`. The service starts from a CPS program + metadata.

## 2. Shared Cardano UPLC core sequence (conceptual)

Ideal PROGRAMME-PLAN §2.2 order:

```
0  reset per-call mutable counters
1  (backend) admit field strategy / metadata
2  CPS optimize @ level
3  CPS well-formedness
4  field info for codegen (CABOL only)
5  UPLC codegen (validator program + field info)
6  structural validate pre-opt
7  UPLC optimize @ level
8  structural validate post-opt
9  optional semantic UPLC validate
10 print (pretty / compact / span-tracked)
11 optional source map v3
12 artifact manifest
```

Actual paths diverge; matrix below.

## 3. Counter reset

All three reset the same globals so multi-file / multi-request output stays
deterministic:

| Counter | Module | CLI (`reset_all_counters`) | Batch | LSP |
|---------|--------|----------------------------|-------|-----|
| CPS fresh vars | `Cabol_cps.Transform_utils.reset_var_counter` | yes | yes (per file) | yes (per request) |
| Span tree ids | `Cabol_uplc.Span_tree_enhanced.reset_span_counter` | yes | yes | yes |
| UPLC name supply | `Cabol_uplc.Uplc_ast.reset_names` | yes | yes | yes |

**Order note:** CLI/batch call `var → span → names`; LSP calls
`var → names → span`. Order should not matter if all three always reset.

**Also reset (implicit):** `Transform_utils.fresh_var_locs` is a side table
filled during AST→CPS; source-map paths fold it after transform. Backend
isolation (Phase B) must either own this reset or document that callers
reset before transform (today transform is pre-backend).

**Gap:** counters are process-global. Parallel compiles in one process are
unsafe until supplies are per-call (BE-003 / isolation work).

## 4. Optimization level

| Path | CPS opt | UPLC opt | Default / control |
|------|---------|----------|-------------------|
| CLI compile | `Optimize.optimize_at_level opts.optimization_level` | same level | CLI `-O` / `Optimization_level` (default O1) |
| CLI run | `opts.optimization_level` | same | run options |
| CLI blueprint | `opts.optimization_level` | same | blueprint options |
| Batch | `opts.optimization_level` | same | batch options (propagated into `compile_options`) |
| LSP | **hard-coded `O1`** | **hard-coded `O1`** | ignores any future client setting |

**Migration note (BE-007):** LSP must take `Backend_config.optimization`
explicitly (today always O1) so Class A identity is defined per config.

## 5. Field analysis / codegen

All Cardano paths today run CABOL field analysis after CPS opt:

```ocaml
let field_info =
  Cabol_cps.Field_analysis.analyze_program program final_prog
in
let uplc_prog =
  Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
    field_info final_prog.params final_prog.body
```

| Path | `analyze_program` needs CABOL AST? | Notes |
|------|------------------------------------|-------|
| CLI compile / run / blueprint | yes (`program` AST) | always Cabol-fields behaviour |
| Batch | yes | same |
| LSP | yes | same |

**Backend implication (ADR-039 / BE-E010):**

- `Backend_input.field_strategy = No_fields` — reject any `TSelect` with
  diagnostic `BE-E010`; codegen uses empty / neutral field info.
- `Cabol_fields of field_info` — admit CABOL field paths; callers (or a
  CABOL-only helper) supply `Field_analysis.field_info` so the backend does
  not depend on the CABOL surface AST.

New frontends never call `analyze_program` on a CABOL AST.

## 6. Validators

| Check | CLI compile | CLI run | CLI blueprint | Batch | LSP |
|-------|-------------|---------|---------------|-------|-----|
| CABOL semantic `Validator` (pre-CPS) | yes (errors abort) | yes | no (only target check) | yes via `validate_for_batch` | no (separate LSP diagnostics) |
| Type_checker warnings | yes (non-blocking) | no | no | yes | separate path |
| **CPS WF** `Cps_validator.validate_program` | **yes** (after CPS opt) | **no** | **no** | **no** | **no** |
| UPLC structural **pre-opt** | **yes** | **yes** | **no** | **no** | **no** |
| UPLC structural **post-opt** | **yes** | **yes** | **no** | **no** | **no** |
| UPLC semantic `Validator` (`--validate`) | optional | no | no | flag stored, **not applied** in `compile_cardano_file` | no |

**Canonical for `compile_from_cps`:** always CPS WF + pre/post structural
(§2.2 steps 5–9). Semantic UPLC validate stays config-gated
(`Backend_config.validate_semantics`). Batch/LSP gaps are migration
tightening under ADR-032 Class A (UPLC bytes) plus diagnostic Class C where
new errors appear.

## 7. Printing and source maps

### 7.1 Print modes

| Path | With source map | Without source map |
|------|-----------------|--------------------|
| CLI compile | `Span_final_complete.generate_complete ~pretty:opts.pretty ~use_locs ~loc_map ~synthetic_names` | `Uplc_pp.string_of_program` or `_compact` if `opts.compact` |
| Batch | `generate_complete` **without** `~pretty` (legacy single-line; batch forces `pretty=false`, and when `source_map` also sets `compact=true` on the option record — compact only affects the non-map branch) | compact if `opts.compact`, else pretty `string_of_program` |
| LSP | always `generate_complete ~pretty:true …` | n/a (always builds map) |
| CLI run / blueprint | n/a | `string_of_program` only (no map) |

### 7.2 Loc map construction (shared pattern when maps on)

1. `Add_locations_enhanced.build_split_loc_map program` → `(decl_locs, use_locs)`
2. Fold `Transform_utils.fresh_var_locs` → `synthetic_loc_map`
3. `loc_map = use_locs @ synthetic_loc_map @ decl_locs` (use-site first for `List.assoc`)
4. `synthetic_names` = names in `use_locs` ∪ `fresh_var_locs`
5. `enhanced_to_source_map` → `Source_map_v3.generate ~input_file ~output_file ~mappings`

**Backend boundary:** loc-map inputs are CABOL-AST-derived today. Phase B
should accept precomputed symbol/loc data on `Backend_input` (or optional
hooks) so non-CABOL frontends can supply spans without the CABOL AST.
Until then, `emit_source_map` for `No_fields` may emit maps from CPS spans
only or refuse with a clear diagnostic — decide in BE-003/BE-014.

### 7.3 Map file naming

| Path | Map path |
|------|----------|
| CLI | `opts.source_map_file`, else `<output>.map`, else `<input-base>.uplc.map` for stdout |
| Batch | always `<output_file>.map` |
| LSP | not written; string returned with synthetic `output_file = filename ^ ".uplc"` |

## 8. Blueprint / CIP-171 (related, not full backend yet)

- **Blueprint:** same CPS opt → field analysis → codegen → UPLC opt →
  `string_of_program`, then **external** `pluc` flat encode + CIP-57 wrap.
  No CPS WF, no structural validate, no source map.
- **CIP-171:** resets counters; Cardano-only; further work is manifest-oriented
  (see `cip171_command`).

`compile_from_cps` may later expose UPLC text suitable for blueprint wrapping;
**pluc must remain outside** the pure service (M1-BRIEF).

## 9. Divergence summary (actionable for BE-007)

| Concern | Canonical (CLI compile) | Divergent callers | Migration stance |
|---------|-------------------------|-------------------|------------------|
| Counter reset | 3 globals | same set; LSP order differs | backend owns reset at start of `compile_from_cps` |
| Opt level | configurable | LSP fixed O1 | config field |
| CPS WF | on | batch / LSP / run / blueprint off | turn on in service (new diagnostics = Class C if UPLC unchanged) |
| Structural pre/post | on | batch / LSP / blueprint off; run on | turn on in service |
| `--validate` semantic | optional CLI | batch flag dead; others off | `validate_semantics` config |
| Field strategy | always CABOL analyze | same | ADT on input |
| Source maps | optional + pretty flag | batch no pretty; LSP always pretty map | config `emit_source_map` + `pretty` |
| pluc / costs | run & blueprint only | — | **never** inside `compile_from_cps` |

## 10. Target pure API (Phase A types / Phase B body)

```ocaml
type compile_outcome = {
  artifacts   : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
}

val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome
```

**Invariant (BE-006):** `artifacts = None` iff diagnostics contain ≥1 `Error`.

## 11. File references

- `/Users/angerman/Projects/zw3rk/cabol-m1/src/cabol.ml` — `reset_all_counters`, `compile_command`, `run_command`, `blueprint_command`
- `/Users/angerman/Projects/zw3rk/cabol-m1/src/batch_compile.ml` — `reset_all_counters`, `compile_cardano_file`, `compile_file_to`
- `/Users/angerman/Projects/zw3rk/cabol-m1/src/lsp/compile_helper.ml` — `compile_to_uplc`
