# WO Karda W8 — residual group-then-sum (group rung)

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Deliverable

### 1. Residual group-pool sum

Host may select a group's amount list (allowed), then residual must:

- list-walk sum that group's amounts (use existing list-walk bulk)
- threshold accept/reject under BE-009

Plus **one residual-native** path if feasible: e.g. flat list of (tag, amount) encoded as alternating ints or Constr pairs, residual sums only amounts matching tag — only if CEK can do it with existing primops in unrolled N≤8. Prefer solid group-pool residual over fragile encoding.

### 2. Tests

- accept/reject for group pool residual
- UPLC list builtins
- notes under `test/karda/W8-*.md`

### 3. Honesty

Commit `karda(W8): …`; no library-exit success claim; no goal-complete.

## Verify

`make test-karda`
