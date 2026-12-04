# Wave 10 — living status (family contract corpus + language expose)

**Goal:** [`GOAL-WAVE10-FAMILY-CORPUS.md`](./GOAL-WAVE10-FAMILY-CORPUS.md)  
**Plan:** [`WAVE10-PLAN.md`](./WAVE10-PLAN.md)  
**Prompt:** [`GOAL-PROMPT-WAVE10.md`](./GOAL-PROMPT-WAVE10.md)  
**Baseline closed:** Wave 9 ([`WAVE9-STATUS.md`](./WAVE9-STATUS.md))  
**Updated:** 2026-08-08 (portfolio product-hard cut)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W10-001 | Portfolio skeleton | **done** | `examples/family/contracts/FC00–FC07` + SPECs + PORTFOLIO |
| W10-002 | Vectors + harness | **done** | `test/family/test_portfolio.ml`; `make test-family-portfolio` **8 OK** |
| W10-003 | CABOL reference freeze | **done** | `cabol/ref.cabol` from aiken/opshin/complex seeds |
| W10-004 | FE ports T0+T1 | **done** | FC00 teaching; FC01 residual ×4; FC07 residual ×4; FC02 N/A+D001 partial |
| W10-005 | FE ports T2 | **done** | FC05 residual claim/cancel ×4; FC03 N/A+D002 (honest block) |
| W10-006 | Stretch T3 | **done** | FC04/FC06 N/A + HIGH defects D003/D004 (attempt = document block) |
| W10-007 | Observational matrix | **done** | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave10-observational-matrix.log` |
| W10-008 | Language EXPOSE | **done** | `examples/family/EXPOSE.md` (+ Luna/DeepSeek offload drafts) |
| W10-009 | Defect matrix | **done** | `examples/family/DEFECTS.md` D001–D008 |
| W10-010 | Site + docs | **done** | `docs/family-site/portfolio.html` + nav |
| W10-011 | Suites green | **done** | portfolio 8; kernel 66; backend 41; pascard 271; adabasic 192; karda 193; cardalog 152; c01 16 — lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave10-suite-* |

## Deferred

| Item | Status |
|------|--------|
| LINQ | deferred |
| CardaSQL | deferred |

## Offload log

| Worker | Job | Result |
|--------|-----|--------|
| DeepSeek flash | defects severity review | `w10-offload/deepseek-defects-review.md` |
| Copilot Luna | EXPOSE draft / review narrative | `w10-offload/luna-expose-response.md` |
| GLM (pascard WT) | optional suite depth | dispatched `/tmp/glm-lane-w10-pascard` (worktree lag — controller owns portfolio) |

## Goal complete?

| Check | State |
|-------|-------|
| W10-001…011 done or wontfix | **yes** |
| EXPOSE + DEFECTS non-theater | **yes** |
| No LINQ/CardaSQL | **yes** |
| Suites SCRATCH | **yes** |
