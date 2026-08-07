## 1. Spirit retention

| Lang | Spirit | Concrete wins / losses |
|---|---:|---|
| **PasCard** | **8** | Wins: `.pascard` `case/when`, `require-*`, `purpose`, schema/blueprint/pluc retain Pascal-ish typed validator feel. Losses: residual `C01/C06` via fixture inject + `BE-009`, no FE LSP, recursive-sum `N>8` feels like kernel API more than Pascal surface. |
| **AdaBasic** | **7** | Wins: `PROGRAM`, `FOR EACH`, `ACCEPT`, full CLI `compile/eval/cost/explain/format` preserve teaching BASIC/COBOL ergonomics. Losses: `DIM/IF/EVALUATE` residual coverage thin; host-fold vs residual `MAP_SUM`/`SC.OUTPUTS` split is visible cognitive debt. |
| **Karda** | **5** | Wins: `TABLE/ROW/THRESHOLD` gives immediate table/threshold mental model; CLI cost helps. Losses: bulk algebra/select/join absent; Constr-row recursion and biloc `B+I` are package APIs, not surface, diluting array/table identity. |
| **CardaLog** | **7** | Wins: `FACT/RULE/FORBID/THRESHOLD` and `explain` keep finite Datalog/Horn policy flavor. Losses: not unbounded Prolog; outputs-list residual API sits outside surface; rule depth mostly collapses to threshold fold. |
| **CABOL host** | **8** | Wins: strongest COBOL identity, full compiler, LSP, Blaster proofs, `residual_c01` product path. Losses: surface multi-require→residual wontfix; host-IF teaching parallel can blur residual product boundary. |

## 2. SC mapping fidelity

| Lang | Fidelity | Theater risk |
|---|---:|---|
| **PasCard** | **7** | `require-lt`, `lovelace-leq`, case accept/reject map plausibly to ScriptContext/Value checks. Risk: fixture-injected `C01/C06` can appear source-derived unless `BE-009` provenance is explicit. |
| **AdaBasic** | **6** | `FOR EACH RESIDUAL o IN SC.OUTPUTS >= 9` is an honest output-fold shape. Risk: tiny host-fold UPLC examples may be mistaken for residual validators; `ACCEPT` lacks richer output/address/value predicates. |
| **Karda** | **6** | `THRESHOLD` as bounded sum is honest and cheap. Risk: `TABLE` can imply on-chain lookup or SQL-ish algebra; package APIs may be read as surface capability. |
| **CardaLog** | **7** | Finite facts/rules → threshold fold is honest for policy gates. Risk: Datalog syntax invites expectations of recursion, joins, negation, or unbounded derivation; outputs-list API is a residual backdoor. |
| **CABOL host** | **8** | `residual_c01` + proofs is the most product-honest path. Risk: host-IF teaching examples and multi-require wontfix create expectation gaps if docs do not separate teaching from residual. |

## 3. Ergonomics

Rank: **1 CABOL host**, **2 PasCard**, **3 AdaBasic**, **4 CardaLog**, **5 Karda**.

Top pain points:

1. No FE LSP for `pascard/adabasic/karda/cardalog`; host-only LSP creates uneven family ergonomics.
2. PasCard residual locality weak where `C01/C06` depends on fixture inject + `BE-009` rather than direct source lowering.
3. AdaBasic/CardaLog “two worlds” split: host-fold teaching examples vs residual folds require explicit mode labeling.
4. Karda surface is too shallow; package APIs for Constr-row/B+I are discoverable only through library history.
5. Error spans often land in lowered fold/kernel artifacts, not source verb/row/rule.
6. Cost visibility is uneven; `cost/explain` parity and budget guards are incomplete.
7. Missing shared ScriptContext sugar: output filters, datum/hash, address, Value predicates.
8. Docs/examples drift across `examples/{pascard,adabasic,karda,cardalog}` and `backend/residual_c01`.
9. `language_id` stamp alone can mislead; surface residual depth needs separate evidence.
10. Open `DEF-029/030/032` polish blocks confidence in residual acceptance criteria.

## 4. Cross-family issues

- **Shared residual vocabulary**: `SC.OUTPUTS`, `RESIDUAL o`, `MAP_SUM`, `THRESHOLD`, `ACCEPT/REJECT` need one canonical spec, likely `docs/residual/vocabulary.md`.
- **Agreement**: cost JSON, exit codes, blueprint/pluc validity, and residual mode metadata should be identical across FE CLIs.
- **Docs drift**: examples must state `host` vs `residual`, capability limits, and that `language_id` ≠ surface residual.
- **Missing spirit-preserving sugar**: bounded `WHERE/SELECT` for Karda, `require-value/datum/address` for PasCard, bounded `DIM` for AdaBasic, finite joins/forbid traces for CardaLog; these improve identity without lying about residual depth.

## 5. Wave-5 task backlog

### Spirit

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-001 | HIGH | pascard | Preserve case/when identity in residual lowering | `examples/pascard/c01_case_redeemer.pascard` compiles to residual C01 without fixture-only injection and `BE-009` records source-derived hash. |
| W5-002 | HIGH | adabasic | Preserve BASIC/COBOL verbs in residual artifacts | `examples/adabasic/def006.ab` preserves `PROGRAM/FOR EACH/ACCEPT` source spans in lowered residual artifact. |
| W5-003 | MED | karda | Add bounded table WHERE sugar | `examples/karda/threshold.karda` supports bounded `ROW ... WHERE` while `THRESHOLD` semantics remain unchanged. |
| W5-004 | HIGH | cardalog | Preserve Horn-rule shape in explain | `examples/cardalog/payment_ok.cl` explain shows `FACT/RULE`-to-fold mapping without Prolog claims. |
| W5-005 | MED | backend | Keep CABOL host COBOL naming in residual | `backend/residual_c01` artifacts include COBOL paragraph/section names traceable to host source. |
| W5-006 | LOW | site | Publish spirit matrix | `site/language-spirit.md` lists spirit, non-goals, residual status for PasCard/AdaBasic/Karda/CardaLog/CABOL host. |

### Ergonomics

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-007 | HIGH | pascard | Improve require/case error locality | CLI diagnostic for `examples/pascard/c01_case_redeemer.pascard` points to exact `when`/`require-*` line. |
| W5-008 | HIGH | adabasic | Unified host/residual mode switch | `cabol adabasic compile --mode=host|residual` reports mode differences for `examples/adabasic` in one command. |
| W5-009 | MED | karda | Improve table eval readability | `cabol karda eval examples/karda/threshold.karda` prints row contributions, threshold delta, and reject reason. |
| W5-010 | MED | cardalog | Explain FORBID traces | `cabol cardalog explain examples/cardalog/forbid_payment.cl` shows forbidden fact/rule path with IDs. |
| W5-011 | HIGH | lsp | Shared FE diagnostic protocol | `lsp/diagnostics.md` plus JSON schema covers parse/residual errors for PasCard/AdaBasic/Karda/CardaLog. |
| W5-012 | MED | tooling | Cost CLI parity | All four FE CLIs emit identical cost JSON fields defined in `tooling/cost_schema.json`. |

### Residual honesty

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-013 | CRIT | backend | Remove fixture-only residual injection | `backend/residual_c01` emits C01/C06 validators from frontend AST or explicit manifest; `BE-009` updated. |
| W5-014 | HIGH | backend | Label host vs residual artifacts | Every build artifact under `examples/*/build` carries `mode: host|residual` and language_id stamp. |
| W5-015 | HIGH | docs | Publish residual capability matrix | `docs/residual/capability-matrix.md` lists `SC.OUTPUTS`, `MAP_SUM`, `THRESHOLD`, `N>8` recursion, Constr Value secondary, Map_ada. |
| W5-016 | HIGH | pascard | Explicit residual fixture flag | `pascard compile --residual-fixture` warns when C01/C06 depends on fixture injection rather than source proof. |
| W5-017 | MED | adabasic | Add residual output budget guard | `adabasic cost` fails with explicit bound when `FOR EACH SC.OUTPUTS` exceeds budget in `examples/adabasic`. |
| W5-018 | HIGH | karda | Declare package API boundary | `docs/karda/residual.md` marks Constr-row recursive and biloc `B+I` as package APIs, not surface. |
| W5-019 | MED | cardalog | Disclose outputs-list API usage | CardaLog CLI prints when outputs-list residual API is used instead of surface `FACT/RULE` lowering. |

### Surface depth

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-020 | HIGH | pascard | Add value/datum require sugar | `examples/pascard/require_value.pascard` compiles `require-value-leq` and `require-datum-hash` to residual predicates. |
| W5-021 | HIGH | adabasic | Add bounded DIM residual lowering | `examples/adabasic/dim_residual.ab` lowers bounded `DIM` scalars/arrays to residual constants with cost note. |
| W5-022 | MED | karda | Add table aggregation verbs | `examples/karda/agg.karda` supports `SUM/COUNT/MAX` over rows as residual threshold folds. |
| W5-023 | MED | cardalog | Add bounded finite joins | `examples/cardalog/bounded_join.cl` compiles finite two-rule join to residual threshold when sizes bounded. |
| W5-024 | HIGH | backend | Shared ScriptContext predicate kernel | `kernel/sc_predicates.ml` exposes output/value/address/datum checks used by all FE residual lowerings. |
| W5-025 | MED | pascard | Variant schema residual mapping | `examples/pascard/schema_variant` emits blueprint-compatible variant/redeemer schema with residual purpose. |
| W5-026 | LOW | backend | Multi-require residual evidence spike | `docs/backend/multi-require-spike.md` records options for CABOL host multi-require residual without reopening DEF-001..013 as CRIT. |

### Tooling/LSP

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-027 | CRIT | lsp | PasCard LSP skeleton | `lsp/pascard` provides parse diagnostics, hover, and completion for `case/when/require-*`. |
| W5-028 | HIGH | lsp | AdaBasic LSP skeleton | `lsp/adabasic` provides `PROGRAM/FOR EACH/ACCEPT` completion and inline diagnostics. |
| W5-029 | MED | lsp | Karda LSP skeleton | `lsp/karda` provides `TABLE/ROW/THRESHOLD` diagnostics and row-type hover. |
| W5-030 | MED | lsp | CardaLog LSP skeleton | `lsp/cardalog` provides `FACT/RULE/FORBID` diagnostics and threshold hover. |
| W5-031 | MED | tooling | Blueprint/pluc parity | All FE `blueprint` outputs validate against shared schema in `tooling/blueprint` and produce pluc-compatible artifacts. |
| W5-032 | LOW | tooling | Add compile watch mode | `cabol <lang> compile --watch` rebuilds examples under `examples/*` with changed-file diagnostics. |

### Examples/docs

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-033 | HIGH | docs | Examples index with residual status | `examples/README.md` maps each example to spirit, host/residual mode, CLI commands, known gaps. |
| W5-034 | HIGH | pascard | C01/C06 example parity | `examples/pascard/c01*` and `examples/pascard/c06*` compile/check with no fixture-only warning after W5-013. |
| W5-035 | MED | adabasic | Tiny host-fold example with comparison | `examples/adabasic/host_fold_tiny` includes UPLC cost trace and explicit residual comparison. |
| W5-036 | MED | karda | Package API example boundary | `examples/karda/constr_row_api` demonstrates Constr-row/B+I as package API with docs banner. |
| W5-037 | MED | cardalog | FORBID policy example | `examples/cardalog/forbid_payment` explains rejection and distinguishes finite Datalog from Prolog. |
| W5-038 | LOW | site | Split teaching vs product tutorials | `site/tutorials` separates teaching host-fold examples from residual validator product paths. |

### Substrate

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-039 | HIGH | kernel | Shared residual AST | `kernel/residual_ast.ml` represents `FOR EACH`, `MAP_SUM`, `THRESHOLD`, `ACCEPT/REJECT` for all FEs. |
| W5-040 | HIGH | backend | UPLC cost annotations | `backend/uplc_cost` emits per-fold cost annotations consumed by FE `cost` commands. |
| W5-041 | MED | kernel | Bound recursive sum API | `kernel/recursive_sum` documents/tests explicit bound behavior for `N>8` recursive sum API. |
| W5-042 | MED | backend | ScriptContext adapter | `backend/script_context_adapter` normalizes outputs, datums, values, addresses for FE residual lowering. |
| W5-043 | LOW | kernel | Residual IR version stamp | All residual artifacts include `residual_ir_version` from `kernel/residual_ir_version.ml`. |

### Cross-lang agreement

| ID | Sev | Lane | Title | DoD |
|---|---|---|---|---|
| W5-044 | HIGH | docs | Shared residual vocabulary spec | `docs/residual/vocabulary.md` defines `SC.OUTPUTS`, `RESIDUAL o`, `MAP_SUM`, `THRESHOLD`, `ACCEPT`, `REJECT`. |
| W5-045 | HIGH | tooling | Cross-family golden tests | `tooling/golden/cross_family` compares equivalent C01-like policy across PasCard/AdaBasic/Karda/CardaLog. |
| W5-046 | MED | docs | language_id warning | `docs/residual/language-id.md` states language_id stamp alone does not prove surface residual depth. |
| W5-047 | MED | backend | Validator exit-code contract | All CLIs use validator decision codes documented in `docs/cli/exit_codes.md` and implemented in backend. |
| W5-048 | LOW | docs | DEF polish tracker | `docs/def-polish.md` tracks DEF-029/030/032 status, owners, and non-goals. |

## 6. One-line verdict

- **PasCard**: keep spirit — strongest typed validator identity, but fixture-inject residual and missing LSP must be cleaned.
- **AdaBasic**: keep spirit, mildly diluting — teaching ergonomics are real, but host/residual split must be explicit.
- **Karda**: teaching shell only — table/threshold flavor exists, but surface lacks genuine bulk algebra.
- **CardaLog**: keep spirit — finite policy Datalog is honest if docs kill Prolog expectations.
- **CABOL host**: keep spirit — most product-ready residual path, with multi-require and host-IF boundary as main risks.
