# Backend contract — `compile_from_cps`

**Status:** **provisional** (ADR-031 draft shape; **stable-candidate** after CABOL
call-site migration (Phase D) + thin real PasCard CPS smoke; not yet **stable**).  
**Package:** `cabol.backend` (`public_name cabol.backend`)  
**Authority:** `PROGRAMME-PLAN.md` §2.2, `M1-BRIEF.md`, ADRs 031 / 032 / 034 / 037 / 039  
**Worktree:** `family/m1-backend-extract`  
**Document version:** `0.1.0-provisional` (2026-08-05)

This note freezes the *shape* of the pure Cardano UPLC backend service for M1.
Additive evolution is allowed under ADR-031; breaking changes require an explicit
version bump and review.

---

## 1. Stability labels

| Label | Meaning |
|-------|---------|
| **provisional** | Implemented and tested in-tree; may change before PasCard smoke + full BE-007. **Current.** |
| **stable-candidate** | CABOL Cardano paths migrated; C00 + BE-E010 + determinism green via library; API surface reviewed. |
| **stable** | Thin real PasCard CPS smoke green; ADR-031 marked approved/versioned (BE-014); further changes additive or versioned. |

Identity-bearing artifact fields (schema hash, script hash) remain **provisional**
until ADR-038 is final (default: schema-content hash is identity; script hash is
manifest-only, not identity-bearing).

---

## 2. Entry point

```ocaml
type compile_outcome = {
  artifacts   : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
  (* always populated; may contain warnings when artifacts = Some *)
}

val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome
```

**Modules:** `Cabol_backend.Compile` (real), `Cabol_backend.Mock` (deterministic fake
with the same signature for caller tests).

### 2.1 Outcome invariant (BE-006)

```text
artifacts = None  ⟺  diagnostics contains ≥ 1 Error-severity entry
```

- Artifacts are **never partial**: on any hard error, `artifacts = None`.
- Success may still carry **Warning** / **Info** / **Hint** diagnostics.
- Diagnostic order is a pure function of `(config, input)` for a given
  compiler version (subject to process-global counter reset — see §7).
- Severity promotion / `-Werror` is **outside** this function (CLI/LSP policy).

### 2.2 Effect boundary (hard non-goals inside `compile_from_cps`)

| Must not | Rationale |
|----------|-----------|
| Run **pluc** or any external process | Costing / eval are separate services |
| Cost collection / execution units | `Costing.evaluate` (future) over artifacts |
| Script evaluation / accept-reject | `Eval_reference.run` (Phase F / BE-009) |
| Filesystem I/O | Callers write `.uplc` / maps / blueprints |
| Frontend AST / CABOL parse | Input is already CPS + metadata |

Separate (planned / adjacent) services over `Backend_artifacts.t`:

```ocaml
(* not in this package yet — contract sketch only *)
val evaluate_reference :
  Backend_artifacts.t -> Script_context.t list -> Eval_report.t
val evaluate_costs :
  ?pluc:Pluc.t -> Backend_artifacts.t ->
  [ `Unavailable | `Failed of Diagnostic.t list | `Ok of Cost_report.t ]
```

---

## 3. Pipeline sequence (§2.2)

0. Reset per-call process-global counters (var / span / UPLC names)  
1. *(reserved)* deterministic name supply from `Backend_config.deterministic_seed`  
2. *(partial)* language_id / version metadata echoed into diagnostics / artifacts  
3. **Admit field strategy** (ADR-039)  
   - `No_fields`: any `Cps_ast.TSelect` → hard **`BE-E010`**  
   - `Cabol_fields info`: pass-through for CABOL hierarchical fields  
4. CPS optimize at `config.optimization`  
5. CPS well-formedness (`Cps_validator`) → **`BE-CPS-WF`** on failure  
6. UPLC codegen (Plutus V3 / UPLC 1.1.0) → **`BE-CODEGEN`** on exception  
7. Structural validate pre-opt → **`BE-UPLC-STRUCT`** / **`BE-UPLC-STRUCT-W`**  
8. UPLC optimize  
9. Structural validate post-opt  
10. Optional semantic validate when `config.validate_semantics` → **`BE-UPLC-SEM`**  
11. Print (pretty / compact); optional Source Map v3 when `emit_source_map`  
12. Build `Backend_artifacts.t` (fingerprint = hex digest of `uplc_text`)

`emit_blueprint` / `emit_manifest` are **reserved config flags** only; pure
codegen does not assemble blueprint JSON (needs flat-encode / pluc outside).

---

## 4. `Backend_config.t`

| Field | Type | Notes |
|-------|------|-------|
| `target` | `Cardano_uplc_v3` | Only admitted target in M1 |
| `optimization` | `Optimization_level.t` | O0–O3 family |
| `pretty` | `bool` | Multi-line UPLC pretty-print preference |
| `validate_semantics` | `bool` | Optional post-opt UPLC semantic validator |
| `emit_source_map` | `bool` | Source Map v3 JSON when true |
| `emit_blueprint` | `bool` | **Reserved** — not assembled inside pure compile |
| `emit_manifest` | `bool` | **Reserved** — extensible manifest (ADR-037) later |
| `language_id` | `string` | Expected language id (echo / tooling) |
| `language_version` | `string` | Language version string |
| `compiler_version` | `string` | Compiler / backend build id |
| `deterministic_seed` | `string` | **Reserved** for per-call name supply |

Pure compile policy only: no evaluator / pluc / cost flags.

`Backend_config.default ()` → Cardano V3, O1, pretty, no optional emits.

---

## 5. `Backend_input.t`

| Field | Type | Notes |
|-------|------|-------|
| `program` | `Cps_ast.program` | Admitted CPS IR |
| `source_files` | `source_file list` | Paths (+ optional content) for maps/diagnostics |
| `field_strategy` | `No_fields \| Cabol_fields of field_info` | ADR-039 |
| `language_id` | `string` | Frontend language id |
| `language_version` | `string` | Frontend language version |
| `purpose` | `string option` | Free-form purpose tag (kernel types later) |
| `source_map_locs` | `source_map_locs option` | Optional FE name→loc tables (Phase D) |

### 5.1 Field strategy (ADR-039)

- **New frontends** always use `No_fields`. They must lower field access with
  primops / shared helpers before CPS. Prefer `Cps_builder` (no `TSelect` ctor).
- **CABOL** may supply precomputed `Cabol_fields of Field_analysis.field_info`
  so the backend never needs the surface AST.
- Hand-built / deserialized CPS that still contains `TSelect` under `No_fields`
  is rejected with **`BE-E010`** (defence-in-depth; negative fixture in tests).

### 5.2 CPS schema version (provisional)

| Component | Version label | Notes |
|-----------|---------------|-------|
| CPS IR surface | `cps-ast-0` provisional | `Cps_ast` in `cabol.cps`; no term-level spans yet |
| UPLC target | Plutus V3 / UPLC **1.1.0** | Codegen fixed in current pipeline |
| Source Map | v3 | When emitted; see §8 limitations |
| Diagnostic envelope | ADR-034-shaped `0` provisional | Codes in §6 |
| Artifacts record | `artifacts-0` provisional | Fields in §7 |

---

## 6. Diagnostic codes

Envelope: `Cabol_backend.Diagnostic.t` (severity, code, message, primary loc,
notes, help, origin, optional `language_id`). Independent of LSP/linol diagnostics
and of `Validator.validation_error`; map at the edge.

| Code | Severity | When |
|------|----------|------|
| **`BE-E010`** | Error | `TSelect` present under `No_fields` |
| **`BE-CPS-WF`** | Error | CPS well-formedness failed after optimize |
| **`BE-CODEGEN`** | Error | UPLC codegen raised / failed |
| **`BE-UPLC-STRUCT`** | Error | Structural validator errors (pre- or post-opt) |
| **`BE-UPLC-STRUCT-W`** | Warning | Structural validator warnings |
| **`BE-UPLC-SEM`** | Error | Optional semantic validator failed |

**Removed / never reintroduced:**

| Code | Status |
|------|--------|
| **`BE-000`** | Phase A stub “not-yet-implemented”; **removed** in Phase B |

Origins used by the backend path: primarily `Backend`. Callers may set other
origins when wrapping frontend diagnostics outside this function.

Helper: `Compile.error_be_e010 ~field ?language_id ()` for fixtures.

---

## 7. `Backend_artifacts.t`

Produced only on success (`Some` when no Error diagnostics):

| Field | Type | Notes |
|-------|------|-------|
| `uplc_program` | `Uplc_ast.program` | In-memory UPLC AST |
| `uplc_text` | `string` | Printed text (pretty or compact per config) |
| `uplc_compact_text` | `string option` | Compact form when available |
| `source_map_v3` | `string option` | Source Map v3 JSON, or `None` |
| `structural_report` | `{ pre_opt_ok; post_opt_ok; messages }` | Structural gate summary |
| `build_fingerprint` | `string` | Hex digest of `uplc_text` |

**Explicitly absent:** cost reports, pluc eval results, blueprint JSON, CBOR flat
bytes — those are outer services / assembly steps over this record.

### 7.1 Determinism

Repeated `compile_from_cps` with identical `(config, input)` must produce
byte-identical `uplc_text`, `source_map_v3` (when requested and normalized),
fingerprint, and diagnostic **code** sequence. Process-global counters are
reset at the start of each call. Concurrent in-process calls are **serialized**
by a process-wide mutex around the full `compile_from_cps` body (interim
isolation — not true per-call supplies). True independent name supplies and
`deterministic_seed` seeding remain future work; see
`lode/language-family/m2/glm-wave3/NAME-SUPPLY-IMPL.md`.

---

## 8. Source maps

- Optional `Backend_input.source_map_locs` carries FE-supplied `loc_map`,
  `use_locs`, `use_site_names`, and map JSON `file` (`output_file`).
  CABOL snapshots these after AST→CPS (before `compile_from_cps` resets
  `fresh_var_locs`).
- When `emit_source_map = true` and `source_map_locs = None`, maps still emit
  via span printing with **empty** loc tables (CPS-span / unlocated) — fine for
  non-CABOL scaffolding, not Class A CABOL maps.
- Absolute paths in map `sources` follow `source_files`; normalize before Class
  A golden comparison (ADR-032: strip host paths, timestamps, toolchain
  strings; stable entry order).
- Trust boundary: maps are **debug/audit** artifacts, not part of on-chain
  script identity.

---

## 9. `Cps_builder` (BE-005, light)

Module: `Cabol_backend.Cps_builder`.

- Mandatory `span` on term helpers (API shape for future attribution).
- Helpers: values, `halt` / `error`, `let_`, `letcont`, `app`, `cont_app`,
  `if_`, `prim`, `program`, plus `c00_accept` / `c00_reject` fixtures.
- **No `TSelect` constructor** — correct for `No_fields` frontends.
- `Cps_ast.term` does not store spans yet; spans are currently discarded after
  the mandatory parameter (documented on the `.mli`).

---

## 10. Mock contract

`Cabol_backend.Mock.compile_from_cps` shares the real signature:

- `No_fields` + any `TSelect` → `BE-E010`, `artifacts = None`
- otherwise → synthetic success with deterministic fake `uplc_text` /
  fingerprint (no real codegen)

Use Mock for orchestration tests; use real `Compile` for UPLC correctness.

---

## 11. Version matrix (summary)

| Surface | Label | Id |
|---------|-------|----|
| This document | provisional | `0.1.0-provisional` |
| `compile_from_cps` API | provisional / stable-candidate path | M1 |
| CPS IR | provisional | `cps-ast-0` |
| Artifacts | provisional | `artifacts-0` |
| Diagnostics | provisional | ADR-034 envelope + codes above |
| UPLC print / maps | UPLC 1.1.0 + Source Map v3 | with §8 caveats |

Promotion to **stable** requires BE-014 checklist: published contract, CABOL
migration confidence, PasCard smoke, and explicit ADR-031 approval — not this
draft alone.

---

## 12. Related docs

- `lode/language-family/m1/M1-BRIEF.md` — phase plan  
- `lode/language-family/m1/BE-001-orchestration.md` — pre-extract glue inventory  
- `lode/language-family/m1/PROGRESS.md` — phase status  
- `lode/language-family/PROGRAMME-PLAN.md` §2.2 — sequence authority  
- Curated `.mli`: `src/backend/*.mli`
