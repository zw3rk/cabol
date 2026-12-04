# Paste-ready /goal prompt — Wave 10

```
GOAL: Wave 10 family multi-language contract corpus + language expose per
lode/language-family/GOAL-WAVE10-FAMILY-CORPUS.md
Plan: lode/language-family/WAVE10-PLAN.md
Status: lode/language-family/WAVE10-STATUS.md
Baseline: Wave 9 closed (WAVE9-STATUS.md). LINQ + CardaSQL remain DEFERRED.

AMBITION: Build a reviewable body of smart contracts across CABOL + 4 FEs,
seeded from examples/aiken (and opshin/plutarch/scalus/complex) CABOL ports.
Deliver language EXPOSE + DEFECT matrix (documenting gaps is success).

Close product-hard (no theater):
- W10-001 examples/family/ skeleton FC00–FC07 + PORTFOLIO + SPEC stubs
- W10-002 shared vectors + family portfolio harness/tests
- W10-003 CABOL reference freeze + compile smoke per FC
- W10-004 FE ports T0+T1 (FC00–FC02, FC07) all langs or N/A+defect; residual preferred
- W10-005 T2 multisig + vault in ≥3 FEs; multi-scenario BE-009
- W10-006 T3 mint + HTLC: ≥2 FE ports each or HIGH defects
- W10-007 observational matrix contract×language (SCRATCH)
- W10-008 EXPOSE.md language review narrative
- W10-009 DEFECTS.md living matrix with evidence
- W10-010 family-site / docs entry
- W10-011 suites green (kernel, backend, 4 FE, c01, portfolio) SCRATCH

Portfolio cut:
  FC00 always-accept | FC01 vesting (aiken) | FC02 hello (aiken)
  FC03 multisig (aiken) | FC04 nft mint (aiken) | FC05 vault W9 residual
  FC06 HTLC (scalus/complex) | FC07 gift (opshin)

DEFERRED (do not implement):
- AdaBasic LINQ (ADABASIC-LINQ-W8.md)
- CardaSQL (BACKLOG-CARDASQL.md)

ANTI-EARLY-EXIT:
- No completed=true while W10-001/002/004/008/009 open (unless user wontfix).
- No multi-lang ✅ without real sources or N/A+defect ID.
- T1 ports need accept AND reject observational, not compile-only.
- residual_mode honesty; dual-parse legacy green.
- Discovering defects = success; hide-gaps = theater.
- FE via worktrees + glm-lane preferred; controller corpus/expose/merge.
- Maintain WAVE10-STATUS.md; SCRATCH logs under implementer.

ORCHESTRATION:
- Wave 0: docs (if not already)
- Wave 1: skeleton + CABOL freeze
- Wave 2: vectors + harness
- Wave 3: T0–T1 FE ports ×4
- Wave 4: T2 multisig + vault
- Wave 5: T3 mint + HTLC + defects
- Wave 6: EXPOSE + DEFECTS + matrix
- Wave 7: site
- Wave 8: verify

START:
1) Confirm WAVE10-STATUS open; LINQ/CardaSQL deferred.
2) Wave 1 portfolio skeleton from aiken seeds.
3) Loop until gates close; only then completed=true.
```
