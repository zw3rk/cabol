# /goal — Product-hard residual parity (post Tier-12 honesty reopen)

**Status:** **CLOSED** (product-hard CRIT/HIGH + MED 006–013; LOW 014–017 out of AC)  
**Created:** 2026-08-07  
**Closed:** 2026-08-07 (tip `b4e560f9`; verify suites + c01-agreement re-green)  
**Calendar honesty:** multi-session. One-day “all green status matrix” without
semantic close = process failure.  
**Baseline (done, do not re-litigate):** residual-bar §3 (W6–W16) + Tier-12
**process-closed** scaffolding in [`TIER12-RESIDUAL-STATUS.md`](./TIER12-RESIDUAL-STATUS.md).  
**Honesty source:**  
[`../critical-review/qwen38-t12-residual-review.md`](../critical-review/qwen38-t12-residual-review.md)  
+ defect list [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)  
**Living close-out:** [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md)

**Living status for this goal:** create/maintain
[`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md) with every DEF ID
`open` | `partial` | `done` | `wontfix` + commit + test + log.

---

## 0. What this goal is (and is not)

### 0.1 This goal **is**

Raise the family from **process-closed residual scaffolding** to **product-hard
residual parity**:

1. Reopen overclaimed IDs honestly (no silent status theater).  
2. Close **HIGH/CRIT** defects DEF-001…005 first.  
3. Cross-language parity on SC residual depth, bulk recursion, tooling honesty.  
4. Substrate (kernel + backend) unblocks FE claims.

### 0.2 This goal is **not**

- Full commercial BASIC / ISO Pascal / Datalog product  
- Third-party audit signatures  
- Public release train / push without permission  
- LSP for all four  
- Perfect Plutus V3 multi-script composition

### 0.3 Vocabulary (hard)

| Term | Means |
|------|--------|
| **process-closed** | Commits + tests + scripts green; artifact exists |
| **product-hard closed** | Goal “done means” met without host-only / stamp-only / flat-list-named-table theater |
| **wontfix** | User-accepted escalate with evidence in status |

Do **not** mark `done` for product-hard if only process-closed.

---

## 1. Definition of done (product-hard)

### Phase A — Honesty reopen (controller, day 0)

| ID | Work |
|----|------|
| **H1** | Annotate `TIER12-RESIDUAL-STATUS.md`: which IDs are process-only vs product-hard |
| **H2** | Initialize `PRODUCT-HARD-STATUS.md` from DEF list; all CRIT/HIGH `open` |

### Phase B — Substrate (serial first when FE blocked)

| DEF | Done means | Lane |
|-----|------------|------|
| **DEF-002** | Teaching **and** Map-shaped Value path documented; ≥1 residual projects lovelace without fee-field alone; optional UnMapData in BE-009 | **kernel** + **backend** |
| **DEF-011** | Teaching **inputs** list materialization parallel to outputs; host project + test | **kernel** |
| **DEF-010** | X6 generic recursive list walk API (not only sum-threshold fixture); size growth note; FE-callable | **backend** |
| **DEF-001** | Product CABOL path: surface or family compile that residual-evaluates SC Data for C01 axes **or** X1 explicitly `partial` with host-IF as only surface | **backend** + controller tests |

### Phase C — Concurrent FE (six lanes max; four FE + kernel/backend)

| DEF | Done means | Lane |
|-----|------------|------|
| **DEF-003** | CardaLog residual policy on **outputs (and/or inputs)** list under BE-009 accept/reject multi-blob — not redeemer-only | **cardalog** |
| **DEF-004** | Karda recursive bulk walks **Constr-row list** (K2 schema), not only flat IData via Residual_list_rec; or rename + reopen | **karda** |
| **DEF-006** | AdaBasic surface `FOR EACH … SC.OUTPUTS` (or documented alias equality) + multi-output CEK | **adabasic** |
| **DEF-007** | PasCard surface/list-walk path can emit/use recursive residual (P1 product rung) | **pascard** |
| **DEF-008** | K2 multicol: ≥1 bytes field + lovelace; residual project | **karda** |
| **DEF-009** | CardaLog N>8 residual fold via X6 (or product-hard escalate) | **cardalog** |

### Phase D — Tooling honesty

| DEF | Done means | Lane |
|-----|------------|------|
| **DEF-012** | Residual compiles either emit real `source_map_locs` or flag absence honestly (no empty-map theater) | all FEs + backend |
| **DEF-013** | A5: when pluc present, assert non-stub hex path; document stub when absent | **adabasic** |
| **DEF-014…017** | Doc/status polish | controller + lanes |

### Goal complete when

1. All **CRIT/HIGH** DEFs `done` or user-`wontfix` with evidence.  
2. Coverage matrix product-hard (not process-only) for SC / bulk / CLI / pluc.  
3. §5-style verify green; logs under goal scratch.  
4. No ID claimed product-hard with host-literal-only or stamp-only path.

---

## 2. Orchestration (mandatory)

```
Coordinator (Grok, …/cabol)
    │  Phase A honesty docs
    │  Phase B substrate: kernel + backend (serial or 2 concurrent)
    │  spawn middle-managers concurrently
    ▼
┌────────────┬────────────┬────────────┬────────────┬────────────┬────────────┐
│ kernel     │ backend    │ pascard    │ adabasic   │ karda      │ cardalog   │
│ (ctrl or   │ (ctrl or   │ MM+GLM     │ MM+GLM     │ MM+GLM     │ MM+GLM     │
│  worktree) │  worktree) │            │            │            │            │
└────────────┴────────────┴────────────┴────────────┴────────────┴────────────┘
```

### Skills

| Role | Skill |
|------|--------|
| FE implement | `glm-lane` + GLM 5.2 (`zcode` yolo), one GLM per worktree |
| Substrate | Controller **or** dedicated kernel/backend worktrees + MM |
| Critique | `/qwen-lane --model qwen3.8-max` at end of each wave |

### Worktrees / ACL

| Lane | Path | Branch (suggested) | Write ACL | Test |
|------|------|--------------------|-----------|------|
| kernel | controller `…/cabol` **or** `…/cabol-kernel` | `family/kernel-dev` | `src/kernel` `test/kernel` | `make test-kernel` |
| backend | controller **or** `…/cabol-backend` | `family/backend-dev` | `src/backend` `test/backend` | `make test-backend` |
| pascard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | `src/pascard` `test/pascard` `examples/pascard` | `make test-pascard` |
| adabasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | `src/adabasic` `test/adabasic` | `make test-adabasic` |
| karda | `…/cabol-karda-<task>` | `family/karda-<task>` | `src/karda` `test/karda` | `make test-karda` |
| cardalog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | `src/cardalog` `test/cardalog` | `make test-cardalog` |

Setup kernel/backend worktrees if parallelizing substrate:

```bash
# optional — only if controller must stay free of concurrent substrate edits
git worktree add ../cabol-kernel -b family/kernel-dev
git worktree add ../cabol-backend -b family/backend-dev
```

### Hard process law

| Always | Never |
|--------|--------|
| One MM + one GLM per cwd | Four GLMs on one tree |
| Short WO + `--wo` attach | Mega-prompts → 524 |
| MM reviews diff + tests | Rubber-stamp empty tip |
| FE only under ACL | Controller DIY FE packages |
| No Co-authored-by trailers | Lane marks goal complete |
| Product-hard evidence for `done` | Silent “done” on process-only |

---

## 3. Wave plan (binding)

### Wave 0 — Honesty (controller, no FE)

1. Reopen status vocabulary (H1/H2).  
2. Commit `PRODUCT-HARD-STATUS.md` all HIGH/CRIT open.  
3. Do **not** claim Tier-12 product-hard complete.

### Wave 1 — Substrate

| Parallel | Work |
|----------|------|
| kernel | DEF-002 fixtures Map teaching path; DEF-011 inputs list |
| backend | DEF-010 generic X6 API; DEF-002 UnMapData if needed; DEF-001 residual-from-surface sketch |

Merge to controller; sync FE worktrees.

### Wave 2 — Four FE MMs concurrent

| Lane | DEF focus |
|------|-----------|
| pascard | DEF-007 P1 surface recursive |
| adabasic | DEF-006 FOR EACH sugar; DEF-013 blueprint honesty |
| karda | DEF-004 recursive Constr bulk; DEF-008 multicol bytes |
| cardalog | DEF-003 SC outputs residual; DEF-009 X6 bulk |

### Wave 3 — Tooling + verify

DEF-012 source maps; full `make test-*`; c01-agreement; qwen3.8-max re-review.

---

## 4. Goal prompt (paste into `/goal`)

```
GOAL: Product-hard residual parity after Tier-12 honesty reopen per
lode/language-family/GOAL-PRODUCT-HARD-PARITY.md

Defect authority: lode/language-family/T12-DEFECTS-2026-08-07.md
Critique: lode/critical-review/qwen38-t12-residual-review.md

Close all CRIT/HIGH DEFs (001–005 minimum) to product-hard done (or user
wontfix). Then MED DEF-006–013. Maintain PRODUCT-HARD-STATUS.md.

ANTI-EARLY-EXIT:
- No completed=true while CRIT/HIGH open.
- No “table recursive” for flat IData; no “Map Value” for Constr [I];
  no “SC relations” for redeemer-only; no “CABOL residual SC” for
  language_id stamp without surface/family path.
- FE only via worktrees + glm-lane MMs; kernel/backend may use dedicated
  worktrees.
- Multi-session; update PRODUCT-HARD-STATUS every wave.

ORCHESTRATION:
- Phase A honesty reopen (controller).
- Phase B substrate: kernel + backend (2 concurrent MMs or controller serial).
- Phase C: spawn 4 FE middle-managers (pascard, adabasic, karda, cardalog)
  with glm-lane + GLM 5.2.
- Phase D verify + qwen3.8-max re-critique.

START:
1) Write PRODUCT-HARD-STATUS.md from T12-DEFECTS (all HIGH/CRIT open).
2) Land Wave 1 substrate DEFs.
3) Spawn 4 FE MMs with first WO batch from DEF list.
4) Loop until CRIT/HIGH product-hard closed; only then completed=true.
```

### Middle-manager spawn template

```
Load skill: <controller-root>/.grok/skills/glm-lane/SKILL.md

You are MIDDLE-MANAGER for lane <NAME>, not the implementer.
cwd = isolated worktree. ACL: <paths>. Test: make test-<name>.

Defects to close (product-hard): DEF-… from
lode/language-family/T12-DEFECTS-2026-08-07.md
Goal: lode/language-family/GOAL-PRODUCT-HARD-PARITY.md
Do not mark multi-session goal complete.

For each DEF: write short WO → glm-dispatch → wait → review → PASS/FAIL.
Max 2 repair rounds. Prefer GLM 5.2; record model id.

Return: VERDICT, TIP, TESTS, COMMITS, DEFS_CLOSED, RESIDUALS, GLM_MODEL
```

---

## 5. Verification plan (before completed=true)

1. **Honesty:** PRODUCT-HARD-STATUS has no CRIT/HIGH `open` without wontfix.  
2. **Substrate:** `make test-kernel` + `make test-backend` green; Map/inputs/X6 tests named.  
3. **Per FE:** `make test-pascard|adabasic|karda|cardalog` green.  
4. **Named demos:** for each closed DEF, one OUnit calling **shipped** API.  
5. **Parity matrix:** SC depth / bulk / CLI / pluc — product-hard cells filled.  
6. **qwen3.8-max** re-review of status: no critical overclaim reopen.  
7. **Logs** under goal scratch + implementer/.

---

## 6. First-wave WORK ORDER index

| File | Lane | DEFs |
|------|------|------|
| (write under `m4/WO-PH-*.md` on start) | kernel | 002, 011 |
| | backend | 001, 010 |
| | pascard | 007 |
| | adabasic | 006, 013 |
| | karda | 004, 008 |
| | cardalog | 003, 009 |

Coordinator creates WO files at goal start from this table + DEF list.

---

*End of GOAL-PRODUCT-HARD-PARITY.md*
