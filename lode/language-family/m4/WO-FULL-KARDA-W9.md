# WO Karda W9 — residual map-then-sum

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Deliverable

`bulk_map_sum_list_walk_residual`: residual walk list of ints, add `f(x)=x+delta` or double each element (`PAdd x x`), sum, threshold — all residual (not host map).

Tests accept/reject + list builtins. Notes under test/karda.

Commit `karda(W9): …`. No library-exit success. No goal-complete.

## Verify

`make test-karda`
