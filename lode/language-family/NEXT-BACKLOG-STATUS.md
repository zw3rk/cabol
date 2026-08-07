# Next backlog — living status (post product-hard)

**Goal:** [`GOAL-NEXT-BACKLOG.md`](./GOAL-NEXT-BACKLOG.md)  
**Authority:** [`NEXT-GOALS-2026-08-07.md`](./NEXT-GOALS-2026-08-07.md)  
**Defects:** DEF-014…017 + DEF-018…032  
**Baseline closed:** product-hard DEF-001…013  
**Updated:** 2026-08-07 (Wave 1–4 close)  
**Controller tip:** (see git log)

Legend: `open` | `partial` | `done` | `wontfix`

---

## Goals G1…G6

| ID | Status | Evidence | Notes |
|----|--------|----------|-------|
| G1 Surface residual truth | **done** | DEF-018 wontfix + Residual_c01 multi-axis BE-009 `test_def018_*` | product path Residual_c01 |
| G2 Blaster residual parity | **done** | [`DEF-019-BLASTER-HYBRID-GATE.md`](./DEF-019-BLASTER-HYBRID-GATE.md) | hybrid non-product gate |
| G3 Example credibility | **done** | examples/{adabasic,karda,cardalog} ≥3 + README + make examples-* | FE MMs Wave 1 |
| G4 Residual policy hardening | **partial** | DEF-025/027/028 done; DEF-023 wontfix; DEF-029 open LOW/MED | CRIT/HIGH closed |
| G5 LSP beachhead | **done** | LANGUAGE-READINESS FE LSP multi-year deferral | not silent |
| G6 Doc/test trust | **done** | DEF-024 README; [`SKIP-MANIFEST.md`](./SKIP-MANIFEST.md) | suites green |

---

## CRIT / HIGH

| DEF | Sev | Status | Evidence |
|-----|-----|--------|----------|
| DEF-018 multi-require CABOL surface residual | CRIT | **wontfix** | Residual_c01 product path; mli + test_def018 multi-axis BE-009; host-IF teaching parallel |
| DEF-019 Blaster hybrid banks | HIGH | **done** | explicit non-product gate DEF-019-BLASTER-HYBRID-GATE.md |
| DEF-020 Map_ada depth/empty/dup | HIGH | **done** | test_def020_* kernel |
| DEF-021 FE examples | HIGH | **done** | ≥3+README each + examples-* CI |
| DEF-022 FE LSP | HIGH | **wontfix**/defer | multi-year deferral in LANGUAGE-READINESS (user-visible) |
| DEF-023 multi-validator blueprint | HIGH | **wontfix** | DEF-023-MULTI-VALIDATOR.md residual bar |

---

## MED

| DEF | Status | Evidence |
|-----|--------|----------|
| DEF-024 PasCard README | **done** | examples/pascard/README.md residual SC honesty |
| DEF-025 inputs policy | **done** | test_def025_inputs_policy |
| DEF-026 skip manifest | **done** | SKIP-MANIFEST.md |
| DEF-027 chooseList | **done** | ChooseList BE-009 + test_def027 |
| DEF-028 fee-field legacy | **done** | test_def028_fee_field_legacy |
| DEF-029 process ACL residual | **open** | out of CRIT gate |

---

## LOW

| DEF | Status |
|-----|--------|
| DEF-014 Karda docs | **done** (karda.mli Wave 1) |
| DEF-015 c01 host-IF lead | **open** (optional) |
| DEF-016 PasCard unroll docs | **done** (README) |
| DEF-017 fee-field | **done** (with 028) |
| DEF-030 c01 breadth ≥10 | **open** (optional; pass=5 still) |
| DEF-031 docs lag | **partial** (014/016 done) |
| DEF-032 debug source maps | **open** |

---

## Goal complete?

| Check | State |
|-------|-------|
| CRIT/HIGH DEF-018…023 done or wontfix | **yes** |
| G3 examples CI-tested | **yes** |
| G1 closed | **yes** |
| G6 min (024 + skip manifest) | **yes** |
| G2/G5 closed or explicit deferral | **yes** |
| Suites green + scratch logs | **yes** |

## Verification snapshot

| Suite | Result |
|-------|--------|
| kernel | 62 OK |
| backend | 32 OK |
| pascard | 249 OK |
| adabasic | 160 OK |
| karda | 158 OK |
| cardalog | 124 OK |
| c01-agreement | pass=5 fail=0 |
| examples-adabasic/karda/cardalog | OK |

## Session log

- Wave 0: status open.
- Wave 1: FE MMs PASS (pascard 89879569, adabasic 24d1e2d5, karda 6fab57a1, cardalog ff3c064d); merged.
- Wave 2: substrate e8f1ab80 ChooseList + Map/inputs/fee/DEF-018.
- Wave 3–4: skip manifest; DEF-019/022/023 gates; suites re-green.
