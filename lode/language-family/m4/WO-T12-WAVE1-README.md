# T12 Wave 1 — first harvest order

**Goal:** [`../GOAL-TIER12-RESIDUAL-COMPLETE.md`](../GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Status:** [`../TIER12-RESIDUAL-STATUS.md`](../TIER12-RESIDUAL-STATUS.md)

## Order (binding)

1. **Controller first (serial):**
   - [`WO-T12-CTRL-S-T1-SC.md`](./WO-T12-CTRL-S-T1-SC.md) — **X2**
   - [`WO-T12-CTRL-S-T1-CABOL.md`](./WO-T12-CTRL-S-T1-CABOL.md) — **X1**  
   Merge to controller; sync all worktrees.

2. **Then four concurrent middle-managers + GLM 5.2:**

| Lane | WO | IDs |
|------|-----|-----|
| pascard | [`WO-T12-PASCARD-W1.md`](./WO-T12-PASCARD-W1.md) | SC outputs residual (parity) |
| adabasic | [`WO-T12-ADABASIC-W1.md`](./WO-T12-ADABASIC-W1.md) | **A1** |
| cardalog | [`WO-T12-CARDALOG-W1.md`](./WO-T12-CARDALOG-W1.md) | **L2**, **L5** |
| karda | [`WO-T12-KARDA-W1.md`](./WO-T12-KARDA-W1.md) | **K3**, **K4** |

3. Harvest PASS → update `TIER12-RESIDUAL-STATUS.md` → next wave (A5, Tier-2 after X6).

## Dispatch reminder

Copy WO to `$LOGDIR/WO.md` then:

```bash
source "$skill/scripts/glm-bounded-sync.sh"
glm_bounded_start 1800 "$skill/scripts/glm-dispatch.sh" \
  --cwd "$WT" --lane "$LANE" --task "$TASK" --branch "$BRANCH" \
  --base "$BASE" --controller-root "$CTRL" --wo "$LOGDIR/WO.md" \
  --logdir "$LOGDIR" --sync
glm_bounded_wait
```

Prefer **GLM 5.2**; record model in review dossier.
