# /goal — Next backlog close (post product-hard)

**Status:** **OPEN**  
**Created:** 2026-08-07  
**Authority:** [`NEXT-GOALS-2026-08-07.md`](./NEXT-GOALS-2026-08-07.md)  
**Defects:** DEF-014…017 (LOW polish) + DEF-018…032 ([`../critical-review/qwen38-code-review-next.md`](../critical-review/qwen38-code-review-next.md))  
**Baseline closed (do not re-litigate):** product-hard DEF-001…013,  
[`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md)

**Living status:** maintain [`NEXT-BACKLOG-STATUS.md`](./NEXT-BACKLOG-STATUS.md)
(create on start; every DEF/G row `open` | `partial` | `done` | `wontfix` + commit + test + log).

---

## 0. What this goal is

Close the **post product-hard** backlog with the same honesty bar:

1. **G3 first (quick wins):** real `examples/{adabasic,karda,cardalog}/` + site/docs drift.  
2. **G1 VERIFY (CRIT):** multi-require CABOL surface residual truth (DEF-018) — close or explicit wontfix.  
3. **G6 doc/test trust** in parallel with FE example work.  
4. **G4 residual policy** (inputs / chooseList / multi-validator) after substrate VERIFY.  
5. **G2 Blaster hybrid banks** — full residual or gated non-product (may be multi-wave).  
6. **G5 LSP beachhead** — ship minimal FE diagnostics **or** readiness deferral doc (user-visible decision).

### 0.1 Not this goal

- Re-open product-hard DEF-001…013 without VERIFY counter-evidence  
- Full commercial ISO Pascal / BASIC / Datalog  
- Public release / push without permission  
- Perfect multi-script commercial Plutus product

### 0.2 Vocabulary

| Term | Means |
|------|--------|
| **process-closed** | commits + tests green |
| **product-hard closed** | DoD met without theater |
| **wontfix** | user-accepted escalate with evidence in status |

---

## 1. Definition of done

### Wave 0 — Honesty (controller)

| ID | Work |
|----|------|
| H1 | Create `NEXT-BACKLOG-STATUS.md` from DEF-014…032 + G1…G6; CRIT/HIGH open |
| H2 | Do not claim backlog complete on process-only |

### Wave 1 — Quick wins + examples (4 FE MMs concurrent)

| DEF / G | Done means | Lane |
|---------|------------|------|
| **DEF-021 / G3** | ≥3 CI-tested examples each under `examples/{adabasic,karda,cardalog}/` + README | **adabasic, karda, cardalog** |
| **DEF-024** | `examples/pascard/README.md` SC/C01 “Later” fixed; residual SC documented | **pascard** |
| **DEF-014 / 016 / 031** | Karda + PasCard bulk docs match Constr-row / recursive product path | **karda, pascard** |
| **Site** | `docs/family-site/` examples stay in sync with new example files | controller or pascard MM |

### Wave 2 — Substrate VERIFY (kernel + backend)

| DEF / G | Done means | Lane |
|---------|------------|------|
| **DEF-018 / G1** | Multi-require CABOL surface residual fixture **or** wontfix with Residual_c01 as documented product path | **backend** + controller tests |
| **DEF-020** | Map_ada depth/empty/dup-key tests | **kernel** + **backend** |
| **DEF-025** | Inputs-list residual policy + tests (absent/dup/malformed) | **kernel** |
| **DEF-027** | chooseList deterministic rule + golden tests | **backend** |
| **DEF-028 / 017** | Fee-field legacy walk note + tests / deprecation | **backend** |

### Wave 3 — Trust + policy (controller + selected MMs)

| DEF / G | Done means | Lane |
|---------|------------|------|
| **DEF-026 / G6** | Skip manifest published; CI surfaces skips | **controller** |
| **DEF-030** | c01-agreement breadth ≥10 observational cases | **controller** / family |
| **DEF-023** | Multi-validator blueprint residual note + ≥1 negative test **or** wontfix | **backend** + one FE |
| **DEF-032** | Debug source-map flag doc (optional emit) | **backend** |

### Wave 4 — Blaster + LSP (may span sessions)

| DEF / G | Done means | Lane |
|---------|------------|------|
| **DEF-019 / G2** | Banks 01/04/05/07/08 full residual **or** explicit non-product gate + matrix | **blaster** / controller |
| **DEF-022 / G5** | FE LSP beachhead (diagnostics/hover for ≥1 FE) **or** readiness multi-year deferral | **lsp** + one FE MM |

### Goal complete when

1. All **CRIT/HIGH** among DEF-018…023 `done` or user-`wontfix`.  
2. G3 examples shipped and CI-green.  
3. G1 closed (truth or wontfix).  
4. G6 minimum: DEF-024 + skip manifest.  
5. Suites green; status file updated; qwen3.8-max re-critique optional end wave.  
6. G2/G5 either closed or explicitly deferred in status with user-visible note (not silent).

---

## 2. Orchestration (mandatory)

```
Coordinator (Grok, …/cabol)
    │  Wave 0 status file
    │  Wave 1: spawn 4 FE middle-managers (pascard, adabasic, karda, cardalog)
    │  Wave 2: kernel + backend (2 concurrent or serial)
    │  Wave 3: controller + spot FE
    │  Wave 4: blaster / lsp (may defer with status note)
    ▼
┌────────────┬────────────┬────────────┬────────────┐
│ pascard MM │ adabasic   │ karda MM   │ cardalog   │
│ + GLM 5.2  │ MM + GLM   │ + GLM      │ MM + GLM   │
└────────────┴────────────┴────────────┴────────────┘
```

### Skills

| Role | Skill |
|------|--------|
| FE implement | `glm-lane` + GLM 5.2, one GLM per worktree |
| Substrate | controller **or** kernel/backend worktrees + MM |
| Critique | `/qwen-lane --model qwen3.8-max` end of major waves |

### Worktrees / ACL

| Lane | Path | Branch | Write ACL | Test |
|------|------|--------|-----------|------|
| pascard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | `src/pascard` `test/pascard` `examples/pascard` | `make test-pascard` |
| adabasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | `src/adabasic` `test/adabasic` `examples/adabasic` | `make test-adabasic` |
| karda | `…/cabol-karda-<task>` | `family/karda-<task>` | `src/karda` `test/karda` `examples/karda` | `make test-karda` |
| cardalog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | `src/cardalog` `test/cardalog` `examples/cardalog` | `make test-cardalog` |
| kernel | controller or worktree | `family/kernel-dev` | `src/kernel` `test/kernel` | `make test-kernel` |
| backend | controller or worktree | `family/backend-dev` | `src/backend` `test/backend` | `make test-backend` |

Every FE work order must choose one exact task identifier and pass its path,
branch, base SHA, and controller root through `fe-task-guard.sh`. Never reuse a
shared lane worktree for a later task.

### Hard process law

| Always | Never |
|--------|--------|
| One MM + one GLM per cwd | Four GLMs on one tree |
| Short WO + `--wo` attach | Mega-prompts → 524 |
| MM reviews diff + tests | Rubber-stamp empty tip |
| FE only under ACL | Controller DIY FE packages |
| No Co-authored-by trailers | Lane marks goal complete |
| Evidence for `done` | Silent done on process-only |

---

## 3. Goal prompt (paste into `/goal`)

```
GOAL: Next backlog close after product-hard per
lode/language-family/GOAL-NEXT-BACKLOG.md

Authority: lode/language-family/NEXT-GOALS-2026-08-07.md
Defects: DEF-014…017 (LOW) + DEF-018…032
  (lode/critical-review/qwen38-code-review-next.md)
Critique baseline: product-hard DEF-001…013 CLOSED — do not re-open
  without VERIFY counter-evidence.

Close CRIT/HIGH first (DEF-018 VERIFY, 019–023), ship G3 examples,
then MED policy/trust. Maintain NEXT-BACKLOG-STATUS.md every wave.

ANTI-EARLY-EXIT:
- No completed=true while CRIT/HIGH open (unless user wontfix).
- No “examples done” without CI-tested files under examples/{adabasic,karda,cardalog}.
- No “CABOL surface residual” for Residual_c01 stamp alone without DEF-018 truth or wontfix.
- No “table recursive” for flat IData; no empty-map theater; no silent Skip as green.
- FE only via worktrees + glm-lane MMs; kernel/backend may use dedicated worktrees.
- Multi-session; update NEXT-BACKLOG-STATUS every wave.

ORCHESTRATION:
- Wave 0: controller NEXT-BACKLOG-STATUS (all HIGH/CRIT open).
- Wave 1: spawn 4 FE MMs (pascard, adabasic, karda, cardalog) — G3 examples + DEF-024/014/016.
- Wave 2: kernel + backend substrate DEF-018/020/025/027/028.
- Wave 3: skip manifest, c01 breadth, blueprint policy.
- Wave 4: G2 blaster / G5 LSP (close or explicit deferral in status).
- End-wave: suites green; optional qwen3.8-max re-critique.

START:
1) Write NEXT-BACKLOG-STATUS.md from DEF list (CRIT/HIGH open).
2) Spawn 4 FE MMs for Wave 1 example/doc WOs.
3) Land Wave 2 substrate VERIFYs.
4) Loop until CRIT/HIGH product-hard closed or user wontfix; only then completed=true.
```

---

## 4. Related artifacts

- Site: `docs/family-site/`  
- Product-hard close: `PRODUCT-HARD-STATUS.md`  
- Prior residual defects: `T12-DEFECTS-2026-08-07.md`
