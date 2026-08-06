# WO Karda W10 — filter+map fusion residual + bulk honesty

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Deliverable

1. Residual **filter-then-map-then-sum** in one program (unrolled N≤8):
   - keep x >= min_keep
   - map kept to x+delta or double
   - sum vs threshold
   - accept/reject + list builtins in UPLC

2. `test/karda/W10-BULK-HONESTY.md`: state clearly
   - what bulk residual rungs exist (sum/filter/map/group/tagged)
   - what is still OPEN for full KARD-2 (table fusion UPLC, ledger pluc costs)
   - library exit is **not** full complete
   - do **not** claim KARD-2 done

3. Commit `karda(W10): …`. No goal-complete.

## Verify

`make test-karda`
