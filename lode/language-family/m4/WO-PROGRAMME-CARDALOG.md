# WORK ORDER — CardaLog programme residual (RelCore depth)

**Pane:** D / launcher-validated `CABOL_FE_*` task identity
**ACL:** only `src/cardalog/`, `test/cardalog/`, `lode/language-family/cardalog/`  
**Do not** claim unbounded Prolog in UPLC. Do not mark programme goal complete.

## Goal

Deepen CLOG-2: recovery-vault or second finite policy with **BE-009**
accept unit + reject Failure on shipped compile path; optional witness
recheck hardening with tests calling real `Relcore` APIs.

## Acceptance

1. Tests call shipped `Relcore.compile_recovery_vault` (or policy compile)
   + `Eval_reference.evaluate_validator` for accept and reject.
2. Reject UPLC still carries error term if reject path.
3. `make test-cardalog` green. Commit.

## Non-goals

Extensional SC relations, SC CEK decode, product promotion.
