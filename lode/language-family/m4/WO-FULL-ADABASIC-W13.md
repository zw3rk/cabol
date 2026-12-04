# WO AdaBasic W13 — push ABAS-0…5 toward full dossier bars

**Lane:** adabasic · ACL: `src/adabasic` `test/adabasic` · `make test-adabasic`

## Full bars (GOAL §3.2)

| WP | Need |
|----|------|
| ABAS-0 | Full keyword surface + formatter + located errors |
| ABAS-1 | Nominal typing, no implicits, BasicCore, explain from IR |
| ABAS-2 | Vesting C01 UPLC + maps; BE-009 accept/reject |
| ABAS-3 | Choices, functions, bounded loops |
| ABAS-4 | Purposes + tooling CLI/diagnostics |
| ABAS-5 | Audit preview pack |

## Deliverable (aggressive close)

1. **ABAS-2:** Ensure residual C01 SC accept/reject + maps present; named tests.
2. **ABAS-3:** FUNCTIONS + choices (IF/EVALUATE) + residual FOR — document as full bar evidence if complete.
3. **ABAS-0:** Expand keyword surface if dossier lists missing forms (GOTO optional out); formatter pretty already.
4. **ABAS-1:** explain covers all residual IR constructors; typing rejects implicits.
5. **ABAS-4/5:** CLI complete; AUDIT-FREEZE as audit pack.
6. In commit body: list which ABAS WPs now meet full bar with test names. Be honest if still partial.

Commit `adabasic(W13): …`. No goal-complete.

## Verify

`make test-adabasic`
