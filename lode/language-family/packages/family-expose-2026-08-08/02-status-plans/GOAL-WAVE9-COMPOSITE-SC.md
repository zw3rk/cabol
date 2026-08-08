# /goal — Wave 9: Residual SC composite claim + vault single-script S3

**Status:** **CLOSED** (W9-001…003,005,007 done; W9-004/006 wontfix; LINQ/CardaSQL deferred)  
**Created:** 2026-08-08  
**Authority:** This file + [`WAVE9-PLAN.md`](./WAVE9-PLAN.md)  
**Baseline closed:** Wave 8 authentic FE residual SC + vault S3 multi-blob demos  
([`WAVE8-STATUS.md`](./WAVE8-STATUS.md))  
**Living status:** [`WAVE9-STATUS.md`](./WAVE9-STATUS.md)  
**Careful plan + prompt:** [`WAVE9-PLAN.md`](./WAVE9-PLAN.md), [`GOAL-PROMPT-WAVE9.md`](./GOAL-PROMPT-WAVE9.md)

---

## 0. Goal

1. Ship **single residual UPLC** for vault **claim** composition:  
   signer membership ∧ validity lower ∧ valuePaidTo ≥ min (SC Data walk).  
2. Rebase multi-FE vault S3 demos on that composite path with honest `[RESIDUAL-SC]`.  
3. Ship residual **cancel** compile + FE demos (custodian signed).  
4. Optional-hard: residual **vault datum** projection in claim.  
5. Bounded authentic FE depth (one item per FE) **without** LINQ or CardaSQL.  
6. Close or wontfix CABOL multi-require residual truth (**DEF-018**).  
7. Docs/matrix honesty for composite vs multi-blob.

### Not this goal

- AdaBasic **LINQ** (deferred — `ADABASIC-LINQ-W8.md`).  
- **CardaSQL** package (deferred — `BACKLOG-CARDASQL.md`).  
- Full SQL on-chain in Karda; unbounded Prolog.  
- FE LSP.  
- Blaster hybrid bank residual parity (separate track).  
- Claiming S3 single-script if only multi-blob host ∧ remains.

---

## 1. Engineering law

| Law | Detail |
|-----|--------|
| Dual-parse | Legacy W7/W8 surfaces stay green |
| Residual only | Composite = residual CPS requires over SC projectors |
| residual_mode | Product claim/cancel stamp Residual / `[RESIDUAL-SC]` |
| FE process | worktrees + glm-lane preferred; controller substrate |
| Deferred freeze | LINQ + CardaSQL — **no implementation this wave** |

---

## 2. Gating IDs

| ID | Title | DoD (product-hard) |
|----|-------|-------------------|
| **W9-001** | Substrate residual claim compose | One residual UPLC; −/+ BE-009 matrix; stamp Residual |
| **W9-002** | Vault S3 composite demos ×4 | Surface → composite; suite single-artifact multi-leg fails; vault.html |
| **W9-003** | Cancel residual path | compile + ≥2 FE demos + −/+ |
| **W9-004** | Datum residual leg | Residual datum fields in claim **or** user wontfix |
| **W9-005** | FE dual-parse depth ×4 | One bounded depth item per FE from plan menu |
| **W9-006** | CABOL multi-require residual | DEF-018 close or wontfix with evidence |
| **W9-007** | Docs + matrix honesty | capability matrix + API note + deferred stamps |

### Deferred (not Wave 9 implementation)

| Item | Doc |
|------|-----|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` |
| CardaSQL package | `BACKLOG-CARDASQL.md` |

---

## 3. Orchestration

```
Wave 0: docs/status/plan/prompt
Wave 1: controller — composite claim + cancel compile (W9-001)
Wave 2: FE×4 multi-leg → composite (W9-002)
Wave 3: FE depth W9-005 (glm-lane)
Wave 4: cancel demos + optional datum (W9-003/004)
Wave 5: CABOL DEF-018 (W9-006)
Wave 6: suites + SCRATCH + docs (W9-007)
```

**Start:** Wave 1 substrate composite — **not** LINQ, CardaSQL, or FE LSP.

---

## 4. AC complete when

- [x] W9-001…003, W9-005…007 `done` or user `wontfix`  
- [x] W9-004 `done` or user `wontfix`  
- [x] No LINQ / CardaSQL product impl  
- [x] Legacy dual-parse suites green  
- [x] kernel / backend / 4 FE / c01-agreement green with SCRATCH logs  
- [x] Skeptic checklist in WAVE9-PLAN §8 passes  

---

## 5. Session log

- 2026-08-08: Wave 9 planned after W8 skeptic-hard close; composite single-script claim is the primary product gap; LINQ/CardaSQL remain deferred.  
- 2026-08-08: Closed — single residual claim UPLC, FE multi-leg compose, cancel ×4, docs; W9-004 datum and W9-006 DEF-018 wontfix with evidence.
