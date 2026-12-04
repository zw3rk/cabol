# Wave 5 — living status (spirit + ergonomics)

**Goal:** [`GOAL-WAVE5-SPIRIT-ERGONOMICS.md`](./GOAL-WAVE5-SPIRIT-ERGONOMICS.md)  
**Critique:** [`../critical-review/qwen38-spirit-ergonomics-review.md`](../critical-review/qwen38-spirit-ergonomics-review.md)  
**Updated:** 2026-08-07 (gating cut closed)  
**Controller tip:** post FE merges (see `git log`)

Legend: `open` | `partial` | `done` | `wontfix`

---

## CRIT gate

| ID | Status | Evidence |
|----|--------|----------|
| **W5-013** fixture residual opacity | **done** | [`residual/W5-013-fixture-residual.md`](./residual/W5-013-fixture-residual.md); mode labels; PasCard PASC-FIXTURE-RESIDUAL |
| **W5-027** PasCard LSP beachhead | **wontfix** | multi-year FE LSP deferral in `LANGUAGE-READINESS.md` — forbids FE IDE parity claims |

---

## Honesty package (W5-A)

| ID | Status | Evidence |
|----|--------|----------|
| W5-014 residual_mode on artifacts | **done** | `Backend_artifacts.residual_mode`; Residual_c01/list_rec stamp Residual; tests `test_w5_014_*` |
| W5-015 capability matrix | **done** | `residual/capability-matrix.md` |
| W5-016 fixture residual warning | **done** | pascard `PASC-FIXTURE-RESIDUAL` + OUnit |
| W5-044 vocabulary | **done** | `residual/vocabulary.md` |

---

## FE spirit/ergonomics (W5-B, ≥1 each via glm-lane MM)

| Lane | IDs | Status | Tip / evidence |
|------|-----|--------|----------------|
| pascard | W5-016, W5-007 | **done** | `1b061820` fixture warn + require/case line diagnostics |
| adabasic | W5-008 | **done** | `86511d19` mode=host-fold\|residual CLI + stamps |
| karda | W5-018, W5-009 | **done** | `4e77c90c` package API boundary + eval sum/threshold/delta |
| cardalog | W5-004, W5-010 | **done** | `2d6fa7a7` explain finite RelCore + FORBID NAF line |

---

## Other IDs (gating cut — remain open unless noted)

| Band | Status |
|------|--------|
| W5-001…003, 005–006, 011–012, 017, 019–026, 028–043, 045–055 | **open** or **partial** (see backlog; not required for Wave-5 AC cut) |
| W5-033 examples README | **done** | `examples/README.md` |
| W5-054 living status | **done** | this file |

---

## Goal complete? (AC cut)

| Check | State |
|-------|-------|
| CRIT W5-013 done or wontfix | **yes** (done) |
| CRIT W5-027 done or wontfix | **yes** (wontfix / multi-year deferral) |
| Honesty package visible | **yes** |
| ≥1 FE improvement each via MM | **yes** |
| No SQL/Prolog/surface-fixture theater | **yes** |
| Suites green | **yes** |

## Verification snapshot

| Suite | Result |
|-------|--------|
| kernel | 62 OK |
| backend | 34 OK |
| pascard | 255 OK |
| adabasic | 172 OK |
| karda | 161 OK |
| cardalog | 126 OK |
| c01-agreement | pass=5 fail=0 |

## Session log

- Wave 0: WAVE5-STATUS all open.
- W5-A: residual_mode + vocabulary/matrix + W5-013 policy.
- W5-B: four FE MMs PASS (pascard/adabasic/karda/cardalog); merged.
- W5-C: W5-027 explicit multi-year FE LSP deferral (not skeleton ship).
- End: suites re-green; CRIT gate closed.
