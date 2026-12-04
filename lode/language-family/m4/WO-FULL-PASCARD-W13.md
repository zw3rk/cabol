# WO PasCard W13 — PASC-1 when-bind residual + PASC-2 multi-path + PASC-4 fold

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Deliverable

1. **PASC-1:** Surface or smoke path: `when Claim(amount)`-style Constr field bind that uses residual Constr field projection (not host-only inject) with BE-009 accept/reject.
2. **PASC-2:** Multi-path definite assignment edge test or residual multi-branch soundness test.
3. **PASC-4:** Ensure list-walk fold residual + threshold treasury evidence; cost formula note or uncosted label if era missing.
4. Report which of PASC-1/2/4 meet full bar.

Commit `pascard(W13): …`. No goal-complete.

## Verify

`make test-pascard`
