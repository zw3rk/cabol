# /goal — Wave 5: Spirit retention + SC ergonomics

**Status:** **OPEN**  
**Created:** 2026-08-07  
**Critique:** [`../critical-review/qwen38-spirit-ergonomics-review.md`](../critical-review/qwen38-spirit-ergonomics-review.md)  
**Baseline closed:** product-hard DEF-001…013; next-backlog CRIT/HIGH DEF-018…023  
**Living status:** create `WAVE5-STATUS.md` on start  

---

> **2026-08-29 current-tree correction:** the deep
> [four-language support and ergonomics audit](../critical-review/four-language-post-l4-audit-2026-08-28/FOUR-LANGUAGE-ERGONOMICS-AUDIT.md)
> supersedes this 2026-08-07 capability snapshot for execution planning. In
> particular, Karda's table dialect is retired, route/source truth and the
> dual Spending ABI are blockers, and no language generally lowers its full
> checked surface. Track the current blockers in the post-L4 checklist
> FL-W-1-12…15 and the bounded ancestor-completeness programme in its Wave 6.
> Do not execute table-specific W5 items without a new approved design.

---

## 0. Why this wave

qwen3.8-max spirit/ergonomics review (2026-08-07):

| Lang | Spirit | SC fidelity | Verdict |
|------|-------:|------------:|---------|
| PasCard | 8 | 7 | **keep spirit** — fixture residual + no LSP are main risks |
| AdaBasic | 7 | 6 | **keep spirit, mildly diluting** — host/residual split |
| Karda | 5 | 6 | **teaching shell only** — surface too shallow for table spirit |
| CardaLog | 7 | 7 | **keep spirit** — kill Prolog expectations |
| CABOL host | 8 | 8 | **keep spirit** — multi-require / host-IF boundary |

Ergonomics rank: CABOL host > PasCard > AdaBasic > CardaLog > Karda.

**Theme of Wave 5:** make each language *feel like itself* while writing honest residual smart contracts — without reopening product-hard theater.

### Not this goal

- Full commercial ISO Pascal / BASIC / SQL / Prolog  
- Re-open DEF-001…013 as CRIT without new VERIFY evidence  
- Public release train  

---

## 1. Orchestration

Same family law as product-hard / next-backlog:

- FE via worktrees + **glm-lane** MMs (one GLM per cwd)  
- Substrate kernel/backend on controller or dedicated worktrees  
- Maintain `WAVE5-STATUS.md` every wave  
- Optional mid/end **qwen3.8-max** re-critique  

Suggested waves:

| Wave | Focus |
|------|--------|
| W5-A | Residual honesty labels + shared vocabulary (docs/backend) |
| W5-B | FE spirit sugar + error locality (4 MMs) |
| W5-C | LSP skeletons or deferred beachhead (if not deferred) |
| W5-D | Cross-family golden + cost/exit-code parity |
| W5-E | Examples/site polish + DEF-029/030/032 |

---

## 2. Task backlog (W5-001…W5-055)

Source: qwen3.8-max §5, plus controller add-ons for open DEF polish and site.

### Spirit

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-001** | HIGH | pascard | Case/when identity in residual lowering | Residual C01 path preserves case/when source spans; not fixture-opaque only |
| **W5-002** | HIGH | adabasic | BASIC/COBOL verbs in residual artifacts | PROGRAM/FOR EACH/ACCEPT spans survive residual compile diagnostics |
| **W5-003** | MED | karda | Bounded table WHERE sugar | `ROW … WHERE` (bounded) without changing THRESHOLD residual honesty |
| **W5-004** | HIGH | cardalog | Horn-rule shape in explain | explain maps FACT/RULE → fold without Prolog claims |
| **W5-005** | MED | backend | CABOL residual naming trace | Residual_c01 / host artifacts traceable to COBOL names where residual path |
| **W5-006** | LOW | site | Publish spirit matrix | family-site page: spirit, non-goals, residual status per lang |

### Ergonomics

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-007** | HIGH | pascard | require/case error locality | Diagnostics point at exact when/require line |
| **W5-008** | HIGH | adabasic | Unified host/residual mode switch | CLI `--mode=host\|residual` (or equivalent) reports mode clearly |
| **W5-009** | MED | karda | Table eval readability | eval prints row contributions + threshold delta + reject reason |
| **W5-010** | MED | cardalog | Explain FORBID traces | explain shows forbidden fact/rule path with IDs |
| **W5-011** | HIGH | lsp | Shared FE diagnostic protocol | Schema for parse/residual errors across FEs |
| **W5-012** | MED | tooling | Cost CLI parity | Shared cost JSON fields across FE CLIs |

### Residual honesty

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-013** | CRIT | backend+pascard | Reduce fixture-only residual opacity | Document + warn when C01/C06 is fixture-injected; progress toward source residual where feasible |
| **W5-014** | HIGH | backend | Label host vs residual artifacts | Artifacts carry `mode: host\|residual` metadata |
| **W5-015** | HIGH | docs | Residual capability matrix | docs list SC.OUTPUTS, MAP_SUM, THRESHOLD, N>8, Map_ada, Constr secondary |
| **W5-016** | HIGH | pascard | Explicit residual-fixture flag/warning | compile warns when SC residual depends on fixture inject |
| **W5-017** | MED | adabasic | Residual output budget guard | cost/eval fails with explicit bound when outputs fold exceeds budget |
| **W5-018** | HIGH | karda | Package API boundary docs | Constr-row/biloc marked package API not surface (harden) |
| **W5-019** | MED | cardalog | Disclose outputs-list API usage | CLI notes when SC outputs residual API used vs surface FACT/RULE |

### Surface depth

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-020** | HIGH | pascard | value/datum require sugar | require-value / require-datum residual predicates + example |
| **W5-021** | HIGH | adabasic | Bounded DIM residual lowering | DIM residual constants with cost note |
| **W5-022** | MED | karda | Table aggregation verbs | SUM/COUNT/MAX residual threshold folds (bounded) |
| **W5-023** | MED | cardalog | Bounded finite joins | finite two-rel join → residual when sizes bounded |
| **W5-024** | HIGH | kernel | Shared SC predicate kernel | output/value/address/datum checks for FE residuals |
| **W5-025** | MED | pascard | Variant schema residual mapping | blueprint-compatible variant/redeemer residual |
| **W5-026** | LOW | backend | Multi-require residual spike note | options doc without reopening DEF-001…013 as CRIT |

### Tooling / LSP

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-027** | CRIT | lsp+pascard | PasCard LSP skeleton | parse diagnostics + hover + completion for case/require |
| **W5-028** | HIGH | lsp+adabasic | AdaBasic LSP skeleton | PROGRAM/FOR EACH/ACCEPT diagnostics |
| **W5-029** | MED | lsp+karda | Karda LSP skeleton | TABLE/ROW/THRESHOLD diagnostics |
| **W5-030** | MED | lsp+cardalog | CardaLog LSP skeleton | FACT/RULE/FORBID diagnostics |
| **W5-031** | MED | tooling | Blueprint/pluc parity | shared blueprint schema validate across FEs |
| **W5-032** | LOW | tooling | compile --watch | rebuild examples with change diagnostics |

### Examples / docs

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-033** | HIGH | docs | examples/README index | each example: spirit, host/residual, CLI, gaps |
| **W5-034** | HIGH | pascard | C01/C06 example parity | residual examples honest after W5-013/016 |
| **W5-035** | MED | adabasic | host-fold vs residual comparison example | tiny host-fold + residual comparison in README |
| **W5-036** | MED | karda | Package API example banner | Constr-row/B+I example marked package API |
| **W5-037** | MED | cardalog | FORBID policy example | rejection + finite-not-Prolog note |
| **W5-038** | LOW | site | Teaching vs product tutorials | split host-fold teaching from residual product |

### Substrate

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-039** | HIGH | kernel | Shared residual AST | FOR EACH / MAP_SUM / THRESHOLD / ACCEPT nodes shared |
| **W5-040** | HIGH | backend | UPLC cost annotations | per-fold cost consumed by FE cost CLIs |
| **W5-041** | MED | kernel | Bound recursive sum docs/tests | N>8 recursive sum bound explicit |
| **W5-042** | MED | backend | ScriptContext adapter | normalize outputs/datums/values/addresses for FE lower |
| **W5-043** | LOW | kernel | residual_ir_version stamp | all residual artifacts versioned |

### Cross-lang agreement

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-044** | HIGH | docs | Shared residual vocabulary | SC.OUTPUTS, RESIDUAL, MAP_SUM, THRESHOLD, ACCEPT/REJECT |
| **W5-045** | HIGH | tooling | Cross-family golden tests | equivalent C01-like policy across FEs |
| **W5-046** | MED | docs | language_id warning | stamp alone ≠ surface residual depth |
| **W5-047** | MED | backend | Validator exit-code contract | shared exit codes for accept/reject/error |
| **W5-048** | LOW | docs | DEF polish tracker | DEF-029/030/032 owners |

### Open polish from prior waves (fold in)

| ID | Sev | Lane | Title | DoD |
|----|-----|------|-------|-----|
| **W5-049** | MED | kernel | DEF-029 residual SC process ACL | policy note + negative test or wontfix |
| **W5-050** | LOW | family | DEF-030 c01-agreement ≥10 cases | expand observational matrix |
| **W5-051** | LOW | backend | DEF-032 debug source maps | optional emit_source_map debug flag docs |
| **W5-052** | LOW | docs | DEF-015 c01 residual lead | c01-agreement summary residual-first |
| **W5-053** | MED | site | Sync family-site examples | site snippets match examples/* after Wave 5 sugar |
| **W5-054** | HIGH | controller | WAVE5-STATUS living file | every W5-ID open/partial/done/wontfix + evidence |
| **W5-055** | MED | controller | Wave-5 qwen re-critique | spirit scores re-check after W5-A/B |

---

## 3. Priority cut for first sprint (suggested)

**Must (spirit + honesty):** W5-054, W5-013, W5-014, W5-015, W5-016, W5-018, W5-033, W5-044, W5-007, W5-008  

**Should (surface that preserves spirit):** W5-003, W5-020, W5-022, W5-004, W5-009, W5-010  

**Could (LSP beachhead):** W5-027 first (PasCard), then W5-028…030  

**Won't this wave unless asked:** commercial multi-validator, unbounded Datalog, full SQL Karda  

---

## 4. Goal prompt (paste into `/goal`)

```
GOAL: Wave 5 spirit retention + SC ergonomics per
lode/language-family/GOAL-WAVE5-SPIRIT-ERGONOMICS.md

Critique: lode/critical-review/qwen38-spirit-ergonomics-review.md
Baseline closed: product-hard DEF-001…013; next-backlog CRIT/HIGH.

Raise FE spirit scores and ergonomics without residual theater.
Maintain WAVE5-STATUS.md for W5-001…055.

ANTI-EARLY-EXIT:
- No completed=true while CRIT W5-013/027 open unless user wontfix.
- No claiming full table/SQL for Karda surface; no Prolog for CardaLog;
  no “surface residual SC” for fixture-only without warning.
- FE via worktrees + glm-lane MMs; multi-session status every wave.

ORCHESTRATION:
- W5-A honesty docs/vocabulary/mode labels (controller + backend)
- W5-B 4 FE MMs spirit sugar + error locality
- W5-C PasCard LSP skeleton (or explicit deferral)
- W5-D cross-family golden + cost/exit codes
- W5-E site/examples + DEF polish; qwen re-critique

START:
1) Create WAVE5-STATUS.md all open.
2) Land W5-A honesty package.
3) Spawn 4 FE MMs for W5-B batch.
4) Loop CRIT/HIGH spirit+honesty tasks; then LSP beachhead.
```

---

## 5. Related

- Status next-backlog: `NEXT-BACKLOG-STATUS.md`  
- Site: `docs/family-site/`  
- Skip manifest: `SKIP-MANIFEST.md`  
