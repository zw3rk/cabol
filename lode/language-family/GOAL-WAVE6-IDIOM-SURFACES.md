# /goal — Wave 6: Idiomatic surfaces (Gemini redesign track)

**Status:** **OPEN** (design ready; not auto-started)  
**Created:** 2026-08-07  
**Authority:** [`GEMINI-IDIOM-REDESIGN-2026-08-07.md`](./GEMINI-IDIOM-REDESIGN-2026-08-07.md)  
**Baseline closed:** product-hard; next-backlog CRIT/HIGH; Wave 5 gating cut  
**Living status:** create `WAVE6-STATUS.md` on start  

---

## 0. Goal

Raise **language-family spirit** to match Gemini’s idiomatic redesigns **without residual theater**:

1. Dual-parse / desugar to residual IR (keep current surfaces green during migration).  
2. Shared SC residual predicates so the **Vested Vault** demo is honest in stages.  
3. Per-FE idiom milestones: Wirth PasCard, QBasic AdaBasic, bare Horn CardaLog, schema Karda.  

### Not this goal

- Full ISO Pascal / commercial VB / SWI-Prolog / full SQL / K interpreter  
- Unbounded on-chain backtracking or SQL  
- Re-open product-hard CRIT without VERIFY  
- Claiming vault methods product-residual before substrate  

---

## 1. Phases & DoD

### Phase 6A — Substrate SC predicates (kernel + backend)

| ID | Title | DoD |
|----|-------|-----|
| **W6-001** | Signatories residual projector | residual/host path: “pkh in signers” observational accept/reject |
| **W6-002** | Validity interval lower bound residual | compare deadline vs lower bound under BE-009 |
| **W6-003** | valuePaidTo / sum outputs to address | residual fold filter by address bytes |
| **W6-004** | Datum Constr field project residual | beneficiary/deadline/min_payout extract tests |
| **W6-005** | Shared residual IR nodes | document ACCEPT/REJECT/fold/SC-predicate AST shared by FEs |

### Phase 6B — PasCard Wirth surface

| ID | Title | DoD |
|----|-------|-----|
| **W6-010** | Optional strict mode / dual-parse | `program X;` `begin…end.` parse → existing Ast |
| **W6-011** | `:=` and `var` section | desugar to Let/seq |
| **W6-012** | `case of … else … end;` | map to Case/when |
| **W6-013** | `{…}` / `(*…*)` comments | lexer |
| **W6-014** | Wirth vault teaching + fixture-residual demos | examples + residual_mode labels |
| **W6-015** | Error locality on Wirth punctuation | diagnostics point at `;`/`end` |

### Phase 6C — AdaBasic QBasic surface

| ID | Title | DoD |
|----|-------|-----|
| **W6-020** | `END IF` / `END SELECT` required multi-line | parse + pretty |
| **W6-021** | `FOR EACH x IN coll … NEXT x` residual desugar | same residual as FOR EACH RESIDUAL where applicable |
| **W6-022** | Optional `LET` | sugar for assign |
| **W6-023** | `SELECT CASE` residual/host | map to EVALUATE/case |
| **W6-024** | Vault AdaBasic staged demos | host-fold + fixture-residual |
| **W6-025** | mode= residual labels on new sugar | W5-008 preserved |

### Phase 6D — CardaLog bare Horn

| ID | Title | DoD |
|----|-------|-----|
| **W6-030** | Dual-parse bare `p(…).` / `h :- b.` | FACT/RULE still accepted |
| **W6-031** | Goal `:- constraint.` | maps to residual accept path |
| **W6-032** | Deprecate THRESHOLD-only as sole form | THRESHOLD remains alias |
| **W6-033** | Finite context-fact inject API | signers/redeemer as facts (host/fixture) |
| **W6-034** | Vault CardaLog `authorized` goal demo | staged honesty |
| **W6-035** | Explicit ban unbounded cut/list recursion on-chain | docs + tests refuse product claim |

### Phase 6E — Karda tabular (then relational / K later)

| ID | Title | DoD |
|----|-------|-----|
| **W6-040** | Schema header `TABLE T (c:ty,…)` | parse + residual fold on column |
| **W6-041** | Row block `{…}` or multi-ROW | residual amounts |
| **W6-042** | `CONSTRAINT name IS SUM(col) >= N` | residual threshold |
| **W6-043** | ASSERT alias | residual accept |
| **W6-044** | Vault Karda relational **stub** labeled partial | until 6A aggregates ready |
| **W6-045** | Spike only: K/APL `+/` residual fold note | no product claim without cost bound |

### Phase 6F — Cross-family vault showcase

| ID | Title | DoD |
|----|-------|-----|
| **W6-050** | Spec: vested vault ADR | datum/redeemer/checks + stage matrix |
| **W6-051** | Four FE teaching host-fold vaults | compile green |
| **W6-052** | Four FE fixture-residual vaults | fixture-residual warnings |
| **W6-053** | Residual SC vault when 6A complete | observational accept/reject multi-blob |
| **W6-054** | family-site vault comparison page | honest stages |
| **W6-055** | WAVE6-STATUS + suite green | AC |

---

## 2. Orchestration

```
Coordinator
  6A kernel/backend (serial or 2 worktrees)
  6B–6E four FE MMs + glm-lane (after 6A unlocks vault residual)
  6F demos + site
```

**Law:** one MM+GLM per worktree; residual_mode honesty; no SQL/Prolog/full-Wirth product claims without evidence.

---

## 3. Goal prompt (paste when starting)

```
GOAL: Wave 6 idiomatic surfaces per
lode/language-family/GOAL-WAVE6-IDIOM-SURFACES.md
Authority: GEMINI-IDIOM-REDESIGN-2026-08-07.md

Dual-parse Wirth/QBasic/Horn/schema surfaces; desugar to residual IR;
stage Vested Vault demos; substrate SC predicates first (6A).

ANTI-EARLY-EXIT:
- No completed=true while W6-001…005 open if residual vault claimed.
- No full Prolog/SQL/K residual product claims.
- Dual-parse: old surfaces stay green.
- FE via worktrees + glm-lane MMs.

START:
1) WAVE6-STATUS all open
2) Land 6A SC predicates + tests
3) Spawn FE MMs for 6B–6E dual-parse
4) Stage vault demos; suites green
```

---

## 4. Success metrics (spirit)

| FE | Exit spirit bar (Wave 6) |
|----|--------------------------|
| PasCard | Recognizably Wirth-ish dual-parse; vault teaching compiles |
| AdaBasic | END IF / FOR NEXT residual; SELECT CASE |
| CardaLog | Bare Horn dual-parse; goal directive |
| Karda | Schema+CONSTRAINT residual; not ROW-only dump |

Full Gemini vault residual SC = **6A + 6F-053**, not a syntax-only PR.
